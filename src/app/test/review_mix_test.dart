import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/mini_words_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/calligraphy_canvas.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

void main() {
  late MemoryLocalStore store;
  var now = DateTime(2026, 12, 1, 10);

  setUp(() {
    store = MemoryLocalStore();
    now = DateTime(2026, 12, 1, 10);
  });

  Future<AppController> launch() async {
    final c = AppController(
      content: testContent(),
      store: store,
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => now,
    );
    await c.initialize();
    return c;
  }

  Future<AppController> learnerWithAWordDue() async {
    final c = await launch();
    for (final id in c.activeBatch.itemIds) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    final ai = c.unlockedMiniWords.firstWhere((w) => w.text == 'あい');
    await c.recordWordAnswer(ai, correct: true);
    now = DateTime(2026, 12, 30, 10);
    return c;
  }

  Widget host(AppController c, Widget child) => MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: child,
      );

  test('a practised word comes back in review, between writing', () async {
    final c = await learnerWithAWordDue();
    final tasks = c.reviewTasks;
    expect(tasks.first, isA<WritingTask>());
    expect(tasks[1], isA<WordTask>());
    expect(
        tasks.whereType<WritingTask>().length,
        greaterThanOrEqualTo(
            tasks.length - tasks.whereType<WritingTask>().length));
    expect(c.dueReviewCount, 6);
  });

  test('writing only keeps words out and is remembered', () async {
    final c = await learnerWithAWordDue();
    await c.setReviewWritingOnly(true);
    expect(c.reviewTasks.every((t) => t is WritingTask), isTrue);
    expect(c.dueReviewCount, 5);
    expect((await launch()).reviewWritingOnly, isTrue);
  });

  testWidgets('review goes from drawing a kana to answering a word',
      (tester) async {
    final c = await learnerWithAWordDue();
    addTearDown(c.dispose);
    await tester.pumpWidget(host(c, ReviewSessionScreen(controller: c)));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CalligraphyCanvas), const Offset(60, 60));
    await tester.pumpAndSettle();
    for (final label in <String>['Comparar traço', 'Bom']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();

    final ai = c.unlockedMiniWords.firstWhere((w) => w.text == 'あい');
    final drill = c.wordDrill(ai);
    expect(drill.kind, WordDrillKind.read);
    expect(find.text('O que esta palavra quer dizer?'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'amor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(find.text('Certo!'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Escreva de memória'), findsOneWidget);
  });

  testWidgets('a word is practised from the words list, not marked read',
      (tester) async {
    final c = await launch();
    addTearDown(c.dispose);
    for (final id in c.activeBatch.itemIds) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    await tester
        .pumpWidget(host(c, Scaffold(body: MiniWordsScreen(controller: c))));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Já sei ler'), findsNothing);
    final first = c.unlockedMiniWords.first;
    expect(find.text(first.example!.sentence), findsOneWidget);
    expect(find.text(first.example!.translationFor('pt-BR')), findsOneWidget);

    await tester.tap(find.byTooltip('Praticar').first);
    await tester.pumpAndSettle();
    expect(find.text('Começar exercícios'), findsOneWidget);
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();
    expect(find.text('Ouça e escolha o que a palavra quer dizer.'),
        findsOneWidget);
    final word = c.unlockedMiniWords.first;
    final meaning = word.translationFor('pt-BR');
    await tester.tap(find.widgetWithText(OutlinedButton, meaning));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(find.text('Certo!'), findsOneWidget);
    // Word stays pending until the full practice cycle completes.
    expect(c.readWordIds, isNot(contains(word.id)));

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    final morae = WordDrill.morae(word.text);
    if (morae.length >= 2) {
      for (final m in morae) {
        await tester.tap(find.widgetWithText(ActionChip, m).last);
        await tester.pump();
      }
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }

    final contextOption = find.widgetWithText(OutlinedButton, word.text);
    if (contextOption.evaluate().isNotEmpty) {
      await tester.tap(contextOption.first);
    } else {
      await tester.tap(find.widgetWithText(OutlinedButton, meaning));
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(c.readWordIds, contains(word.id));
  });
}
