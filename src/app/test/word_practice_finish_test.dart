import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/word_practice_harness.dart';

void main() {
  testWidgets('leaving at the first step needs no confirmation',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Sair da prática?'), findsNothing);
    expect(find.byType(WordPracticeScreen), findsNothing);
  });

  testWidgets('leaving mid-session asks first, and staying keeps the session',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Sair da prática?'), findsOneWidget);
    expect(
      find.text(
        'As palavras que você ainda não terminou continuam em A praticar.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Continuar estudando'));
    await tester.pumpAndSettle();

    expect(find.text('Sair da prática?'), findsNothing);
    expect(find.byType(WordPracticeScreen), findsOneWidget);
    expect(session.position, 1);
    expect(find.text('Tela 2 de 4'), findsOneWidget);
  });

  testWidgets('confirming the exit leaves the screen', (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar para Palavras'));
    await tester.pumpAndSettle();

    expect(find.byType(WordPracticeScreen), findsNothing);
    expect(find.text('open-practice'), findsOneWidget);
  });

  testWidgets('the system back gesture asks for the same confirmation',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Sair da prática?'), findsOneWidget);
    expect(find.byType(WordPracticeScreen), findsOneWidget);
  });

  testWidgets('the system back at the first step leaves straight away',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Sair da prática?'), findsNothing);
    expect(find.byType(WordPracticeScreen), findsNothing);
  });

  testWidgets('a clean single word ends on the finished screen',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);

    await finishSession(tester, rig.controller, session);

    expect(session.finished, isTrue);
    expect(find.text('Prática de palavras'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    expect(find.text('Prática concluída!'), findsOneWidget);
    expect(find.text('3 de 3 certas de primeira.'), findsOneWidget);
    expect(
      find.text(
        '1 palavra(s) marcada(s) como feita(s) e agendada(s) na revisão '
        'inteligente.',
      ),
      findsOneWidget,
    );
    expect(find.text('Voltar para Palavras'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('Tela'), findsNothing);
  });

  testWidgets('first-try score leaves out the retry that fixed a miss',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    await answerCurrent(tester, rig.controller, session, correct: false);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await finishSession(tester, rig.controller, session);

    expect(find.text('Prática concluída!'), findsOneWidget);
    expect(find.text('2 de 3 certas de primeira.'), findsOneWidget);
    expect(find.textContaining('1 palavra(s) marcada(s)'), findsOneWidget);
  });

  testWidgets('a quick session counts every word and drill', (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createQuickWordSession(
      <WordEntry>[rig.word('ai'), rig.word('ie')],
    );
    await openPractice(tester, rig, session);

    await finishSession(tester, rig.controller, session);

    expect(find.text('6 de 6 certas de primeira.'), findsOneWidget);
    expect(find.textContaining('2 palavra(s) marcada(s)'), findsOneWidget);
  });

  testWidgets('the finished button returns to the previous screen',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await finishSession(tester, rig.controller, session);

    await tester.tap(find.text('Voltar para Palavras'));
    await tester.pumpAndSettle();

    expect(find.byType(WordPracticeScreen), findsNothing);
    expect(find.text('open-practice'), findsOneWidget);
  });

  testWidgets('the system back on the finished screen needs no confirmation',
      (tester) async {
    final rig = await bootPracticeRig();
    final session = rig.controller.createSingleWordSession(rig.word('ai'));
    await openPractice(tester, rig, session);
    await finishSession(tester, rig.controller, session);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Sair da prática?'), findsNothing);
    expect(find.byType(WordPracticeScreen), findsNothing);
  });
}
