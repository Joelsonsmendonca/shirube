import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/widgets/kana_mora_bar.dart';
import 'package:shirube_app/src/widgets/word_visual_badge.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/word_practice_harness.dart';

double _progress(WidgetTester tester) => tester
    .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
    .value!;

void main() {
  testWidgets('the explore step shows the word, its meaning and its example',
      (tester) async {
    final rig = await bootPracticeRig();
    final word = rig.word('ai');
    final example = word.example!;
    await openPractice(
      tester,
      rig,
      rig.controller.createSingleWordSession(word),
    );

    expect(find.text('Ouça e explore cada kana'), findsOneWidget);
    expect(find.byType(WordVisualBadge), findsOneWidget);
    expect(find.byType(KanaMoraBar), findsOneWidget);
    expect(find.text('Toque em cada kana para ouvir o som.'), findsOneWidget);
    expect(find.text('amor'), findsOneWidget);
    expect(find.text(word.reading), findsWidgets);
    expect(find.text('Ouvir de novo'), findsOneWidget);
    expect(find.text(example.sentence), findsOneWidget);
    expect(find.text(example.reading), findsOneWidget);
    expect(find.text(example.translationFor('pt-BR')), findsOneWidget);
    expect(find.byTooltip('Ouvir'), findsOneWidget);
    expect(find.text('Começar exercícios'), findsOneWidget);
  });

  testWidgets('a word without an example shows no example card',
      (tester) async {
    final rig = await bootPracticeRig();
    final ai = rig.word('ai');
    final bare = WordEntry(
      id: ai.id,
      language: ai.language,
      script: ai.script,
      text: ai.text,
      reading: ai.reading,
      translations: ai.translations,
    );
    await openPractice(
      tester,
      rig,
      rig.controller.createSingleWordSession(bare),
    );

    expect(find.text('amor'), findsOneWidget);
    expect(find.byTooltip('Ouvir'), findsNothing);
    expect(find.text(ai.example!.sentence), findsNothing);
  });

  testWidgets('the explore step plays the word on arrival and on both buttons',
      (tester) async {
    final rig = await bootPracticeRig();
    final word = rig.word('ai');
    await openPractice(
      tester,
      rig,
      rig.controller.createSingleWordSession(word),
    );

    expect(rig.audio.words, <String>[word.id]);
    expect(rig.audio.sentences, isEmpty);

    await tester.tap(find.text('Ouvir de novo'));
    await tester.pump();
    expect(rig.audio.words, <String>[word.id, word.id]);

    await tester.tap(find.byTooltip('Ouvir'));
    await tester.pump();
    expect(rig.audio.sentences, <String>[word.example!.audio]);
  });

  testWidgets('the title counts steps and fills the progress bar',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);

    expect(find.text('Tela 1 de 4'), findsOneWidget);
    expect(_progress(tester), closeTo(0.25, 1e-9));

    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();
    expect(find.text('Tela 2 de 4'), findsOneWidget);
    expect(_progress(tester), closeTo(0.5, 1e-9));
  });

  testWidgets('a custom title prefixes the step counter', (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session, title: 'Minha prática');

    expect(find.text('Minha prática · 1/4'), findsOneWidget);
    expect(find.text('Tela 1 de 4'), findsNothing);
  });

  testWidgets('the speed button toggles slow audio', (tester) async {
    final rig = await bootPracticeRig();
    await openPractice(
      tester,
      rig,
      rig.controller.createSingleWordSession(rig.word('ai')),
    );

    expect(find.text('1.0x'), findsOneWidget);
    await tester.tap(find.text('1.0x'));
    await tester.pumpAndSettle();

    expect(rig.controller.audioSlow, isTrue);
    expect(find.text('0.75x'), findsOneWidget);
  });

  testWidgets('the Next word button shows only before another explore',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createQuickWordSession(
      <WordEntry>[rig.word('ai'), rig.word('ie')],
    );
    await openPractice(tester, rig, session);

    expect(find.text('amor'), findsOneWidget);
    expect(find.text('Próxima palavra'), findsOneWidget);
    await tester.tap(find.text('Próxima palavra'));
    await tester.pumpAndSettle();

    expect(find.text('Começar exercícios'), findsOneWidget);
    expect(find.text('amor'), findsNothing);
    expect(find.text('casa'), findsOneWidget);
  });

  testWidgets('Enter advances from explore, and R replays the word',
      (tester) async {
    final rig = await bootPracticeRig();
    final word = rig.word('ai');
    final session = rig.controller.createSingleWordSession(word);
    await openPractice(tester, rig, session);
    rig.audio.clear();

    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(rig.audio.words, <String>[word.id]);
    expect(session.position, 0);

    rig.audio.clear();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(session.position, 1);
    expect(find.text('Tela 2 de 4'), findsOneWidget);
    expect(rig.audio.words, <String>[word.id]);
  });

  testWidgets('Enter does nothing on an unanswered drill', (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(session.position, 1);
    expect(find.text('Tela 2 de 4'), findsOneWidget);
  });

  testWidgets('Enter advances from an answered drill', (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();
    await answerCurrent(tester, rig.controller, session, correct: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(session.position, 2);
    expect(find.text('Tela 3 de 4'), findsOneWidget);
  });

  testWidgets('the first drill goes back to explore without replaying audio',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();
    rig.audio.clear();

    expect(find.text('Voltar'), findsOneWidget);
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(session.position, 0);
    expect(find.text('Ouça e explore cada kana'), findsOneWidget);
    expect(rig.audio.words, isEmpty);
  });

  testWidgets('the left arrow goes back only where the button is shown',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(session.position, 0);

    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();
    await answerCurrent(tester, rig.controller, session, correct: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(session.position, 1);
    expect(find.text('Voltar'), findsNothing);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Voltar'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(session.position, 2);
  });

  testWidgets('the left arrow returns from the first drill to explore',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();

    expect(session.position, 0);
  });
}
