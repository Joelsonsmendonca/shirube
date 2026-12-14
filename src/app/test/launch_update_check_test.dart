import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/settings_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

final _notes = jsonEncode(<String, Object?>{
  'version': '0.9.0',
  'notes': <String, Object?>{
    'en': <String>['Review always visible.'],
    'pt-BR': <String>['Revisão sempre visível.'],
  },
});

final _manifest = jsonEncode(<String, Object?>{
  'version': '0.9.0',
  'publishedAtUtc': '2026-12-05T06:00:00.000Z',
  'notesUrl': 'https://github.com/example/shirube/releases/tag/v0.9.0',
  'assets': <String, Object?>{
    for (final key in <String>[
      'linux-x64',
      'windows-x64',
      'macos-universal',
      'android-arm64',
    ])
      key: <String, Object?>{
        'url': 'https://example.invalid/$key.bin',
        'sha256': Sha256.hexOfBytes(utf8.encode(key)),
        'sizeBytes': key.length,
        'minOsVersion': 0,
      },
  },
});

void main() {
  late MemoryLocalStore store;
  late int requests;
  late int notesRequests;
  late int downloads;
  late bool online;
  late DateTime now;

  setUp(() {
    store = MemoryLocalStore();
    requests = 0;
    notesRequests = 0;
    downloads = 0;
    online = true;
    now = DateTime(2026, 12, 5, 9, 0);
  });

  Future<AppController> launch() async {
    final controller = AppController(
      content: testContent(),
      store: store,
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => now,
      updater: ServerlessUpdateService(
        currentVersion: '0.1.0',
        httpClient: MockClient((req) async {
          if (req.url.path.endsWith('/notes.json')) {
            notesRequests++;
            return http.Response.bytes(utf8.encode(_notes), 200);
          }
          if (req.url.path.endsWith('.bin')) {
            downloads++;
            return http.Response('', 404);
          }
          requests++;
          if (!online) throw http.ClientException('offline');
          return http.Response(_manifest, 200);
        }),
      ),
    );
    await controller.initialize();
    await controller.completeOnboarding();
    await controller.checkForUpdatesOnLaunch();
    return controller;
  }

  test('first launch finds the new version', () async {
    final c = await launch();
    expect(requests, 1);
    expect(c.launchDetectedUpdate?.latestVersion, '0.9.0');
  });

  test('checks at most once per local day', () async {
    await launch();
    now = DateTime(2026, 12, 5, 23, 59);
    final again = await launch();
    expect(requests, 1);
    expect(again.launchDetectedUpdate, isNull);

    now = DateTime(2026, 12, 6, 0, 1);
    await launch();
    expect(requests, 2);
  });

  test('offline stays silent and retries on the next launch', () async {
    online = false;
    final c = await launch();
    expect(c.launchDetectedUpdate, isNull);

    online = true;
    await launch();
    expect(requests, 2);
  });

  test('a clock moved back does not trigger another check', () async {
    await launch();
    now = DateTime(2026, 12, 3, 9, 0);
    await launch();
    expect(requests, 1);
  });

  testWidgets('the launch notice opens Settings with the install button ready',
      (tester) async {
    final c = await launch();
    addTearDown(c.dispose);
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    expect(find.text('A versão 0.9.0 está disponível para instalar.'),
        findsOneWidget);
    // Rendered as an inline Home banner, never a bottom SnackBar covering actions.
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.text('Ver'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Instalar 0.9.0'), 300,
        scrollable: find
            .descendant(
                of: find.byType(SettingsScreen),
                matching: find.byType(Scrollable))
            .first);
    await tester.pumpAndSettle();
    expect(find.text('Instalar 0.9.0'), findsOneWidget);

    await tester.tap(find.text('Instalar 0.9.0'));
    await tester.pumpAndSettle();
    expect(notesRequests, 1);
    expect(find.text('Novidades da versão 0.9.0'), findsOneWidget);
    expect(find.text('Revisão sempre visível.'), findsOneWidget);

    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(find.text('Novidades da versão 0.9.0'), findsNothing);
    expect(downloads, 0);
    expect(find.text('Instalar 0.9.0'), findsOneWidget);
  });
}
