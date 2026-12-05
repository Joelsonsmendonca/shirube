package org.shirube.shirube_app

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothServerSocket
import android.bluetooth.BluetoothSocket
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.nio.charset.StandardCharsets
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

class MainActivity : FlutterActivity() {
    private val logTag = "ShirubeBtSync"
    private val channelName = "org.shirube.shirube_app/bluetooth_sync"
    private val platformChannelName = "org.shirube.shirube_app/platform_bridge"
    private val permissionReqCode = 9001
    private val ankiPermissionReqCode = 9002
    private val ankiPermission = "com.ichi2.anki.permission.READ_WRITE_DATABASE"
    private val executor = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var serverSocket: BluetoothServerSocket? = null
    private var pendingPermissionAction: ((Boolean) -> Unit)? = null
    private var pendingAnkiPermissionAction: ((Boolean) -> Unit)? = null
    private var pendingRouteFromWidget: String? = null
    @Volatile private var hosting = false

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = intent.getStringExtra(ShirubeWidgetProvider.EXTRA_ROUTE)
        if (!route.isNullOrBlank()) {
            pendingRouteFromWidget = route
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingRouteFromWidget = intent?.getStringExtra(ShirubeWidgetProvider.EXTRA_ROUTE)

        val platformChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, platformChannelName)
        platformChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateHomeWidget" -> {
                    val prefs = getSharedPreferences(ShirubeWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putInt("streakDays", call.argument<Int>("streakDays") ?: 0)
                        .putInt("dueCount", call.argument<Int>("dueCount") ?: 0)
                        .putString("streakLabel", call.argument<String>("streakLabel") ?: "0d")
                        .putString("dueLabel", call.argument<String>("dueLabel") ?: "")
                        .putString("ctaLabel", call.argument<String>("ctaLabel") ?: "Revisar agora")
                        .apply()
                    ShirubeWidgetProvider.updateAllWidgets(this)
                    result.success(null)
                }
                "consumeInitialRoute" -> {
                    val route = pendingRouteFromWidget
                    pendingRouteFromWidget = null
                    result.success(route)
                }
                "exportToAnkiDroid" -> {
                    val deckName = call.argument<String>("deckName") ?: "Shirube::Japanese"
                    val notes = call.argument<List<Map<String, String>>>("notes") ?: emptyList()
                    handleExportToAnkiDroid(deckName, notes, result)
                }
                "installApk" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    handleInstallApk(filePath, result)
                }
                else -> result.notImplemented()
            }
        }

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
        } else if (requestCode == ankiPermissionReqCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val action = pendingAnkiPermissionAction
            pendingAnkiPermissionAction = null
            action?.invoke(granted)
        }
    }

    private fun handleInstallApk(filePath: String, result: MethodChannel.Result) {
        try {
            val apkFile = File(filePath)
            if (!apkFile.exists()) {
                result.error("UPDATE_FILE_MISSING", null, null)
                return
            }
            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                apkFile
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            Log.w(logTag, "APK install launch failed: ${e.javaClass.simpleName}: ${e.message}")
            result.error("UPDATE_INSTALL_FAILED", e.message, null)
        }
    }

    private fun handleExportToAnkiDroid(
        deckName: String,
        notes: List<Map<String, String>>,
        result: MethodChannel.Result
    ) {
        val provider = packageManager.resolveContentProvider("com.ichi2.anki.flashcards", 0)
        if (provider == null) {
            result.error("ANKI_DROID_NOT_INSTALLED", null, null)
            return
        }
        val granted = ContextCompat.checkSelfPermission(this, ankiPermission) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            pendingAnkiPermissionAction?.invoke(false)
            pendingAnkiPermissionAction = { ok ->
                if (!ok) {
                    result.error("ANKI_DROID_PERMISSION_DENIED", null, null)
                } else {
                    runAnkiDroidInsert(deckName, notes, result)
                }
            }
            ActivityCompat.requestPermissions(this, arrayOf(ankiPermission), ankiPermissionReqCode)
            return
        }
        runAnkiDroidInsert(deckName, notes, result)
    }

    private fun runAnkiDroidInsert(
        deckName: String,
        notes: List<Map<String, String>>,
        result: MethodChannel.Result
    ) {
        executor.execute {
            try {
                val cr = contentResolver
                val decksUri = Uri.parse("content://com.ichi2.anki.flashcards/decks")
                val modelsUri = Uri.parse("content://com.ichi2.anki.flashcards/models")
                val notesUri = Uri.parse("content://com.ichi2.anki.flashcards/notes")

                // 1. Find or create deck
                var deckId: Long? = null
                cr.query(decksUri, arrayOf("deck_id", "deck_name"), null, null, null)?.use { c ->
                    while (c.moveToNext()) {
                        if (c.getString(1) == deckName) {
                            deckId = c.getLong(0)
                            break
                        }
                    }
                }
                if (deckId == null) {
                    val values = ContentValues().apply { put("deck_name", deckName) }
                    val inserted = cr.insert(decksUri, values)
                    deckId = inserted?.lastPathSegment?.toLongOrNull()
                }
                if (deckId == null) {
                    mainHandler.post { result.error("ANKI_DROID_DECK_ERROR", null, null) }
                    return@execute
                }

                // 2. Find Basic model (or first available 2+ field model)
                var modelId: Long? = null
                cr.query(modelsUri, arrayOf("_id", "name"), null, null, null)?.use { c ->
                    while (c.moveToNext()) {
                        val id = c.getLong(0)
                        val name = c.getString(1) ?: ""
                        if (modelId == null) modelId = id
                        if (name.equals("Basic", ignoreCase = true) || name.equals("Básico", ignoreCase = true)) {
                            modelId = id
                            break
                        }
                    }
                }
                if (modelId == null) {
                    mainHandler.post { result.error("ANKI_DROID_MODEL_ERROR", null, null) }
                    return@execute
                }

                // 3. Insert notes (AnkiDroid fields are separated by 0x1F unit separator)
                var added = 0
                var skipped = 0
                for (note in notes) {
                    val front = note["front"] ?: continue
                    val back = note["back"] ?: ""
                    val tag = note["tag"] ?: ""
                    val existing = cr.query(
                        notesUri,
                        arrayOf("_id"),
                        "tag:$tag",
                        null,
                        null
                    )?.use { it.count } ?: 0
                    if (existing > 0) {
                        skipped += 1
                        continue
                    }
                    val values = ContentValues().apply {
                        put("mid", modelId)
                        put("flds", "$front\u001f$back")
                        put("tags", "shirube $tag")
                    }
                    val noteUri = cr.insert(notesUri, values)
                    if (noteUri != null) {
                        val noteId = noteUri.lastPathSegment
                        if (noteId != null) {
                            val cardsUri = Uri.parse("content://com.ichi2.anki.flashcards/notes/$noteId/cards")
                            val moveValues = ContentValues().apply { put("deck_id", deckId) }
                            cr.update(cardsUri, moveValues, null, null)
                        }
                        added += 1
                    } else {
                        skipped += 1
                    }
                }
                mainHandler.post {
                    result.success(mapOf("added" to added, "skipped" to skipped))
                }
            } catch (e: Exception) {
                Log.w(logTag, "AnkiDroid export failed: ${e.javaClass.simpleName}: ${e.message}")
                mainHandler.post { result.error("ANKI_DROID_EXPORT_FAILED", e.message, null) }
            }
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
