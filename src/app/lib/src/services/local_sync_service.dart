import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shirube_core/shirube_core.dart';

class PairedBluetoothDevice {
  const PairedBluetoothDevice({required this.name, required this.address});

  final String name;
  final String address;
}

class LocalSyncHostInfo {
  const LocalSyncHostInfo({
    required this.addresses,
    required this.port,
    required this.pin,
    required this.bluetoothActive,
    this.usbTunnelActive = false,
  });

  final List<String> addresses;
  final int port;
  final String pin;
  final bool bluetoothActive;
  final bool usbTunnelActive;

  String get primaryAddress =>
      addresses.isEmpty ? '127.0.0.1:$port' : '${addresses.first}:$port';
}

/// Serverless peer-to-peer sync over Wi-Fi LAN, USB cable (adb reverse), and direct Bluetooth RFCOMM.
class LocalSyncService {
  LocalSyncService({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static const MethodChannel _btChannel =
      MethodChannel('org.shirube.shirube_app/bluetooth_sync');
  static const int _linuxBtRfcommChannel = 9;

  final http.Client _http;
  HttpServer? _httpServer;
  Process? _linuxBtHostProc;
  Timer? _idleTimer;
  int? _usbReversePort;

  bool get isHosting => _httpServer != null || _linuxBtHostProc != null;

  Future<LocalSyncHostInfo> startHost({
    required LocalSyncPayload Function() readLocalPayload,
    required Future<void> Function(LocalSyncPayload merged) onMerged,
    int port = LocalSyncPayload.defaultPort,
  }) async {
    await stopHost();
    if (kIsWeb) {
      throw const DomainError('SYNC_HOST_UNSUPPORTED_WEB');
    }

    final guard =
        PinGuard.create(ttl: const Duration(minutes: 5), maxAttempts: 5);

    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } on SocketException {
      // Fallback to an OS-assigned free port if the preferred port is held
      // (for example by an active adb reverse tunnel on Android).
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _httpServer = server;

    server.listen((request) async {
      await _handleHttpRequest(
        request: request,
        guard: guard,
        readLocalPayload: readLocalPayload,
        onMerged: onMerged,
      );
    });

    var btActive = false;
    if (Platform.isAndroid) {
      btActive = await _startAndroidBluetoothHost(
        guard: guard,
        readLocalPayload: readLocalPayload,
        onMerged: onMerged,
      );
    } else if (Platform.isLinux) {
      btActive = await _startLinuxBluetoothHost(
        guard: guard,
        readLocalPayload: readLocalPayload,
        onMerged: onMerged,
      );
    }

    // Automatically shut down ephemeral host after 5 minutes of inactivity.
    _idleTimer = Timer(const Duration(minutes: 5), () {
      unawaited(stopHost());
    });

    final usbTunnelActive = (!Platform.isAndroid && !Platform.isIOS)
        ? await _trySetupAdbReverse(server.port)
        : false;
    _usbReversePort = usbTunnelActive ? LocalSyncPayload.defaultPort : null;

    final ips = await _discoverLanIpv4Addresses();
    return LocalSyncHostInfo(
      addresses: ips,
      port: server.port,
      pin: guard.pin,
      bluetoothActive: btActive,
      usbTunnelActive: usbTunnelActive,
    );
  }

  Future<void> stopHost() async {
    _idleTimer?.cancel();
    _idleTimer = null;

    final server = _httpServer;
    _httpServer = null;
    if (server != null) {
      await server.close(force: true);
    }

    final proc = _linuxBtHostProc;
    _linuxBtHostProc = null;
    if (proc != null) {
      proc.kill();
    }

    final revPort = _usbReversePort;
    _usbReversePort = null;
    if (revPort != null && !kIsWeb && !Platform.isAndroid && !Platform.isIOS) {
      await _tryRemoveAdbReverse(revPort);
    }

    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _btChannel.invokeMethod<void>('stopBluetoothHost');
      } on Object {
        // Ignore if channel was not listening.
      }
    }
  }

  Future<LocalSyncPayload> syncWithHttpHost({
    required String hostAddress,
    required String pin,
    required LocalSyncPayload localPayload,
  }) async {
    final normalized = hostAddress.trim();
    if (normalized.isEmpty) {
      throw const DomainError('SYNC_INVALID_ADDRESS');
    }
    final withScheme =
        normalized.startsWith('http://') ? normalized : 'http://$normalized';
    final uri = Uri.parse('$withScheme/shirube-sync/v1/exchange');

    try {
      final response = await _http
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json',
              'X-Shirube-Pin': pin.trim(),
            },
            body: localPayload.encodeJson(),
          )
          .timeout(LocalSyncPayload.defaultTimeout);

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const DomainError('SYNC_PIN_INVALID');
      }
      if (response.statusCode == 423) {
        throw const DomainError('SYNC_PIN_LOCKED');
      }
      if (response.statusCode == 410) {
        throw const DomainError('SYNC_PIN_EXPIRED');
      }
      if (response.statusCode == 400) {
        final Object? error;
        try {
          error = jsonDecode(response.body);
        } on FormatException {
          throw const DomainError('SYNC_CORRUPT_JSON');
        }
        if (error is Map<String, Object?> &&
            error.length == 1 &&
            (error['code'] == 'SYNC_UNKNOWN_FIELD' ||
                error['code'] == 'SYNC_UNSUPPORTED_VERSION')) {
          throw const DomainError('SYNC_UNSUPPORTED_VERSION');
        }
      }
      if (response.statusCode != 200) {
        throw DomainError('SYNC_HTTP_ERROR', <String, Object?>{
          'status': response.statusCode,
        });
      }

      // Validate the entire remote response in memory before any SQLite write.
      final remoteMerged = LocalSyncPayload.decodeJson(response.body);
      return LocalSyncEngine.merge(localPayload, remoteMerged);
    } on TimeoutException {
      throw const DomainError('SYNC_TIMEOUT');
    } on SocketException {
      throw const DomainError('SYNC_UNREACHABLE');
    }
  }

  Future<List<PairedBluetoothDevice>> listPairedBluetoothDevices() async {
    if (kIsWeb) return const <PairedBluetoothDevice>[];

    if (Platform.isAndroid) {
      try {
        final raw =
            await _btChannel.invokeMethod<List<Object?>>('listPairedDevices');
        if (raw == null) return const <PairedBluetoothDevice>[];
        return raw
            .whereType<Map<Object?, Object?>>()
            .map(
              (m) => PairedBluetoothDevice(
                name: (m['name'] as String?) ?? 'Unknown',
                address: (m['address'] as String?) ?? '',
              ),
            )
            .where((d) => d.address.isNotEmpty)
            .toList();
      } on Object {
        return const <PairedBluetoothDevice>[];
      }
    }

    if (Platform.isLinux) {
      try {
        final result = await Process.run(
                'bluetoothctl', const <String>['devices', 'Paired'])
            .timeout(const Duration(seconds: 5));
        if (result.exitCode != 0) return const <PairedBluetoothDevice>[];
        final lines = (result.stdout as String).split('\n');
        final pattern = RegExp(r'^Device\s+([0-9A-Fa-f:]{17})\s+(.+)$');
        final devices = <PairedBluetoothDevice>[];
        for (final line in lines) {
          final match = pattern.firstMatch(line.trim());
          if (match != null) {
            devices.add(
              PairedBluetoothDevice(
                address: match.group(1)!,
                name: match.group(2)!.trim(),
              ),
            );
          }
        }
        return devices;
      } on Object {
        return const <PairedBluetoothDevice>[];
      }
    }

    return const <PairedBluetoothDevice>[];
  }

  Future<LocalSyncPayload> syncViaBluetooth({
    required String deviceAddress,
    required String pin,
    required LocalSyncPayload localPayload,
  }) async {
    if (kIsWeb) {
      throw const DomainError('SYNC_BT_UNSUPPORTED');
    }

    final envelope = jsonEncode(<String, Object?>{
      'pin': pin.trim(),
      'payload': jsonDecode(localPayload.encodeJson()),
    });

    if (Platform.isAndroid) {
      try {
        final responseJson = await _btChannel.invokeMethod<String>(
          'syncViaBluetooth',
          <String, Object?>{
            'address': deviceAddress.trim(),
            'uuid': LocalSyncPayload.bluetoothSppUuid,
            'channel': _linuxBtRfcommChannel,
            'envelope': envelope,
          },
        ).timeout(const Duration(seconds: 12));

        if (responseJson == null || responseJson.isEmpty) {
          throw const DomainError('SYNC_BT_FAILED');
        }
        return _parseBluetoothEnvelopeResponse(responseJson, localPayload);
      } on PlatformException catch (err) {
        throw DomainError(err.code.isNotEmpty ? err.code : 'SYNC_BT_FAILED');
      } on TimeoutException {
        throw const DomainError('SYNC_TIMEOUT');
      }
    }

    if (Platform.isLinux) {
      // Connects directly via BlueZ D-Bus ProfileManager1 (resolves Android's dynamic SDP
      // RFCOMM channel with zero root/tethering), falling back to raw AF_BLUETOOTH channel 9.
      final script = r'''
import os, socket, struct, sys, threading

addr = sys.argv[1].upper()
uuid = sys.argv[2]
fallback_channel = int(sys.argv[3])
payload = sys.stdin.read().encode("utf-8")


def exchange_on_sock(sock):
    sock.settimeout(10.0)
    sock.sendall(struct.pack("!I", len(payload)) + payload)
    header = b""
    while len(header) < 4:
        chunk = sock.recv(4 - len(header))
        if not chunk:
            raise RuntimeError("EOF")
        header += chunk
    length = struct.unpack("!I", header)[0]
    if length <= 0 or length > 20 * 1024 * 1024:
        raise RuntimeError("TOO_LARGE")
    data = bytearray()
    while len(data) < length:
        chunk = sock.recv(min(65536, length - len(data)))
        if not chunk:
            raise RuntimeError("EOF")
        data.extend(chunk)
    return data.decode("utf-8")


try:
    import dbus, dbus.service, dbus.mainloop.glib
    from gi.repository import GLib

    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    loop = GLib.MainLoop()
    result = {"text": None, "err": None}

    class ClientProfile(dbus.service.Object):
        @dbus.service.method("org.bluez.Profile1", in_signature="", out_signature="")
        def Release(self):
            pass

        @dbus.service.method("org.bluez.Profile1", in_signature="oha{sv}", out_signature="")
        def NewConnection(self, path, fd, properties):
            raw_fd = fd.take()
            os.set_blocking(raw_fd, True)
            def worker():
                sock = socket.fromfd(raw_fd, socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
                os.close(raw_fd)
                sock.setblocking(True)
                try:
                    result["text"] = exchange_on_sock(sock)
                except Exception as exc:
                    result["err"] = str(exc)
                finally:
                    sock.close()
                    GLib.idle_add(loop.quit)
            threading.Thread(target=worker, daemon=True).start()

        @dbus.service.method("org.bluez.Profile1", in_signature="o", out_signature="")
        def RequestDisconnection(self, path):
            pass

    obj_path = f"/org/shirube/bt_client_{os.getpid()}"
    profile = ClientProfile(bus, obj_path)
    mgr = dbus.Interface(bus.get_object("org.bluez", "/org/bluez"), "org.bluez.ProfileManager1")
    mgr.RegisterProfile(obj_path, uuid, {"Name": "ShirubeSyncClient", "Role": "client"})

    om = dbus.Interface(bus.get_object("org.bluez", "/"), "org.freedesktop.DBus.ObjectManager")
    dev_path = None
    for path, ifaces in om.GetManagedObjects().items():
        dev = ifaces.get("org.bluez.Device1")
        if dev and str(dev.get("Address", "")).upper() == addr:
            dev_path = path
            break

    if dev_path is None:
        mgr.UnregisterProfile(obj_path)
        sys.exit(3)

    def do_connect():
        try:
            dev_iface = dbus.Interface(bus.get_object("org.bluez", dev_path), "org.bluez.Device1")
            dev_iface.ConnectProfile(uuid, timeout=10)
        except Exception as exc:
            if result["text"] is None:
                result["err"] = str(exc)
                GLib.idle_add(loop.quit)

    threading.Thread(target=do_connect, daemon=True).start()
    GLib.timeout_add_seconds(11, loop.quit)
    loop.run()
    try:
        mgr.UnregisterProfile(obj_path)
    except Exception:
        pass

    if result["text"]:
        sys.stdout.write(result["text"])
        sys.exit(0)
except Exception:
    pass

sock = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
try:
    sock.settimeout(10.0)
    sock.connect((addr, fallback_channel))
    sys.stdout.write(exchange_on_sock(sock))
finally:
    sock.close()
''';
      try {
        final proc = await Process.start(
          'python3',
          <String>[
            '-c',
            script,
            deviceAddress.trim(),
            LocalSyncPayload.bluetoothSppUuid,
            '$_linuxBtRfcommChannel',
          ],
        );
        proc.stdin.write(envelope);
        await proc.stdin.close();
        final stdoutStr =
            await proc.stdout.transform(utf8.decoder).join().timeout(
                  const Duration(seconds: 14),
                );
        final exit = await proc.exitCode.timeout(const Duration(seconds: 14));
        if (exit != 0 || stdoutStr.trim().isEmpty) {
          throw const DomainError('SYNC_BT_UNREACHABLE');
        }
        return _parseBluetoothEnvelopeResponse(stdoutStr, localPayload);
      } on TimeoutException {
        throw const DomainError('SYNC_TIMEOUT');
      }
    }

    throw const DomainError('SYNC_BT_UNSUPPORTED');
  }

  LocalSyncPayload _parseBluetoothEnvelopeResponse(
    String raw,
    LocalSyncPayload localPayload,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const DomainError('SYNC_CORRUPT_JSON');
    }
    if (decoded is! Map<String, Object?>) {
      throw const DomainError('SYNC_CORRUPT_JSON');
    }
    final errorCode = decoded['error'];
    if (errorCode is String && errorCode.isNotEmpty) {
      throw DomainError(errorCode);
    }
    final payloadObj = decoded['payload'];
    if (payloadObj is! Map<String, Object?>) {
      throw const DomainError('SYNC_CORRUPT_JSON');
    }
    final remote = LocalSyncPayload.decodeJson(jsonEncode(payloadObj));
    return LocalSyncEngine.merge(localPayload, remote);
  }

  Future<bool> _startAndroidBluetoothHost({
    required PinGuard guard,
    required LocalSyncPayload Function() readLocalPayload,
    required Future<void> Function(LocalSyncPayload merged) onMerged,
  }) async {
    _btChannel.setMethodCallHandler((call) async {
      if (call.method == 'onBluetoothExchange') {
        final rawEnvelope = call.arguments as String? ?? '';
        return _processBluetoothEnvelope(
          rawEnvelope: rawEnvelope,
          guard: guard,
          readLocalPayload: readLocalPayload,
          onMerged: onMerged,
        );
      }
      return null;
    });
    try {
      final started = await _btChannel.invokeMethod<bool>(
        'startBluetoothHost',
        <String, Object?>{
          'uuid': LocalSyncPayload.bluetoothSppUuid,
        },
      );
      return started ?? false;
    } on Object {
      return false;
    }
  }

  Future<bool> _startLinuxBluetoothHost({
    required PinGuard guard,
    required LocalSyncPayload Function() readLocalPayload,
    required Future<void> Function(LocalSyncPayload merged) onMerged,
  }) async {
    // Registers the Shirube SPP UUID via BlueZ D-Bus ProfileManager1 (unprivileged SDP
    // advertising so Android connects using standard createRfcommSocketToServiceRecord)
    // and bridges incoming frames to the loopback HTTP endpoint so both transports share
    // the exact same PinGuard and atomic merge handler. Falls back to raw RFCOMM ch 9.
    final port = _httpServer?.port;
    if (port == null) return false;
    final bridgeScript = r'''
import json, os, signal, socket, struct, sys, threading, urllib.request, urllib.error

bt_channel = int(sys.argv[1])
http_port = int(sys.argv[2])
uuid = sys.argv[3]


def handle_client_sock(client):
    client.settimeout(10.0)
    try:
        header = b""
        while len(header) < 4:
            chunk = client.recv(4 - len(header))
            if not chunk:
                return
            header += chunk
        length = struct.unpack("!I", header)[0]
        if length <= 0 or length > 20 * 1024 * 1024:
            return
        data = bytearray()
        while len(data) < length:
            chunk = client.recv(min(65536, length - len(data)))
            if not chunk:
                return
            data.extend(chunk)
        env = json.loads(data.decode("utf-8"))
        pin = str(env.get("pin", ""))
        body = json.dumps(env.get("payload", {})).encode("utf-8")
        req = urllib.request.Request(
            f"http://127.0.0.1:{http_port}/shirube-sync/v1/exchange",
            data=body,
            headers={"Content-Type": "application/json", "X-Shirube-Pin": pin},
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=8) as resp:
                merged = json.loads(resp.read().decode("utf-8"))
                out = json.dumps({"payload": merged}).encode("utf-8")
        except urllib.error.HTTPError as e:
            err_body = json.loads(e.read().decode("utf-8"))
            out = json.dumps({"error": err_body.get("code", "SYNC_FAILED")}).encode("utf-8")
        client.sendall(struct.pack("!I", len(out)) + out)
    except Exception:
        pass
    finally:
        client.close()


try:
    import dbus, dbus.service, dbus.mainloop.glib
    from gi.repository import GLib

    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    loop = GLib.MainLoop()

    class ServerProfile(dbus.service.Object):
        @dbus.service.method("org.bluez.Profile1", in_signature="", out_signature="")
        def Release(self):
            GLib.idle_add(loop.quit)

        @dbus.service.method("org.bluez.Profile1", in_signature="oha{sv}", out_signature="")
        def NewConnection(self, path, fd, properties):
            raw_fd = fd.take()
            os.set_blocking(raw_fd, True)
            def worker():
                sock = socket.fromfd(raw_fd, socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
                os.close(raw_fd)
                sock.setblocking(True)
                handle_client_sock(sock)
            threading.Thread(target=worker, daemon=True).start()

        @dbus.service.method("org.bluez.Profile1", in_signature="o", out_signature="")
        def RequestDisconnection(self, path):
            pass

    obj_path = f"/org/shirube/bt_host_{os.getpid()}"
    profile = ServerProfile(bus, obj_path)
    mgr = dbus.Interface(bus.get_object("org.bluez", "/org/bluez"), "org.bluez.ProfileManager1")
    mgr.RegisterProfile(obj_path, uuid, {
        "Name": "ShirubeSync",
        "Role": "server",
        "Channel": dbus.UInt16(bt_channel),
        "RequireAuthentication": dbus.Boolean(False),
        "RequireAuthorization": dbus.Boolean(False),
    })

    def stop_handler(*_args):
        try:
            mgr.UnregisterProfile(obj_path)
        except Exception:
            pass
        GLib.idle_add(loop.quit)

    signal.signal(signal.SIGTERM, stop_handler)
    signal.signal(signal.SIGINT, stop_handler)

    sys.stdout.write("READY\n")
    sys.stdout.flush()
    loop.run()
    sys.exit(0)
except Exception:
    pass

server = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try:
    server.bind(("00:00:00:00:00:00", bt_channel))
    server.listen(2)
except OSError:
    sys.exit(2)

sys.stdout.write("READY\n")
sys.stdout.flush()

while True:
    client, _ = server.accept()
    threading.Thread(target=handle_client_sock, args=(client,), daemon=True).start()
''';

    try {
      final proc = await Process.start(
        'python3',
        <String>[
          '-c',
          bridgeScript,
          '$_linuxBtRfcommChannel',
          '$port',
          LocalSyncPayload.bluetoothSppUuid,
        ],
      );
      _linuxBtHostProc = proc;
      final firstLine = await proc.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .first
          .timeout(const Duration(seconds: 3));
      return firstLine.trim() == 'READY';
    } on Object {
      _linuxBtHostProc?.kill();
      _linuxBtHostProc = null;
      return false;
    }
  }

  Future<String> _processBluetoothEnvelope({
    required String rawEnvelope,
    required PinGuard guard,
    required LocalSyncPayload Function() readLocalPayload,
    required Future<void> Function(LocalSyncPayload merged) onMerged,
  }) async {
    try {
      final decoded = jsonDecode(rawEnvelope);
      if (decoded is! Map<String, Object?>) {
        return jsonEncode(<String, Object?>{'error': 'SYNC_CORRUPT_JSON'});
      }
      final pin = (decoded['pin'] as String?) ?? '';
      if (!guard.verify(pin)) {
        return jsonEncode(<String, Object?>{'error': 'SYNC_PIN_INVALID'});
      }
      final payloadObj = decoded['payload'];
      if (payloadObj is! Map<String, Object?>) {
        return jsonEncode(<String, Object?>{'error': 'SYNC_CORRUPT_JSON'});
      }
      final remote = LocalSyncPayload.decodeJson(jsonEncode(payloadObj));
      final merged = LocalSyncEngine.merge(readLocalPayload(), remote);
      await onMerged(merged);
      return jsonEncode(
          <String, Object?>{'payload': jsonDecode(merged.encodeJson())});
    } on DomainError catch (err) {
      return jsonEncode(<String, Object?>{'error': err.code});
    } on FormatException {
      return jsonEncode(<String, Object?>{'error': 'SYNC_CORRUPT_JSON'});
    }
  }

  Future<void> _handleHttpRequest({
    required HttpRequest request,
    required PinGuard guard,
    required LocalSyncPayload Function() readLocalPayload,
    required Future<void> Function(LocalSyncPayload merged) onMerged,
  }) async {
    final res = request.response;
    res.headers.contentType = ContentType.json;

    if (request.method != 'POST' ||
        request.uri.path != '/shirube-sync/v1/exchange') {
      res.statusCode = HttpStatus.notFound;
      res.write(jsonEncode(<String, Object?>{'code': 'SYNC_NOT_FOUND'}));
      await res.close();
      return;
    }

    final candidatePin = request.headers.value('x-shirube-pin') ?? '';
    try {
      if (!guard.verify(candidatePin)) {
        res.statusCode = HttpStatus.unauthorized;
        res.write(jsonEncode(<String, Object?>{'code': 'SYNC_PIN_INVALID'}));
        await res.close();
        return;
      }
    } on DomainError catch (err) {
      res.statusCode =
          err.code == 'SYNC_PIN_LOCKED' ? HttpStatus.locked : HttpStatus.gone;
      res.write(jsonEncode(<String, Object?>{'code': err.code}));
      await res.close();
      return;
    }

    try {
      final rawBody = await utf8.decoder.bind(request).join();
      final remote = LocalSyncPayload.decodeJson(rawBody);
      final merged = LocalSyncEngine.merge(readLocalPayload(), remote);
      await onMerged(merged);

      res.statusCode = HttpStatus.ok;
      res.write(merged.encodeJson());
      await res.close();
    } on DomainError catch (err) {
      res.statusCode = HttpStatus.badRequest;
      res.write(jsonEncode(<String, Object?>{'code': err.code}));
      await res.close();
    }
  }

  Future<void> _tryRemoveAdbReverse(int port) async {
    final home = Platform.environment['HOME'] ?? '';
    final candidates = <String>[
      'adb',
      if (home.isNotEmpty) '$home/.local/share/android-sdk/platform-tools/adb',
      if (home.isNotEmpty) '$home/Android/Sdk/platform-tools/adb',
    ];
    for (final bin in candidates) {
      if (bin != 'adb' && !File(bin).existsSync()) continue;
      try {
        await Process.run(
          bin,
          <String>['reverse', '--remove', 'tcp:$port'],
        ).timeout(const Duration(seconds: 2));
        return;
      } on Object {
        // Best-effort cleanup.
      }
    }
  }

  static List<String> adbReverseSetupArgs(int hostPort) => <String>[
        'reverse',
        'tcp:${LocalSyncPayload.defaultPort}',
        'tcp:$hostPort',
      ];

  Future<bool> _trySetupAdbReverse(int port) async {
    final home = Platform.environment['HOME'] ?? '';
    final candidates = <String>[
      'adb',
      if (home.isNotEmpty) '$home/.local/share/android-sdk/platform-tools/adb',
      if (home.isNotEmpty) '$home/Android/Sdk/platform-tools/adb',
    ];
    for (final bin in candidates) {
      if (bin != 'adb' && !File(bin).existsSync()) continue;
      try {
        final result = await Process.run(
          bin,
          adbReverseSetupArgs(port),
        ).timeout(const Duration(seconds: 3));
        if (result.exitCode == 0) {
          return true;
        }
      } on Object {
        // Best-effort: adb may not be installed or no Android device may be connected.
      }
    }
    return false;
  }

  /// Ranks LAN IPv4 addresses so physical NICs (en*/eth*/wl*) precede Docker/VPN bridges.
  static List<String> rankLanAddresses(
    List<({String ifaceName, String address})> candidates,
  ) {
    bool isVirtual(String iface) {
      final lower = iface.toLowerCase();
      const prefixes = <String>[
        'docker',
        'br-',
        'veth',
        'virbr',
        'podman',
        'cni',
        'flannel',
        'lxc',
        'tailscale',
        'wg',
        'tun',
        'tap',
        'utun',
        'vboxnet',
        'vmnet',
      ];
      return prefixes.any(lower.startsWith);
    }

    int score(({String ifaceName, String address}) entry) {
      if (isVirtual(entry.ifaceName)) return 100;
      if (entry.address.startsWith('192.168.')) return 0;
      if (entry.address.startsWith('10.')) return 1;
      if (entry.address.startsWith('172.')) return 2;
      return 10;
    }

    final sorted = List<({String ifaceName, String address})>.from(candidates)
      ..sort((a, b) => score(a).compareTo(score(b)));
    final seen = <String>{};
    final result = <String>[];
    for (final item in sorted) {
      if (seen.add(item.address)) {
        result.add(item.address);
      }
    }
    return result;
  }

  Future<List<String>> _discoverLanIpv4Addresses() async {
    final raw = <({String ifaceName, String address})>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            raw.add((ifaceName: iface.name, address: addr.address));
          }
        }
      }
    } on Object {
      // Fallback to loopback for USB adb reverse.
    }
    final ips = rankLanAddresses(raw);
    if (ips.isEmpty) {
      ips.add('127.0.0.1');
    }
    return ips;
  }
}
