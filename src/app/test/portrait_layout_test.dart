import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/batch_fixation_screen.dart';
import 'package:shirube_app/src/screens/confusable_pairs_screen.dart';
import 'package:shirube_app/src/screens/grammar_screen.dart';
import 'package:shirube_app/src/screens/kana_sprint_screen.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/lesson_player_screen.dart';
import 'package:shirube_app/src/screens/mini_words_screen.dart';
import 'package:shirube_app/src/screens/notebook_screen.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/screens/settings_screen.dart';
import 'package:shirube_app/src/screens/study_path_screen.dart';
import 'package:shirube_app/src/screens/visual_cues_screen.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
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
  // Trigger recompute for the new date.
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

  const portraitSizes = <Size>[
    Size(360, 800), // Compact Android portrait
    Size(412, 915), // Galaxy S25 Ultra logical portrait
  ];
  const locales = <String>['pt-BR', 'es'];

  for (final size in portraitSizes) {
    for (final locale in locales) {
      testWidgets(
        'all screens render with zero overflow at ${size.width.toInt()}x${size.height.toInt()} ($locale)',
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

          await checkScreen('ShirubeApp(Home)', ShirubeApp(controller: c));
          await checkScreen(
            'KanaStudioScreen',
            _host(KanaStudioScreen(
              controller: c,
              batch: c.catalog.batches.first,
            )),
          );
          await checkScreen(
            'BatchFixationScreen',
            _host(BatchFixationScreen(
              controller: c,
              batch: c.catalog.batches.first,
            )),
          );
          await checkScreen(
            'ReviewSessionScreen',
            _host(ReviewSessionScreen(controller: c)),
          );
          await checkScreen(
            'PracticeNotebookScreen',
            _host(PracticeNotebookScreen(controller: c)),
          );
          // Also verify notebook search/character picker sheet in portrait.
          await tester.tap(find.byIcon(Icons.arrow_drop_down_rounded));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: 'Notebook picker sheet overflowed at $size ($locale)');
          Navigator.of(tester.element(find.byType(PracticeNotebookScreen)))
              .pop();
          await tester.pumpAndSettle();

          await checkScreen(
            'VisualCuesScreen',
            _host(VisualCuesScreen(controller: c)),
          );
          await checkScreen(
            'KanaSprintScreen',
            _host(KanaSprintScreen(controller: c)),
          );
          // Verify KanaStudio Guided phase as well as Visual Cue & Cue Check.
          await checkScreen(
            'KanaStudioScreen CueCheck',
            _host(KanaStudioScreen(
              controller: c,
              batch: c.catalog.batches.first,
              initialPhase: KanaStudioPhase.cueCheck,
            )),
          );
          await checkScreen(
            'KanaStudioScreen Guided',
            _host(KanaStudioScreen(
              controller: c,
              batch: c.catalog.batches.first,
              initialPhase: KanaStudioPhase.guided,
            )),
          );

          // Verify ReviewSessionScreen post-comparison rating row (4 buttons).
          await checkScreen(
            'ReviewSessionScreen compare',
            _host(ReviewSessionScreen(controller: c)),
          );
          final reviewCanvas = find.byType(CalligraphyCanvas);
          if (reviewCanvas.evaluate().isNotEmpty) {
            await tester.drag(reviewCanvas.first, const Offset(50, 40));
            await tester.pumpAndSettle();
            final cmpLabel = c.t('study.check_drawing');
            await tester.ensureVisible(find.text(cmpLabel));
            await tester.pumpAndSettle();
            await tester.tap(find.text(cmpLabel));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull,
                reason:
                    'ReviewSession rating row overflowed at $size ($locale)');
          }
          await checkScreen(
            'PlacementQuizScreen',
            _host(MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: PlacementQuizScreen(controller: c, script: 'hiragana'),
            )),
          );
          // Also check Kanji group 1 in Home (after unlocking Kanji) and KanaStudio.
          await c.markScriptMastered('hiragana');
          await c.markScriptMastered('katakana');
          await checkScreen(
              'ShirubeApp(Home Kanji)', ShirubeApp(controller: c));
          final kanjiBtn = find.text(c.t('home.kanji'));
          await tester.tap(kanjiBtn);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: 'Home Kanji tab overflowed at $size ($locale)');
          final kanjiBatch =
              c.catalog.batches.firstWhere((b) => b.script == 'kanji');
          await checkScreen(
            'KanaStudioScreen(Kanji group 1)',
            _host(KanaStudioScreen(controller: c, batch: kanjiBatch)),
          );
          await c.unmarkScriptMastered('hiragana');
          await c.unmarkScriptMastered('katakana');
          await checkScreen(
            'MiniWordsScreen',
            _host(Scaffold(body: MiniWordsScreen(controller: c))),
          );
          final firstWord = c.unlockedMiniWords.first;
          await checkScreen(
            'WordPracticeScreen',
            _host(WordPracticeScreen(
              controller: c,
              session: c.createSingleWordSession(firstWord),
            )),
          );
          await checkScreen(
            'WordWriteScreen',
            _host(WordWriteScreen(controller: c, word: firstWord)),
          );
          await checkScreen(
            'GrammarScreen',
            _host(Scaffold(body: GrammarScreen(controller: c))),
          );
          await checkScreen(
            'LessonPlayerScreen',
            _host(LessonPlayerScreen(
              controller: c,
              lesson: c.content.writingLessons.first,
            )),
          );
          await checkScreen(
            'ConfusablePairsScreen',
            _host(ConfusablePairsScreen(controller: c)),
          );
          await checkScreen(
            'StudyPathScreen',
            _host(StudyPathScreen(controller: c)),
          );
          await checkScreen(
            'SettingsScreen',
            _host(Scaffold(body: SettingsScreen(controller: c))),
          );
        },
      );
    }
  }
}
