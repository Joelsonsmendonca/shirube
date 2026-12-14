import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/word_practice_harness.dart';

void main() {
  testWidgets('each drill kind plays the right audio on arrival and on R',
      (tester) async {
    final rig = await bootPracticeRig();
    final ai = rig.word('ai');
    final ie = rig.word('ie');
    final session = rig.controller.createQuickWordSession(<WordEntry>[ai, ie]);
    await openPractice(tester, rig, session);

    // Per step: kind, words on arrival, sentences on arrival, then what R
    // plays as (words, sentences).
    final script = <(String, WordEntry, List<String>, List<String>, bool)>[
      ('explore', ai, <String>[ai.id], <String>[], true),
      ('explore', ie, <String>[ie.id], <String>[], true),
      ('listen', ai, <String>[ai.id], <String>[], true),
      ('read', ie, <String>[], <String>[], false),
      ('build', ai, <String>[], <String>[], true),
      ('build', ie, <String>[], <String>[], true),
      ('context', ai, <String>[], <String>[ai.example!.audio], false),
      ('context', ie, <String>[], <String>[ie.example!.audio], false),
    ];
    expect(session.total, script.length);

    for (final (kind, word, arrivalWords, arrivalSentences, replaysWord)
        in script) {
      final step = session.current;
      expect(step.word.id, word.id);
      expect(
        step is WordDrillStep ? step.drill.kind.name : 'explore',
        kind,
      );
      expect(rig.audio.words, arrivalWords, reason: 'arrival of $kind');
      expect(rig.audio.sentences, arrivalSentences, reason: 'arrival of $kind');

      rig.audio.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pump();
      final replayedWords = <String>[if (replaysWord) word.id];
      final replayedSentences = <String>[
        if (kind == 'context') word.example!.audio,
      ];
      expect(rig.audio.words, replayedWords, reason: 'replay of $kind');
      expect(rig.audio.sentences, replayedSentences, reason: 'replay of $kind');

      rig.audio.clear();
      if (step is WordExploreStep) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      } else {
        await answerCurrent(tester, rig.controller, session, correct: true);
        rig.audio.clear();
        await tester.tap(find.text('Continuar'));
      }
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a right answer shows Certo! and the way on', (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    expect(find.text('Conferir'), findsOneWidget);
    expect(find.text('Continuar'), findsNothing);

    await answerCurrent(tester, rig.controller, session, correct: true);

    expect(session.answered, isTrue);
    expect(find.text('Certo!'), findsOneWidget);
    expect(find.textContaining('Resposta certa'), findsNothing);
    expect(find.text('あい (ai): amor'), findsNothing);
    expect(find.text('Conferir'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.text('Voltar'), findsNothing);
  });

  testWidgets('a wrong answer shows the right one and the word reading',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await answerCurrent(tester, rig.controller, session, correct: false);

    expect(session.answered, isFalse);
    expect(find.text('Resposta certa: amor'), findsOneWidget);
    expect(find.text('あい (ai): amor'), findsOneWidget);
    expect(find.text('Certo!'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('a wrong build shows the word text as the right answer',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();
    await answerCurrent(tester, rig.controller, session, correct: true);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await answerCurrent(tester, rig.controller, session, correct: false);

    expect(find.text('Resposta certa: あい'), findsOneWidget);
  });

  testWidgets('a miss comes back as a retry and the word completes after it',
      (tester) async {
    final rig = await bootPracticeRig();
    final word = rig.word('ai');
    final session = rig.controller.createSingleWordSession(word);
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await answerCurrent(tester, rig.controller, session, correct: false);
    expect(session.total, 5);
    expect(find.text('Tela 2 de 5'), findsOneWidget);
    expect(await rig.reviewsOf(word.id), isEmpty);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('De novo, com calma'), findsNothing);
      await answerCurrent(tester, rig.controller, session, correct: true);
      expect(await rig.reviewsOf(word.id), isEmpty);
    }

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Tela 5 de 5'), findsOneWidget);
    expect(find.text('De novo, com calma'), findsOneWidget);
    expect(find.text('Voltar'), findsNothing);
    expect(rig.controller.readWordIds, isNot(contains(word.id)));

    await answerCurrent(tester, rig.controller, session, correct: true);

    final reviews = await rig.reviewsOf(word.id);
    expect(reviews, hasLength(1));
    expect(reviews.single.rating, FsrsRating.hard);
    expect(rig.controller.readWordIds, contains(word.id));
  });

  testWidgets('a clean run records the word as Good once, on its last answer',
      (tester) async {
    final rig = await bootPracticeRig();
    final word = rig.word('ai');
    final session = rig.controller.createSingleWordSession(word);
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 2; i++) {
      await answerCurrent(tester, rig.controller, session, correct: true);
      expect(await rig.reviewsOf(word.id), isEmpty);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
    await answerCurrent(tester, rig.controller, session, correct: true);

    final reviews = await rig.reviewsOf(word.id);
    expect(reviews, hasLength(1));
    expect(reviews.single.rating, FsrsRating.good);
    expect(rig.controller.readWordIds, contains(word.id));
  });

  testWidgets('a quick session records each word when its own last drill ends',
      (tester) async {
    final rig = await bootPracticeRig();
    final ai = rig.word('ai');
    final ie = rig.word('ie');
    final session = rig.controller.createQuickWordSession(<WordEntry>[ai, ie]);
    await openPractice(tester, rig, session);

    while (session.position < 6) {
      if (session.current is WordExploreStep) {
        await tester.tap(find.byType(FilledButton));
      } else {
        await answerCurrent(tester, rig.controller, session, correct: true);
        await tester.tap(find.text('Continuar'));
      }
      await tester.pumpAndSettle();
    }
    expect(await rig.reviewsOf(ai.id), isEmpty);

    await answerCurrent(tester, rig.controller, session, correct: true);
    expect(await rig.reviewsOf(ai.id), hasLength(1));
    expect(await rig.reviewsOf(ie.id), isEmpty);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await answerCurrent(tester, rig.controller, session, correct: true);
    expect(await rig.reviewsOf(ie.id), hasLength(1));
  });
}
