import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'test_content.dart';

class PracticeAudio extends NoopAudioService {
  final List<String> words = <String>[];
  final List<String> sentences = <String>[];

  @override
  Future<bool> playWordId(String wordId) async {
    words.add(wordId);
    return true;
  }

  @override
  Future<bool> playSentence(String audioId) async {
    sentences.add(audioId);
    return true;
  }

  void clear() {
    words.clear();
    sentences.clear();
  }
}

class PracticeRig {
  PracticeRig(this.controller, this.audio, this.store);

  final AppController controller;
  final PracticeAudio audio;
  final MemoryLocalStore store;

  WordEntry word(String slug) =>
      controller.unlockedMiniWords.firstWhere((w) => w.id == 'ja:word:$slug');

  Future<List<ReviewEvent>> reviewsOf(String itemId) async =>
      (await store.loadState())
          .reviews
          .where((r) => r.itemId == itemId)
          .toList();
}

Future<PracticeRig> bootPracticeRig() async {
  final audio = PracticeAudio();
  final store = MemoryLocalStore();
  final c = AppController(
    content: testContent(),
    store: store,
    audio: audio,
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => DateTime(2026, 12, 11, 10),
  );
  await c.initialize();
  await c.markBatchCompleted(
    c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a'),
  );
  addTearDown(c.dispose);
  return PracticeRig(c, audio, store);
}

/// Opens the screen on top of a home route so leaving it is observable.
Future<void> openPractice(
  WidgetTester tester,
  PracticeRig rig,
  WordPracticeSession session, {
  String? title,
}) async {
  // Tall enough that the example card is on screen without scrolling.
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WordPracticeScreen(
                  controller: rig.controller,
                  session: session,
                  title: title,
                ),
              ),
            ),
            child: const Text('open-practice'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open-practice'));
  await tester.pumpAndSettle();
}

Future<void> answerCurrent(
  WidgetTester tester,
  AppController c,
  WordPracticeSession session, {
  required bool correct,
}) async {
  final exercise = (session.current as WordDrillStep).drill.exercise;
  switch (exercise) {
    case ChooseExercise(:final options, :final answer):
      final pick = correct ? answer : options.firstWhere((o) => o != answer);
      await tester.tap(find.text(pick));
    case final MeaningExercise e:
      final index = correct ? e.answer : (e.answer + 1) % e.options.length;
      await tester.tap(find.text(e.optionFor(index, c.uiLocale)));
    case BuildExercise(:final blocks):
      final order = correct ? blocks : blocks.reversed.toList();
      for (final tile in order) {
        await tester.tap(find.widgetWithText(ActionChip, tile).last);
        await tester.pump();
      }
  }
  await tester.pump();
  await tester.tap(find.text('Conferir'));
  await tester.pumpAndSettle();
}

Future<void> finishSession(
  WidgetTester tester,
  AppController c,
  WordPracticeSession session,
) async {
  while (!session.finished) {
    if (session.current is WordExploreStep) {
      await tester.tap(find.byType(FilledButton));
    } else {
      await answerCurrent(tester, c, session, correct: true);
      await tester.tap(find.text('Continuar'));
    }
    await tester.pumpAndSettle();
  }
}
