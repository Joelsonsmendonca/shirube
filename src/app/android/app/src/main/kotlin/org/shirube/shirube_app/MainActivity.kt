package org.shirube.shirube_app

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothServerSocket
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.DataInputStream
import java.io.DataOutputStream
import java.nio.charset.StandardCharsets
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

class MainActivity : FlutterActivity() {
    private val logTag = "ShirubeBtSync"
    private val channelName = "org.shirube.shirube_app/bluetooth_sync"
    private val permissionReqCode = 9001
    private val executor = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var serverSocket: BluetoothServerSocket? = null
    private var pendingPermissionAction: ((Boolean) -> Unit)? = null
    @Volatile private var hosting = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "listPairedDevices" -> handleListPaired(result)
                "startBluetoothHost" -> {
                    val uuidStr = call.argument<String>("uuid") ?: ""
                    handleStartHost(channel, uuidStr, result)
                }
                "stopBluetoothHost" -> {
                    stopServer()
                    result.success(null)
                }
                "syncViaBluetooth" -> {
                    val address = call.argument<String>("address") ?: ""
                    val uuidStr = call.argument<String>("uuid") ?: ""
                    val rfcommChannel = call.argument<Int>("channel") ?: 9
                    val envelope = call.argument<String>("envelope") ?: ""
                    handleSyncClient(address, uuidStr, rfcommChannel, envelope, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun bluetoothAdapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    private fun withBluetoothPermission(onDecision: (Boolean) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            onDecision(true)
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.BLUETOOTH_CONNECT
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            onDecision(true)
            return
        }
        pendingPermissionAction?.invoke(false)
        pendingPermissionAction = onDecision
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_SCAN),
            permissionReqCode
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionReqCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val action = pendingPermissionAction
            pendingPermissionAction = null
            action?.invoke(granted)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleListPaired(result: MethodChannel.Result) {
        withBluetoothPermission { granted ->
            if (!granted) {
                result.success(emptyList<Map<String, String>>())
                return@withBluetoothPermission
            }
            val adapter = bluetoothAdapter()
            if (adapter == null || !adapter.isEnabled) {
                result.success(emptyList<Map<String, String>>())
                return@withBluetoothPermission
            }
            val list = adapter.bondedDevices.map { dev ->
                mapOf("name" to (dev.name ?: dev.address), "address" to dev.address)
            }
            result.success(list)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleStartHost(
        channel: MethodChannel,
        uuidStr: String,
        result: MethodChannel.Result
    ) {
        withBluetoothPermission { granted ->
            if (!granted) {
                result.success(false)
                return@withBluetoothPermission
            }
            val adapter = bluetoothAdapter()
            if (adapter == null || !adapter.isEnabled) {
                result.success(false)
                return@withBluetoothPermission
            }
            stopServer()
            try {
                val server = adapter.listenUsingRfcommWithServiceRecord(
                    "ShirubeSync",
                    UUID.fromString(uuidStr)
                )
                serverSocket = server
                hosting = true
                result.success(true)

                executor.execute {
                    while (hosting) {
                        try {
                            val socket = server.accept()
                            handleIncomingSocket(channel, socket)
                        } catch (e: Exception) {
                            if (!hosting) break
                            Log.w(logTag, "BT host accept/exchange error: ${e.javaClass.simpleName}: ${e.message}")
                        }
                    }
                }
            } catch (e: Exception) {
                Log.w(logTag, "BT host start failed: ${e.javaClass.simpleName}: ${e.message}")
                result.success(false)
            }
        }
    }

    private fun handleIncomingSocket(channel: MethodChannel, socket: BluetoothSocket) {
        socket.use { s ->
            val input = DataInputStream(s.inputStream)
            val output = DataOutputStream(s.outputStream)
            val length = input.readInt()
            if (length <= 0 || length > 20 * 1024 * 1024) return
            val bytes = ByteArray(length)
            input.readFully(bytes)
            val envelope = String(bytes, StandardCharsets.UTF_8)

            val responseRef = AtomicReference<String>("{\"error\":\"SYNC_BT_FAILED\"}")
            val latch = CountDownLatch(1)
            mainHandler.post {
                channel.invokeMethod(
                    "onBluetoothExchange",
                    envelope,
                    object : MethodChannel.Result {
                        override fun success(res: Any?) {
                            if (res is String) responseRef.set(res)
                            latch.countDown()
                        }

                        override fun error(code: String, msg: String?, details: Any?) {
                            latch.countDown()
                        }

                        override fun notImplemented() {
                            latch.countDown()
                        }
                    }
                )
            }
            latch.await(10, TimeUnit.SECONDS)
            val outBytes = responseRef.get().toByteArray(StandardCharsets.UTF_8)
            output.writeInt(outBytes.size)
            output.write(outBytes)
            output.flush()
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleSyncClient(
        address: String,
        uuidStr: String,
        rfcommChannel: Int,
        envelope: String,
        result: MethodChannel.Result
    ) {
        withBluetoothPermission { granted ->
            if (!granted) {
                result.error("SYNC_BT_PERMISSION_DENIED", null, null)
                return@withBluetoothPermission
            }
            val adapter = bluetoothAdapter()
            if (adapter == null || !adapter.isEnabled) {
                result.error("SYNC_BT_DISABLED", null, null)
                return@withBluetoothPermission
            }

            executor.execute {
                try {
                    val device: BluetoothDevice = adapter.getRemoteDevice(address)
                    val socket = connectWithFallback(device, UUID.fromString(uuidStr), rfcommChannel)
                    socket.use { s ->
                        val outBytes = envelope.toByteArray(StandardCharsets.UTF_8)
                        val output = DataOutputStream(s.outputStream)
                        val input = DataInputStream(s.inputStream)
                        output.writeInt(outBytes.size)
                        output.write(outBytes)
                        output.flush()

                        val length = input.readInt()
                        if (length <= 0 || length > 20 * 1024 * 1024) {
                            mainHandler.post { result.error("SYNC_CORRUPT_JSON", null, null) }
                            return@execute
                        }
                        val respBytes = ByteArray(length)
                        input.readFully(respBytes)
                        val response = String(respBytes, StandardCharsets.UTF_8)
                        mainHandler.post { result.success(response) }
                    }
                } catch (e: Exception) {
                    Log.w(logTag, "BT client sync failed: ${e.javaClass.simpleName}: ${e.message}")
                    mainHandler.post { result.error("SYNC_BT_UNREACHABLE", null, null) }
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun connectWithFallback(
        device: BluetoothDevice,
        uuid: UUID,
        rfcommChannel: Int
    ): BluetoothSocket {
        // First try standard SPP UUID (Android host or Linux host with SDP); fall back to
        // direct RFCOMM channel 9 for Linux BlueZ hosts running without root SDP registration.
        try {
            val sdpSocket = device.createRfcommSocketToServiceRecord(uuid)
            sdpSocket.connect()
            return sdpSocket
        } catch (_: Exception) {
            val method = device.javaClass.getMethod("createRfcommSocket", Int::class.javaPrimitiveType)
            val fallbackSocket = method.invoke(device, rfcommChannel) as BluetoothSocket
            fallbackSocket.connect()
            return fallbackSocket
        }
    }

    private fun stopServer() {
        hosting = false
        try {
            serverSocket?.close()
        } catch (_: Exception) {
        }
        serverSocket = null
    }

    override fun onDestroy() {
        stopServer()
        executor.shutdownNow()
        super.onDestroy()
    }
}
