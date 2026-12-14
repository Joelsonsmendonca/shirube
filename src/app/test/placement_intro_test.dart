import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';

import 'support/placement_harness.dart';

void main() {
  for (final entry in <String, String>{
    'hiragana': 'Hiragana',
    'katakana': 'Katakana',
  }.entries) {
    final script = entry.key;
    final name = entry.value;

    testWidgets('$script intro shows title, subtitle and both actions',
        (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);

      // The title is in the app bar and again in the card.
      expect(find.text('Já sabe $name?'), findsNWidgets(2));
      expect(find.text(h.t('placement.subtitle')), findsOneWidget);
      expect(find.text('Fazer teste de 10 questões'), findsOneWidget);
      expect(find.text('Marcar $name como já sei'), findsOneWidget);
      expect(find.text(h.t('placement.known_badge')), findsNothing);
      expect(find.text('Desfazer pulo de $name'), findsNothing);
    });

    testWidgets('$script mark directly masters it, pops, leaves the other',
        (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);

      await tester.tap(find.text('Marcar $name como já sei'));
      await tester.pumpAndSettle();

      expect(h.c.isScriptMastered(script), isTrue);
      expect(
        h.c.isScriptMastered(script == 'hiragana' ? 'katakana' : 'hiragana'),
        isFalse,
      );
      expect(find.byType(PlacementQuizScreen), findsNothing);
    });

    testWidgets('$script already mastered shows badge and undo instead',
        (tester) async {
      final h = await bootPlacement();
      await h.c.markScriptMastered(script);
      await openPlacement(tester, h, script);

      expect(find.text(h.t('placement.known_badge')), findsOneWidget);
      expect(find.text('Desfazer pulo de $name'), findsOneWidget);
      expect(find.text('Marcar $name como já sei'), findsNothing);
      expect(find.text('Fazer teste de 10 questões'), findsOneWidget);
    });

    testWidgets('$script undo unmasters it and stays on the intro',
        (tester) async {
      final h = await bootPlacement();
      await h.c.markScriptMastered('hiragana');
      await h.c.markScriptMastered('katakana');
      await openPlacement(tester, h, script);

      await tester.tap(find.text('Desfazer pulo de $name'));
      await tester.pumpAndSettle();

      expect(h.c.isScriptMastered(script), isFalse);
      expect(
        h.c.isScriptMastered(script == 'hiragana' ? 'katakana' : 'hiragana'),
        isTrue,
      );
      expect(find.byType(PlacementQuizScreen), findsOneWidget);
      expect(find.text(h.t('placement.known_badge')), findsNothing);
      expect(find.text('Marcar $name como já sei'), findsOneWidget);
      expect(find.text('Desfazer pulo de $name'), findsNothing);
    });

    testWidgets('$script start button opens question 1 of 10', (tester) async {
      final h = await bootPlacement();
      await openPlacement(tester, h, script);

      await tester.tap(find.text('Fazer teste de 10 questões'));
      await tester.pumpAndSettle();

      expect(find.text('Questão 1 de 10'), findsOneWidget);
      expect(find.text('Fazer teste de 10 questões'), findsNothing);
      expect(h.c.isScriptMastered(script), isFalse);
    });
  }

  testWidgets('quiz can start even when the script is already mastered',
      (tester) async {
    final h = await bootPlacement();
    await h.c.markScriptMastered('hiragana');
    await openPlacement(tester, h, 'hiragana');

    await tester.tap(find.text('Fazer teste de 10 questões'));
    await tester.pumpAndSettle();

    expect(find.text('Questão 1 de 10'), findsOneWidget);
  });
}
