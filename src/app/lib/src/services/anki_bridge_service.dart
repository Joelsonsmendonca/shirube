import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shirube_core/shirube_core.dart';

class AnkiBridgeResult {
  const AnkiBridgeResult({
    required this.addedCount,
    required this.skippedCount,
    required this.target,
  });

  final int addedCount;
  final int skippedCount;
  final String target;
}

/// Bridges learned items to native AnkiDroid (Android ContentProvider) or Desktop AnkiConnect.
class AnkiBridgeService {
  AnkiBridgeService({
    http.Client? httpClient,
    this.ankiConnectUrl = 'http://127.0.0.1:8765',
  }) : _http = httpClient ?? http.Client();

  static const MethodChannel _channel =
      MethodChannel('org.shirube.shirube_app/platform_bridge');

  final http.Client _http;
  final String ankiConnectUrl;

  Future<AnkiBridgeResult> exportNotes(List<AnkiNoteDraft> notes) async {
    if (notes.isEmpty) {
      return const AnkiBridgeResult(
        addedCount: 0,
        skippedCount: 0,
        target: 'none',
      );
    }

    if (!kIsWeb && Platform.isAndroid) {
      return _exportToAnkiDroid(notes);
    }
    if (!kIsWeb &&
        (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
      return _exportToAnkiConnect(notes);
    }
    throw const DomainError('ANKI_PLATFORM_UNSUPPORTED');
  }

  Future<AnkiBridgeResult> _exportToAnkiDroid(List<AnkiNoteDraft> notes) async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'exportToAnkiDroid',
        <String, Object?>{
          'deckName': notes.first.deckName,
          'notes': notes
              .map(
                (n) => <String, String>{
                  'front': n.front,
                  'back': n.backText,
                  'tag': n.uniqueTag,
                },
              )
              .toList(),
        },
      );
      if (raw == null) {
        throw const DomainError('ANKI_DROID_FAILED');
      }
      final added = (raw['added'] as int?) ?? 0;
      final skipped = (raw['skipped'] as int?) ?? 0;
      return AnkiBridgeResult(
        addedCount: added,
        skippedCount: skipped,
        target: 'ankidroid',
      );
    } on PlatformException catch (err) {
      throw DomainError(
          err.code.isNotEmpty ? err.code : 'ANKI_DROID_UNAVAILABLE');
    }
  }

  Future<AnkiBridgeResult> _exportToAnkiConnect(
      List<AnkiNoteDraft> notes) async {
    final uri = Uri.parse(ankiConnectUrl);
    try {
      // Ensure deck exists before adding notes (strict 5s timeout outside any DB tx).
      final createResp = await _http
          .post(
            uri,
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: AnkiExportCodec.buildAnkiConnectCreateDeckRequest(
              deckName: notes.first.deckName,
            ),
          )
          .timeout(AnkiExportCodec.ankiConnectTimeout);
      if (createResp.statusCode != 200) {
        throw const DomainError('ANKI_CONNECT_UNREACHABLE');
      }

      final addResp = await _http
          .post(
            uri,
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: AnkiExportCodec.buildAnkiConnectAddNotesRequest(notes),
          )
          .timeout(AnkiExportCodec.ankiConnectTimeout);
      if (addResp.statusCode != 200) {
        throw const DomainError('ANKI_CONNECT_UNREACHABLE');
      }

      final parsed =
          AnkiExportCodec.parseAnkiConnectAddNotesResponse(addResp.body);
      return AnkiBridgeResult(
        addedCount: parsed.addedCount,
        skippedCount: parsed.duplicateCount,
        target: 'ankiconnect',
      );
    } on TimeoutException {
      throw const DomainError('ANKI_CONNECT_UNREACHABLE');
    } on SocketException {
      throw const DomainError('ANKI_CONNECT_UNREACHABLE');
    }
  }
}
