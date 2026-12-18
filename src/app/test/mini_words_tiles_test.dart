import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/widgets/kana_mora_bar.dart';
import 'package:shirube_app/src/widgets/word_visual_badge.dart';

import 'support/mini_words_harness.dart';

void main() {
  testWidgets('a to-practice tile shows every part of the word',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ai = wordBySlug(c, 'ai');
    final tile = tileOf(ai);

    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.byType(KanaMoraBar)),
        findsOneWidget);
    expect(
        tester
            .widget<KanaMoraBar>(
                find.descendant(of: tile, matching: find.byType(KanaMoraBar)))
            .fontSize,
        25);
    final badge = tester.widget<WordVisualBadge>(
        find.descendant(of: tile, matching: find.byType(WordVisualBadge)));
    expect(badge.word.id, ai.id);
    expect(badge.size, 36);
    expect(
        find.descendant(of: tile, matching: find.text('amor')), findsOneWidget);
    expect(
        find.descendant(of: tile, matching: find.text('ai')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text(ai.example!.sentence)),
        findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text(ai.example!.reading)),
        findsOneWidget);
    expect(
        find.descendant(
            of: tile, matching: find.text(ai.example!.translationFor('pt-BR'))),
        findsOneWidget);
    expect(find.descendant(of: tile, matching: find.byTooltip('Ouvir')),
        findsNWidgets(2));
    expect(find.descendant(of: tile, matching: find.byTooltip('Praticar')),
        findsOneWidget);
    expect(
        find.descendant(of: tile, matching: find.byTooltip('Escrever à mão')),
        findsOneWidget);
    expect(
        find.descendant(
            of: tile, matching: find.byTooltip('Você já lê esta palavra')),
        findsNothing);
  });

  testWidgets('only a done tile carries the read badge', (tester) async {
    final (c, _) = await bootMiniWords();
    final ai = wordBySlug(c, 'ai');
    await c.recordWordAnswer(ai, correct: true);
    await pumpMiniWords(tester, c);

    expect(
        find.descendant(
            of: tileOf(ai),
            matching: find.byTooltip('Você já lê esta palavra')),
        findsOneWidget);
    expect(
        find.descendant(
            of: tileOf(wordBySlug(c, 'ie')),
            matching: find.byTooltip('Você já lê esta palavra')),
        findsNothing);
  });

  testWidgets('tiles follow the order of the unlocked words', (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    final tops = <double>[
      for (final w in c.unlockedMiniWords) tester.getTopLeft(tileOf(w)).dy,
    ];

    expect(tops, orderedEquals(<double>[...tops]..sort()));
  });

  testWidgets('the listen buttons play the word and its example',
      (tester) async {
    final (c, audio) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ai = wordBySlug(c, 'ai');
    final listen =
        find.descendant(of: tileOf(ai), matching: find.byTooltip('Ouvir'));

    await tester.tap(listen.first);
    await tester.pump();
    expect(audio.words, <String>[ai.id]);
    expect(audio.sentences, isEmpty);

    await tester.tap(listen.last);
    await tester.pump();
    expect(audio.sentences, <String>[ai.example!.audio]);
  });

  testWidgets('hiding the study hints covers every tile until tapped',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ai = wordBySlug(c, 'ai');
    expect(find.text('Toque para ver a leitura e o significado'), findsNothing);

    await tester.tap(find.text('Ocultar tradução'));
    await tester.pumpAndSettle();

    expect(find.text('Mostrar tradução'), findsOneWidget);
    expect(find.text('Ocultar tradução'), findsNothing);
    expect(find.text('Toque para ver a leitura e o significado'),
        findsNWidgets(14));
    expect(translation(ai), findsNothing);
    expect(find.byType(WordVisualBadge), findsNothing);
    expect(find.text(ai.example!.sentence), findsNothing);
    // The word itself and its actions stay available while hidden.
    expect(find.byType(KanaMoraBar), findsNWidgets(14));
    expect(find.byTooltip('Praticar'), findsNWidgets(14));

    await tester.tap(find.descendant(
        of: tileOf(ai),
        matching: find.text('Toque para ver a leitura e o significado')));
    await tester.pumpAndSettle();

    expect(find.text('Toque para ver a leitura e o significado'),
        findsNWidgets(13));
    expect(translation(ai), findsOneWidget);
    expect(find.text(ai.example!.sentence), findsOneWidget);
    expect(find.byType(WordVisualBadge), findsOneWidget);
  });

  testWidgets('toggling the hints twice hides revealed tiles again',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ai = wordBySlug(c, 'ai');
    await tester.tap(find.text('Ocultar tradução'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: tileOf(ai),
        matching: find.text('Toque para ver a leitura e o significado')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mostrar tradução'));
    await tester.pumpAndSettle();
    expect(translation(ai), findsOneWidget);
    expect(find.byType(WordVisualBadge), findsNWidgets(14));

    await tester.tap(find.text('Ocultar tradução'));
    await tester.pumpAndSettle();

    expect(find.text('Toque para ver a leitura e o significado'),
        findsNWidgets(14));
    expect(translation(ai), findsNothing);
  });

  testWidgets('a revealed tile stays revealed through a search',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ai = wordBySlug(c, 'ai');
    await tester.tap(find.text('Ocultar tradução'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: tileOf(ai),
        matching: find.text('Toque para ver a leitura e o significado')));
    await tester.pumpAndSettle();

    await search(tester, 'ai');
    await search(tester, '');

    expect(translation(ai), findsOneWidget);
    expect(find.text('Toque para ver a leitura e o significado'),
        findsNWidgets(13));
  });
}
