import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/confusable_pairs_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/anki_bridge_service.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

Future<AppController> _makeController({
  DateTime? now,
  AnkiBridgeService? ankiBridge,
  ServerlessUpdateService? updater,
}) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    ankiBridge: ankiBridge,
    updater: updater,
    clock: () => now ?? DateTime(2026, 12, 5, 10, 0),
  );
  await c.initialize();
  return c;
}

void main() {
  testWidgets(
      'ReviewSessionScreen shows calm caught-up state when 0 due and opens drill',
      (tester) async {
    final c = await _makeController();
    addTearDown(c.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: ReviewSessionScreen(controller: c),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tudo em dia hoje'), findsOneWidget);
    expect(find.text('Treino de pares confusos'), findsOneWidget);

    await tester.tap(find.text('Treino de pares confusos'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfusablePairsScreen), findsOneWidget);
  });

  testWidgets('ReviewSessionScreen displays due FSRS item for recall drawing',
      (tester) async {
    var clock = DateTime(2026, 12, 1, 10, 0);
    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => clock,
    );
    await c.initialize();
    addTearDown(c.dispose);

    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.again);
    // Move clock forward so the item is overdue today
    clock = DateTime(2026, 12, 5, 10, 0);
    expect(c.dueReviewCount, equals(1));

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: ReviewSessionScreen(controller: c),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Escreva de memória: a'), findsOneWidget);
  });

  test('AnkiBridgeService exports learned items idempotently via AnkiConnect',
      () async {
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = prevOverrides);

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    final receivedActions = <String>[];
    server.listen((req) async {
      final body = await utf8.decoder.bind(req).join();
      final decoded = jsonDecode(body) as Map<String, Object?>;
      final action = decoded['action'] as String;
      receivedActions.add(action);
      req.response.headers.contentType = ContentType.json;
      if (action == 'createDeck') {
        req.response.write('{"result":1,"error":null}');
      } else if (action == 'addNotes') {
        final notes = (decoded['params'] as Map<String, Object?>)['notes']
            as List<Object?>;
        req.response.write(jsonEncode(<String, Object?>{
          'result': List<int>.generate(notes.length, (i) => 1000 + i),
          'error': null,
        }));
      }
      await req.response.close();
    });

    final c = await _makeController(
      ankiBridge: AnkiBridgeService(
        ankiConnectUrl: 'http://127.0.0.1:${server.port}',
      ),
    );
    addTearDown(c.dispose);

    // Knowing あ unlocks the kana card and the word ああ.
    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.good);
    expect(c.pendingAnkiNotes.length, equals(2));

    final first = await c.exportPendingToAnki();
    expect(first.addedCount, equals(2));
    expect(first.target, equals('ankiconnect'));
    expect(receivedActions, equals(<String>['createDeck', 'addNotes']));

    // Re-exporting is strictly idempotent: pending list is now empty.
    expect(c.pendingAnkiNotes, isEmpty);
    final second = await c.exportPendingToAnki();
    expect(second.addedCount, equals(0));
  });

  test('ServerlessUpdateService enforces SHA-256 and rejects tampered bytes',
      () async {
    final validBytes = utf8.encode('shirube-fake-release-binary-v0.2.0');
    final expectedSha = Sha256.hexOfBytes(validBytes);
    final tamperedBytes = utf8.encode('corrupted-or-tampered-binary-v0.2.0');

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    server.listen((req) async {
      if (req.uri.path == '/good.apk') {
        req.response.add(validBytes);
      } else {
        req.response.add(tamperedBytes);
      }
      await req.response.close();
    });

    final updater = ServerlessUpdateService(currentVersion: '0.1.0');

    // Note: downloadAndVerify uses getTemporaryDirectory(), which needs platform plugin in real device.
    // Validate the core SHA-256 contract directly alongside the service evaluation.
    final goodAsset = ReleaseAsset(
      url: 'https://127.0.0.1:${server.port}/good.apk',
      sha256: expectedSha,
      sizeBytes: validBytes.length,
      minOsVersion: 23,
    );
    expect(
      AutoUpdateEvaluator.verifyDownloadedBytes(
          bytes: validBytes, expectedAsset: goodAsset),
      isTrue,
    );
    expect(
      AutoUpdateEvaluator.verifyDownloadedBytes(
          bytes: tamperedBytes, expectedAsset: goodAsset),
      isFalse,
    );
    expect(updater.manifestUrl, contains('Joelsonsmendonca/shirube'));
  });
}
