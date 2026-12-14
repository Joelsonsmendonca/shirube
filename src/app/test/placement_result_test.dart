import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';

import 'support/placement_harness.dart';

Border _cardBorder(WidgetTester tester, String title) {
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).borderRadius ==
              BorderRadius.circular(18),
    ),
  );
  return (tester.widget<Container>(card.first).decoration! as BoxDecoration)
      .border! as Border;
}

void main() {
  for (final entry in <String, String>{
    'hiragana': 'Hiragana',
    'katakana': 'Katakana',
  }.entries) {
    final script = entry.key;
    final name = entry.value;
    final other = script == 'hiragana' ? 'katakana' : 'hiragana';

    testWidgets('$script 10 of 10 passes and masters only that script',
        (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);
      expect(h.c.isScriptMastered(script), isFalse);

      await playQuiz(tester, h, script, rightCount: 10);

      expect(h.c.isScriptMastered(script), isTrue);
      expect(h.c.isScriptMastered(other), isFalse);
      expect(find.text('$name liberado!'), findsOneWidget);
      expect(
        find.text(
          'Você acertou 10 de 10. Você ainda pode praticar qualquer lote '
          'quando quiser.',
        ),
        findsOneWidget,
      );
      expect(
        _cardBorder(tester, '$name liberado!').top.color,
        h.palette(tester).strokeOverlayMatch,
      );
      expect(find.text('Marcar $name como já sei'), findsNothing);
      expect(find.text(h.t('placement.failed_body')), findsNothing);
      expect(find.textContaining('Questão'), findsNothing);
    });

    testWidgets('$script done pops the screen after a pass', (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);
      await playQuiz(tester, h, script, rightCount: 10);

      await tester.tap(find.text('Voltar para a trilha'));
      await tester.pumpAndSettle();

      expect(find.byType(PlacementQuizScreen), findsNothing);
      expect(h.c.isScriptMastered(script), isTrue);
    });

    testWidgets('$script 7 of 10 fails without mastering anything',
        (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);

      await playQuiz(tester, h, script, rightCount: 7);

      expect(h.c.isScriptMastered(script), isFalse);
      expect(h.c.isScriptMastered(other), isFalse);
      expect(find.text('7 de 10 acertos'), findsOneWidget);
      expect(find.text(h.t('placement.failed_body')), findsOneWidget);
      expect(find.text('$name liberado!'), findsNothing);
      expect(find.textContaining('Você acertou'), findsNothing);
      expect(
        _cardBorder(tester, '7 de 10 acertos').top.color,
        h.palette(tester).hairline,
      );
      expect(find.text('Marcar $name como já sei'), findsOneWidget);
      expect(find.text('Voltar para a trilha'), findsOneWidget);
    });

    testWidgets('$script failed then done leaves the script unmastered',
        (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);
      await playQuiz(tester, h, script, rightCount: 0);

      expect(find.text('0 de 10 acertos'), findsOneWidget);
      await tester.tap(find.text('Voltar para a trilha'));
      await tester.pumpAndSettle();

      expect(find.byType(PlacementQuizScreen), findsNothing);
      expect(h.c.isScriptMastered(script), isFalse);
    });

    testWidgets('$script failed then mark known masters it and pops',
        (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);
      await playQuiz(tester, h, script, rightCount: 3);

      await tester.tap(find.text('Marcar $name como já sei'));
      await tester.pumpAndSettle();

      expect(h.c.isScriptMastered(script), isTrue);
      expect(h.c.isScriptMastered(other), isFalse);
      expect(find.byType(PlacementQuizScreen), findsNothing);
    });
  }

  testWidgets('8 of 10 is exactly enough to pass', (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');

    await playQuiz(tester, h, 'hiragana', rightCount: 8);

    // The first eight are right, so the wrong ones are the last two.
    expect(h.c.isScriptMastered('hiragana'), isTrue);
    expect(find.text('Hiragana liberado!'), findsOneWidget);
    expect(find.textContaining('Você acertou 8 de 10.'), findsOneWidget);
  });

  testWidgets('a failed retake never unmasters a script that was already known',
      (tester) async {
    final h = await bootPlacement();
    await h.c.markScriptMastered('hiragana');
    await openPlacement(tester, h, 'hiragana');

    await playQuiz(tester, h, 'hiragana', rightCount: 0);

    expect(h.c.isScriptMastered('hiragana'), isTrue);
    expect(find.text('0 de 10 acertos'), findsOneWidget);
  });
}
