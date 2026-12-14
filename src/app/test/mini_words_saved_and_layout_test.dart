import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/widgets/word_visual_badge.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/mini_words_harness.dart';

void main() {
  final filterBar = find.byWidgetPredicate((o) => o is SegmentedButton);

  testWidgets('before the first batch only the empty state shows',
      (tester) async {
    final (c, _) = await bootMiniWords(vowelsDone: false);
    expect(c.unlockedMiniWords, isEmpty);
    await pumpMiniWords(tester, c);

    expect(find.text('Palavras reais desbloqueadas'), findsOneWidget);
    expect(
        find.text(
            'Conclua o primeiro lote de vogais para desbloquear palavras reais.'),
        findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(filterBar, findsNothing);
    expect(find.textContaining('Sessão rápida'), findsNothing);
    expect(find.text('Toque em cada kana para ouvir o som.'), findsNothing);
    expect(find.text('Ocultar tradução'), findsNothing);
    expect(find.text('Nenhuma palavra encontrada para esse filtro.'),
        findsNothing);
    expect(find.byType(ExpansionTile), findsNothing);
  });

  Future<WordEntry> saveDog(WidgetTester tester, AppController c) async {
    final dog = c.content.readingVocab.values
        .singleWhere((v) => v.surface == '犬')
        .toWordEntry();
    await c.saveWord(dog, sourceReadingId: 'ja:reading:momotaro');
    return dog;
  }

  testWidgets('without saved words there is no saved-words section',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    expect(find.text('Minhas palavras'), findsNothing);
    expect(find.byType(ExpansionTile), findsNothing);
  });

  testWidgets('saved reading words get their own collapsible section',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final dog = await saveDog(tester, c);
    await tester.pumpAndSettle();

    expect(find.text('Minhas palavras'), findsOneWidget);
    expect(find.text(dog.text), findsNothing);

    await tester.tap(find.text('Minhas palavras'));
    await tester.pumpAndSettle();

    final tile = find.byKey(ValueKey(dog.id));
    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text(dog.text)),
        findsOneWidget);
    expect(
        find.descendant(
            of: tile, matching: find.text(dog.translationFor('pt-BR'))),
        findsOneWidget);
    expect(
        find.descendant(of: tile, matching: find.text(dog.kana ?? dog.reading)),
        findsOneWidget);
    expect(
        find.descendant(of: tile, matching: find.byTooltip('Remover palavra')),
        findsOneWidget);
    expect(find.descendant(of: tile, matching: find.byType(WordVisualBadge)),
        findsNothing);
  });

  testWidgets('a saved word within the daily allowance is not marked queued',
      (tester) async {
    final (c, _) = await bootMiniWords();
    final dog = await saveDog(tester, c);
    await pumpMiniWords(tester, c);
    await tester.tap(find.text('Minhas palavras'));
    await tester.pumpAndSettle();

    expect(
        find.descendant(
            of: find.byKey(ValueKey(dog.id)), matching: find.text('Na fila')),
        findsNothing);
  });

  testWidgets('a saved word past the daily allowance is marked as queued',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await c.markBatchCompleted(c.activeBatch);
    // Ten words already took today's new-word allowance.
    for (final w in c.unlockedMiniWords.take(ReviewPlan.newPerDay)) {
      await c.recordWordAnswer(w, correct: true);
    }
    final dog = await saveDog(tester, c);
    await pumpMiniWords(tester, c);
    await tester.tap(find.text('Minhas palavras'));
    await tester.pumpAndSettle();

    expect(
        find.descendant(
            of: find.byKey(ValueKey(dog.id)), matching: find.text('Na fila')),
        findsOneWidget);
  });

  testWidgets('tapping a saved word practises it', (tester) async {
    final (c, _) = await bootMiniWords();
    final dog = await saveDog(tester, c);
    await pumpMiniWords(tester, c);
    await tester.tap(find.text('Minhas palavras'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey(dog.id)));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.title, 'Prática de palavras');
    expect(screen.session.targetWords.map((w) => w.id), <String>[dog.id]);
  });

  testWidgets('removing a saved word makes the section disappear',
      (tester) async {
    final (c, _) = await bootMiniWords();
    final dog = await saveDog(tester, c);
    await pumpMiniWords(tester, c);
    await tester.tap(find.text('Minhas palavras'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remover palavra'));
    await tester.pumpAndSettle();

    expect(find.text('Minhas palavras'), findsNothing);
    expect(find.byKey(ValueKey(dog.id)), findsNothing);
  });

  testWidgets('a wide screen puts the search and the filters side by side',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c, width: 900);

    final field = tester.getRect(find.byType(TextField));
    final filters = tester.getRect(filterBar);
    expect(filters.left, greaterThan(field.right));
    expect((filters.center.dy - field.center.dy).abs(), lessThan(8));
  });

  testWidgets('a narrow screen stacks the filters under the search',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c, width: 400);

    final field = tester.getRect(find.byType(TextField));
    final filters = tester.getRect(filterBar);
    expect(filters.top, greaterThanOrEqualTo(field.bottom));
    expect(filters.left, field.left);
    expect(filters.right, field.right);
  });

  testWidgets('the layout switches when the content is 620 px wide',
      (tester) async {
    final (c, _) = await bootMiniWords();

    // The list pads 20 px on each side, so 660 leaves exactly 620.
    await pumpMiniWords(tester, c, width: 660);
    expect(tester.getRect(filterBar).top,
        lessThan(tester.getRect(find.byType(TextField)).bottom));

    await pumpMiniWords(tester, c, width: 659);
    expect(tester.getRect(filterBar).top,
        greaterThanOrEqualTo(tester.getRect(find.byType(TextField)).bottom));
  });

  testWidgets('on a very wide screen the list stays 880 px wide and centred',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c, width: 1600);

    final field = tester.getRect(find.byType(TextField));
    expect(field.left, (1600 - 880) / 2 + 20);
    expect(tester.getRect(tileOf(wordBySlug(c, 'ai'))).width, 840);
  });

  testWidgets('narrow tiles still show every action', (tester) async {
    final (c, _) = await bootMiniWords();
    await c.recordWordAnswer(wordBySlug(c, 'ai'), correct: true);
    await pumpMiniWords(tester, c, width: 400);

    final tile = tileOf(wordBySlug(c, 'ai'));
    expect(find.descendant(of: tile, matching: find.byType(IconButton)),
        findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
