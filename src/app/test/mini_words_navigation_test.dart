import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/mini_words_screen.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_app/src/screens/word_write_screen.dart';

import 'support/mini_words_harness.dart';

void main() {
  testWidgets('the practice button opens a one-word session', (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ue = wordBySlug(c, 'ue');

    await tester.tap(
        find.descendant(of: tileOf(ue), matching: find.byTooltip('Praticar')));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.controller, same(c));
    expect(screen.title, 'Prática de palavras');
    expect(screen.session.targetWords.map((w) => w.id), <String>[ue.id]);
    expect(find.byType(MiniWordsScreen), findsNothing);
  });

  testWidgets('the write button opens the word writing screen', (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    final ao = wordBySlug(c, 'ao');

    await tester.tap(find.descendant(
        of: tileOf(ao), matching: find.byTooltip('Escrever à mão')));
    await tester.pumpAndSettle();

    final screen = tester.widget<WordWriteScreen>(find.byType(WordWriteScreen));
    expect(screen.controller, same(c));
    expect(screen.word.id, ao.id);
    expect(find.byType(WordPracticeScreen), findsNothing);
  });

  testWidgets('going back returns to the list with its filter intact',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);
    await search(tester, 'casa');
    await tester.tap(find.byTooltip('Praticar'));
    await tester.pumpAndSettle();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();

    expect(find.byType(WordPracticeScreen), findsNothing);
    expect(find.byTooltip('Praticar'), findsOneWidget);
    expect(translation(wordBySlug(c, 'ie')), findsOneWidget);
  });

  testWidgets('the quick session offers five words and starts on them',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await pumpMiniWords(tester, c);

    expect(find.text('Sessão rápida (5)'), findsOneWidget);
    expect(
        find.text('Ouça, monte e complete frases sem cola.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Praticar'));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.title, 'Sessão rápida (5)');
    expect(screen.session.targetWords.map((w) => w.id),
        c.unlockedMiniWords.take(5).map((w) => w.id));
  });

  testWidgets('the quick session skips done words and counts what is left',
      (tester) async {
    final (c, _) = await bootMiniWords();
    final all = c.unlockedMiniWords.toList();
    final done = all.take(all.length - 4).map((w) => w.id).toSet();
    for (final w in all.where((w) => done.contains(w.id))) {
      await c.recordWordAnswer(w, correct: true);
    }
    await pumpMiniWords(tester, c);

    expect(find.text('Sessão rápida (4)'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Praticar'));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.title, 'Sessão rápida (4)');
    expect(screen.session.targetWords.map((w) => w.id), <String>[
      for (final w in all)
        if (!done.contains(w.id)) w.id,
    ]);
  });

  testWidgets('the quick session ignores the search and the filter',
      (tester) async {
    final (c, _) = await bootMiniWords();
    await c.recordWordAnswer(wordBySlug(c, 'ai'), correct: true);
    await pumpMiniWords(tester, c);
    await selectFilter(tester, 'Feitas (1)');
    await search(tester, 'zzz');

    await tester.tap(find.widgetWithText(FilledButton, 'Praticar'));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.session.targetWords, hasLength(5));
    expect(screen.session.targetWords.map((w) => w.id),
        isNot(contains(wordBySlug(c, 'ai').id)));
  });

  testWidgets('with every word done the quick session revisits them',
      (tester) async {
    final (c, _) = await bootMiniWords();
    for (final w in c.unlockedMiniWords) {
      await c.recordWordAnswer(w, correct: true);
    }
    await pumpMiniWords(tester, c);

    expect(find.text('Sessão rápida (5)'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Praticar'));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.session.targetWords.map((w) => w.id),
        c.unlockedMiniWords.take(5).map((w) => w.id));
  });

  testWidgets('a short backlog is not padded in the quick session',
      (tester) async {
    final (c, _) = await bootMiniWords();
    final all = c.unlockedMiniWords.toList();
    for (final w in all.take(all.length - 2)) {
      await c.recordWordAnswer(w, correct: true);
    }
    await pumpMiniWords(tester, c);

    expect(find.text('Sessão rápida (2)'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Praticar'));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WordPracticeScreen>(find.byType(WordPracticeScreen));
    expect(screen.title, 'Sessão rápida (2)');
    expect(screen.session.targetWords.map((w) => w.id),
        all.skip(all.length - 2).map((w) => w.id));
  });
}
