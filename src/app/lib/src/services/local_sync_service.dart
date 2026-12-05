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
  });

  final List<String> addresses;
  final int port;
  final String pin;
  final bool bluetoothActive;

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

    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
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

    final ips = await _discoverLanIpv4Addresses();
    return LocalSyncHostInfo(
      addresses: ips,
      port: server.port,
      pin: guard.pin,
      bluetoothActive: btActive,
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
      // Connects directly via kernel AF_BLUETOOTH / BTPROTO_RFCOMM (no tethering).
      final script = '''
import json, socket, struct, sys

addr = sys.argv[1]
channel = int(sys.argv[2])
payload = sys.stdin.read().encode("utf-8")

sock = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
sock.settimeout(10.0)
try:
    sock.connect((addr, channel))
    sock.sendall(struct.pack("!I", len(payload)) + payload)
    header = b""
    while len(header) < 4:
        chunk = sock.recv(4 - len(header))
        if not chunk:
            raise RuntimeError("EOF")
        header += chunk
    length = struct.unpack("!I", header)[0]
    if length > 20 * 1024 * 1024:
        raise RuntimeError("TOO_LARGE")
    data = bytearray()
    while len(data) < length:
        chunk = sock.recv(min(65536, length - len(data)))
        if not chunk:
            raise RuntimeError("EOF")
        data.extend(chunk)
    sys.stdout.write(data.decode("utf-8"))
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
            '$_linuxBtRfcommChannel'
          ],
        );
        proc.stdin.write(envelope);
        await proc.stdin.close();
        final stdoutStr =
            await proc.stdout.transform(utf8.decoder).join().timeout(
                  const Duration(seconds: 12),
                );
        final exit = await proc.exitCode.timeout(const Duration(seconds: 12));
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
    // Bridges incoming direct RFCOMM frames on channel 9 to the local loopback HTTP endpoint
    // so both transports share the exact same PinGuard and atomic merge handler.
    final port = _httpServer?.port;
    if (port == null) return false;
    final bridgeScript = '''
import json, socket, struct, sys, urllib.request, urllib.error

bt_channel = int(sys.argv[1])
http_port = int(sys.argv[2])

server = socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM, socket.BTPROTO_RFCOMM)
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try:
    server.bind(("00:00:00:00:00:00", bt_channel))
    server.listen(2)
except OSError:
    sys.exit(2)

sys.stdout.write("READY\\n")
sys.stdout.flush()

while True:
    client, _ = server.accept()
    client.settimeout(10.0)
    try:
        header = b""
        while len(header) < 4:
            chunk = client.recv(4 - len(header))
            if not chunk:
                break
            header += chunk
        if len(header) < 4:
            continue
        length = struct.unpack("!I", header)[0]
        if length > 20 * 1024 * 1024:
            continue
        data = bytearray()
        while len(data) < length:
            chunk = client.recv(min(65536, length - len(data)))
            if not chunk:
                break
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
''';

    try {
      final proc = await Process.start(
        'python3',
        <String>['-c', bridgeScript, '$_linuxBtRfcommChannel', '$port'],
      );
      _linuxBtHostProc = proc;
      final firstLine = await proc.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .first
          .timeout(const Duration(seconds: 2));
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

  Future<List<String>> _discoverLanIpv4Addresses() async {
    final ips = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            ips.add(addr.address);
          }
        }
      }
    } on Object {
      // Fallback to loopback for USB adb reverse.
    }
    if (ips.isEmpty) {
      ips.add('127.0.0.1');
    }
    return ips;
  }
}
