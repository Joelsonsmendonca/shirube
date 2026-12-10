import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/settings_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

void main() {
  group('Play distribution self-update guard', () {
    test('skips launch update checks and blocks installs when disabled',
        () async {
      var requests = 0;
      final controller = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        selfUpdateEnabled: false,
        updater: ServerlessUpdateService(
          currentVersion: '0.1.0',
          httpClient: MockClient((_) async {
            requests++;
            return http.Response('{}', 200);
          }),
        ),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await controller.checkForUpdatesOnLaunch();

      expect(controller.selfUpdateEnabled, isFalse);
      expect(requests, 0);
      expect(controller.launchDetectedUpdate, isNull);

      final fakeAsset = ReleaseAsset(
        url: 'https://example.invalid/shirube.apk',
        sha256: Sha256.hexOfBytes(utf8.encode('apk')),
        sizeBytes: 3,
        minOsVersion: 23,
      );
      await expectLater(
        () => controller.downloadAndInstallUpdate(fakeAsset),
        throwsA(
          isA<DomainError>()
              .having((e) => e.code, 'code', 'SELF_UPDATE_DISABLED'),
        ),
      );
      expect(requests, 0);
    });

    testWidgets('hides update section in Settings when self-update is disabled',
        (tester) async {
      final controller = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        selfUpdateEnabled: false,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
          home: SettingsScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(controller.t('settings.update_section')),
        findsNothing,
      );
      expect(
        find.text(controller.t('settings.update_check')),
        findsNothing,
      );
    });
  });

  group('Android Play flavor packaging invariants', () {
    test('main manifest omits Play-restricted permissions', () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, isNot(contains('REQUEST_INSTALL_PACKAGES')));
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
    });

    test('direct flavor declares self-update and exact-alarm permissions', () {
      final directFile = File('android/app/src/direct/AndroidManifest.xml');
      expect(directFile.existsSync(), isTrue);
      final manifest = directFile.readAsStringSync();
      expect(manifest, contains('android.permission.REQUEST_INSTALL_PACKAGES'));
      expect(manifest, contains('android.permission.SCHEDULE_EXACT_ALARM'));
    });

    test('play flavor explicitly strips Play-restricted permissions', () {
      final playFile = File('android/app/src/play/AndroidManifest.xml');
      expect(playFile.existsSync(), isTrue);
      final manifest = playFile.readAsStringSync();
      expect(manifest, contains('xmlns:tools='));
      expect(
        RegExp(
          r'REQUEST_INSTALL_PACKAGES[^>]*tools:node="remove"',
          multiLine: true,
        ).hasMatch(manifest),
        isTrue,
      );
      expect(
        RegExp(
          r'SCHEDULE_EXACT_ALARM[^>]*tools:node="remove"',
          multiLine: true,
        ).hasMatch(manifest),
        isTrue,
      );
    });

    test('build.gradle.kts defines direct and play flavors with canonical ID',
        () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('applicationId = "org.shirube.shirube_app"'));
      expect(gradle, contains('create("direct")'));
      expect(gradle, contains('create("play")'));
    });

    test('release workflow builds direct APK and Play-compliant AAB', () {
      final workflow =
          File('../../.github/workflows/release.yml').readAsStringSync();
      expect(workflow, contains('--flavor direct'));
      expect(
        workflow,
        contains(
          'build/app/outputs/flutter-apk/app-arm64-v8a-direct-release.apk',
        ),
      );
      expect(
        workflow,
        contains(
          'flutter build appbundle --release --flavor play --dart-define=DISABLE_SELF_UPDATE=true',
        ),
      );
      expect(
        workflow,
        contains('build/app/outputs/bundle/playRelease/app-play-release.aab'),
      );
      expect(workflow, contains('publish-google-play:'));
      expect(workflow, contains('r0adkll/upload-google-play@v1'));
      expect(workflow, contains('packageName: org.shirube.shirube_app'));
      expect(workflow, contains('GOOGLE_PLAY_SERVICE_ACCOUNT_JSON'));
      expect(workflow, contains('build_play_whatsnew.py'));
    });

    test('Play whatsnew generator formats 3 locales within 500-char limit', () {
      final script = File('packaging/android/build_play_whatsnew.py');
      expect(script.existsSync(), isTrue);

      final outDir = Directory.systemTemp.createTempSync('shirube_whatsnew_');
      addTearDown(() => outDir.deleteSync(recursive: true));

      final result = Process.runSync('python3', <String>[
        script.path,
        '../../docs/release-notes/0.3.6.json',
        outDir.path,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');

      for (final fileName in <String>[
        'whatsnew-pt-BR',
        'whatsnew-en-US',
        'whatsnew-es-ES',
      ]) {
        final file = File('${outDir.path}/$fileName');
        expect(file.existsSync(), isTrue, reason: 'Missing $fileName');
        final content = file.readAsStringSync().trim();
        expect(content, isNotEmpty);
        expect(
          content.length,
          lessThanOrEqualTo(500),
          reason: '$fileName exceeded Play Store 500-char limit',
        );
      }
    });
  });
}
