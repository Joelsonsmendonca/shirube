import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/lesson_player_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import '../test/support/test_content.dart';

Future<void> _loadRealFonts() async {
  for (final family in <String>['NotoSansJP', 'NotoSerifJP']) {
    final bytes = File('assets/fonts/$family.ttf').readAsBytesSync();
    await (FontLoader(family)
          ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes))))
        .load();
  }

  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      '${Platform.environment['HOME']}/.local/share/flutter';
  final fontDir = '$flutterRoot/bin/cache/artifacts/material_fonts';

  final iconFile = File('$fontDir/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = iconFile.readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes))))
        .load();
  }

  final robotoLoader = FontLoader('Roboto');
  for (final name in <String>[
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]) {
    final f = File('$fontDir/$name');
    if (f.existsSync()) {
      final bytes = f.readAsBytesSync();
      robotoLoader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    }
  }
  await robotoLoader.load();
}

Future<void> _savePng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String outPath,
) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final outFile = File(outPath);
    outFile.parent.createSync(recursive: true);
    outFile.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('capture localized site screenshots (en, pt-BR, es)',
      (tester) async {
    await tester.runAsync(_loadRealFonts);
    final content = testContent();

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final locales = <(String, String)>[
      ('en', 'en'),
      ('pt-BR', 'pt'),
      ('es', 'es'),
    ];

    for (final (appLocale, dirSlug) in locales) {
      final store = MemoryLocalStore();
      DateTime clock() => DateTime(2026, 12, 6, 15, 0);
      final c = AppController(
        content: content,
        store: store,
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: clock,
      );
      await c.initialize();
      await c.setLocale(appLocale);
      await c.setFollowSystemTheme(false);
      await c.setTheme(ShirubeThemeId.sumiOled);

      // Seed a realistic 3-day learner state so Home shows streak + due reviews.
      final firstBatch = c.catalog.batches.first;
      for (final dayOffset in <int>[3, 2, 1]) {
        final d = CivilDate(2026, 12, 6 - dayOffset);
        await store.appendReview(
          ReviewEvent.create(
            itemId: firstBatch.itemIds[dayOffset - 1],
            rating: FsrsRating.good,
            localDate: d,
            recordedAtUtc: DateTime.utc(2026, 12, 6 - dayOffset, 18),
            deviceId: 'android',
          ),
        );
      }
      await c.markBatchCompleted(firstBatch);
      await c.initialize();
      await c.setLocale(appLocale);
      await c.setFollowSystemTheme(false);
      await c.setTheme(ShirubeThemeId.sumiOled);

      final outDir = '../../docs/site/assets/$dirSlug';

      // 1. Home screen
      final homeKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: homeKey,
          child: ShirubeApp(controller: c),
        ),
      );
      await _savePng(tester, homeKey, '$outDir/screen_home.png');

      // 2. Interactive grammar lesson (Example screen with a word tapped!)
      final grammarLesson = c.grammarStatuses
          .map((s) => s.lesson)
          .firstWhere((l) => l.examples.isNotEmpty);
      final lessonKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: lessonKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
            home: LessonPlayerScreen(controller: c, lesson: grammarLesson),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < grammarLesson.steps.length; i++) {
        await tester.tap(find.text(c.t('lesson.next')));
        await tester.pumpAndSettle();
      }
      final firstTokenSurface =
          grammarLesson.examples.first.tokens.first.surface;
      await tester.tap(find.text(firstTokenSurface).first);
      await _savePng(tester, lessonKey, '$outDir/screen_lesson.png');

      // 3. Visual mnemonic screen (Step 1 on Hiragana a)
      final studioKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: studioKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
            home: KanaStudioScreen(controller: c, batch: firstBatch),
          ),
        ),
      );
      await _savePng(tester, studioKey, '$outDir/screen_mnemonic.png');

      // 4. Guided tracing screen (Step 2 on Hiragana a, with start seal + direction arrow!)
      await tester.tap(find.text(c.t('study.next_step')));
      await _savePng(tester, studioKey, '$outDir/screen_tracing.png');

      c.dispose();
    }
  });
}
