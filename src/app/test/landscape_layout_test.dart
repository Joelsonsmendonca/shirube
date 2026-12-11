import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/batch_fixation_screen.dart';
import 'package:shirube_app/src/screens/kana_sprint_screen.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/notebook_screen.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/screens/visual_cues_screen.dart';
import 'package:shirube_app/src/screens/word_write_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/calligraphy_canvas.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/real_fonts.dart';
import 'support/test_content.dart';

Future<AppController> _seededController({
  required String locale,
  required DateTime now,
}) async {
  var clock = DateTime(2026, 12, 1, 10);
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => clock,
  );
  await c.initialize();
  await c.setLocale(locale);
  final firstBatch = c.catalog.batches.first;
  for (final id in firstBatch.itemIds) {
    await c.recordReview(itemId: id, rating: FsrsRating.good);
  }
  await c.markBatchCompleted(firstBatch);
  clock = now;
  await c.setLocale(locale);
  return c;
}

Widget _host(Widget child) => MaterialApp(
      key: UniqueKey(),
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: child,
    );

void main() {
  setUpAll(loadAppFonts);

  const landscapeSizes = <Size>[
    Size(832, 384), // Galaxy S25 Ultra logical landscape
    Size(800, 360), // Compact Android phone landscape
  ];
  const locales = <String>['pt-BR', 'es'];

  for (final size in landscapeSizes) {
    for (final locale in locales) {
      testWidgets(
        'landscape phone writing & sheets render cleanly at ${size.width.toInt()}x${size.height.toInt()} ($locale)',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final c = await _seededController(
            locale: locale,
            now: DateTime(2026, 12, 5, 10),
          );
          addTearDown(c.dispose);

          Future<void> checkScreen(String name, Widget widget) async {
            await tester.pumpWidget(widget);
            await tester.pump(const Duration(milliseconds: 250));
            await tester.pump(const Duration(milliseconds: 250));
            final err = tester.takeException();
            expect(
              err,
              isNull,
              reason: '$name overflowed or threw at $size ($locale): $err',
            );
          }

          // Home + NavigationRail + Kanji batch bottom sheet in landscape.
          await c.markScriptMastered('hiragana');
          await c.markScriptMastered('katakana');
          await checkScreen('ShirubeApp(Landscape)', ShirubeApp(controller: c));
          await tester.tap(find.text(c.t('home.kanji')));
          await tester.pumpAndSettle();
          final kanjiBatch =
              c.catalog.batches.firstWhere((b) => b.script == 'kanji');
          final leadGlyph = c.itemsForBatch(kanjiBatch).first.symbol;
          final kanjiNodeFinder = find.text(leadGlyph).first;
          await tester.scrollUntilVisible(
            kanjiNodeFinder,
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.ensureVisible(kanjiNodeFinder);
          await tester.pumpAndSettle();
          await tester.tap(kanjiNodeFinder);
          await tester.pumpAndSettle();
          // Verify the batch bottom sheet opened and rendered with zero overflow.
          expect(find.text(c.t('home.node_practice')), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'Kanji batch bottom sheet overflowed at $size ($locale)',
          );

          await checkScreen(
            'VisualCuesScreen(Landscape)',
            _host(VisualCuesScreen(controller: c)),
          );
          await checkScreen(
            'KanaSprintScreen(Landscape)',
            _host(KanaSprintScreen(controller: c)),
          );
          // KanaStudio Phase 1 (Visual cue) and Phase 3 (Guided) in landscape.
          await checkScreen(
            'KanaStudio(Hiragana VisualCue)',
            _host(KanaStudioScreen(
              controller: c,
              batch: c.catalog.batches.first,
            )),
          );
          await checkScreen(
            'KanaStudio(Hiragana Guided)',
            _host(KanaStudioScreen(
              controller: c,
              batch: c.catalog.batches.first,
              initialPhase: KanaStudioPhase.guided,
            )),
          );
          final canvasRectRight =
              tester.getRect(find.byType(CalligraphyCanvas));
          expect(
            canvasRectRight.bottom,
            lessThanOrEqualTo(size.height),
            reason: 'KanaStudio canvas must fit vertically in landscape',
          );
          expect(
            canvasRectRight.height,
            greaterThanOrEqualTo(240),
            reason: 'KanaStudio canvas should remain generous in landscape',
          );
          // Right-handed puts canvas on right half of the screen.
          expect(canvasRectRight.center.dx, greaterThan(size.width * 0.5));

          // Left-handed flips canvas to left half of the screen.
          await c.setLeftHanded(true);
          await tester.pumpAndSettle();
          final canvasRectLeft = tester.getRect(find.byType(CalligraphyCanvas));
          expect(canvasRectLeft.center.dx, lessThan(size.width * 0.5));
          await c.setLeftHanded(false);

          // KanaStudio Kanji Group 1 in landscape.
          await checkScreen(
            'KanaStudio(Kanji Group 1)',
            _host(KanaStudioScreen(controller: c, batch: kanjiBatch)),
          );

          // ReviewSessionScreen writing task + comparison in landscape.
          await checkScreen(
            'ReviewSessionScreen(Landscape)',
            _host(ReviewSessionScreen(controller: c)),
          );
          final reviewCanvas = find.byType(CalligraphyCanvas);
          if (reviewCanvas.evaluate().isNotEmpty) {
            final rect = tester.getRect(reviewCanvas.first);
            expect(rect.bottom, lessThanOrEqualTo(size.height));
            await tester.drag(reviewCanvas.first, const Offset(50, 40));
            await tester.pumpAndSettle();
            await tester.tap(find.text(c.t('study.check_drawing')));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'ReviewSession rating row overflowed at $size ($locale)',
            );
          }

          // BatchFixationScreen in landscape.
          await checkScreen(
            'BatchFixationScreen(Landscape)',
            _host(BatchFixationScreen(
              controller: c,
              batch: c.catalog.batches.first,
            )),
          );

          // WordWriteScreen in landscape: canvas fits without scrolling.
          final firstWord = c.unlockedMiniWords.first;
          await checkScreen(
            'WordWriteScreen(Landscape)',
            _host(WordWriteScreen(controller: c, word: firstWord)),
          );
          final wordCanvasRect = tester.getRect(find.byType(CalligraphyCanvas));
          expect(wordCanvasRect.bottom, lessThanOrEqualTo(size.height));

          // PlacementQuizScreen in landscape.
          await checkScreen(
            'PlacementQuizScreen(Landscape)',
            _host(PlacementQuizScreen(controller: c, script: 'hiragana')),
          );

          // PracticeNotebookScreen + picker sheet in landscape.
          await checkScreen(
            'PracticeNotebookScreen(Landscape)',
            _host(PracticeNotebookScreen(controller: c)),
          );
          await tester.tap(find.byIcon(Icons.arrow_drop_down_rounded));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Notebook picker sheet overflowed at $size ($locale)',
          );
        },
      );
    }
  }
}
