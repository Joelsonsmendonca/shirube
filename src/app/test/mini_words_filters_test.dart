import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/mini_words_harness.dart';

void main() {
  testWidgets('the header shows the title, the kana hint and the counts',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await c.recordWordAnswer(wordBySlug(c, 'ai'), correct: true);
    await c.recordWordAnswer(wordBySlug(c, 'ie'), correct: true);
    await pumpMiniWords(tester, c);

    expect(find.text('Palavras reais desbloqueadas'), findsOneWidget);
    expect(find.text('Toque em cada kana para ouvir o som.'), findsOneWidget);
    expect(c.unlockedMiniWords, hasLength(14));
    expect(find.text('Todas (14)'), findsOneWidget);
    expect(find.text('A praticar (12)'), findsOneWidget);
    expect(find.text('Feitas (2)'), findsOneWidget);
    expect(find.byTooltip('Você já lê esta palavra'), findsNWidgets(2));
  });

  testWidgets('a wrong answer does not make a word done', (tester) async {
    final (c, _) = await bootMiniWords();
    await c.recordWordAnswer(wordBySlug(c, 'ai'), correct: false);
    await pumpMiniWords(tester, c);

    expect(find.text('Feitas (0)'), findsOneWidget);
    expect(find.text('A praticar (14)'), findsOneWidget);
  });

  testWidgets('All lists every word and is the initial filter', (tester) async {
    final (c, _) = await bootMiniWords();
    await c.recordWordAnswer(wordBySlug(c, 'ai'), correct: true);
    await pumpMiniWords(tester, c);

    for (final w in c.unlockedMiniWords) {
      expect(translation(w), findsOneWidget);
    }
  });

  testWidgets('To practice hides the done words and Done shows only them',
      (tester) async {
    final (c, _) = await bootMiniWords();
    final ai = wordBySlug(c, 'ai');
    final ie = wordBySlug(c, 'ie');
    await c.recordWordAnswer(ai, correct: true);
    await c.recordWordAnswer(ie, correct: true);
    await pumpMiniWords(tester, c);

    await selectFilter(tester, 'A praticar (12)');
    expect(translation(ai), findsNothing);
    expect(translation(ie), findsNothing);
    expect(find.byTooltip('Praticar'), findsNWidgets(12));
    expect(find.byTooltip('Você já lê esta palavra'), findsNothing);

    await selectFilter(tester, 'Feitas (2)');
    expect(translation(ai), findsOneWidget);
    expect(translation(ie), findsOneWidget);
    expect(find.byTooltip('Praticar'), findsNWidgets(2));
    expect(find.byTooltip('Você já lê esta palavra'), findsNWidgets(2));

    await selectFilter(tester, 'Todas (14)');
    expect(find.byTooltip('Praticar'), findsNWidgets(14));
  });

  testWidgets('an empty filter shows the no-matches message', (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    await selectFilter(tester, 'Feitas (0)');

    expect(find.text('Nenhuma palavra encontrada para esse filtro.'),
        findsOneWidget);
    expect(find.byTooltip('Praticar'), findsNothing);
  });

  testWidgets('search matches the word, its reading or its translation',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    await search(tester, 'あおい');
    expect(find.byTooltip('Praticar'), findsOneWidget);
    expect(translation(wordBySlug(c, 'aoi')), findsOneWidget);

    await search(tester, 'iie');
    expect(find.byTooltip('Praticar'), findsOneWidget);
    expect(translation(wordBySlug(c, 'iie')), findsOneWidget);

    await search(tester, 'cima');
    expect(find.byTooltip('Praticar'), findsOneWidget);
    expect(translation(wordBySlug(c, 'ue')), findsOneWidget);
  });

  testWidgets('search ignores case and surrounding spaces', (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    await search(tester, '  CASA ');

    expect(find.byTooltip('Praticar'), findsOneWidget);
    expect(translation(wordBySlug(c, 'ie')), findsOneWidget);
  });

  testWidgets('a search with no hit shows the no-matches message',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    await search(tester, 'zzz');

    expect(find.text('Nenhuma palavra encontrada para esse filtro.'),
        findsOneWidget);
  });

  testWidgets('the search box has a hint and a clear button only with text',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    expect(find.text('Buscar palavras…'), findsOneWidget);
    expect(find.byTooltip('Limpar'), findsNothing);

    await search(tester, 'azul');
    expect(find.byTooltip('Limpar'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
    expect(find.byTooltip('Limpar'), findsNothing);
    expect(find.byTooltip('Praticar'), findsNWidgets(14));
  });

  testWidgets('search and filter combine', (tester) async {
    final (c, _) = await bootMiniWords();
    await c.recordWordAnswer(wordBySlug(c, 'ai'), correct: true);
    await pumpMiniWords(tester, c);

    await search(tester, 'ai');
    expect(find.byTooltip('Praticar'), findsWidgets);

    await selectFilter(tester, 'Feitas (1)');
    expect(find.byTooltip('Praticar'), findsOneWidget);
    expect(translation(wordBySlug(c, 'ai')), findsOneWidget);

    await search(tester, 'azul');
    expect(find.text('Nenhuma palavra encontrada para esse filtro.'),
        findsOneWidget);
  });
}
