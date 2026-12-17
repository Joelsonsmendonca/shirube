import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/confusable_pairs_screen.dart';
import 'package:shirube_app/src/screens/kana_sprint_screen.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/screens/visual_cues_screen.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/mnemonic_visual_overlay.dart';
import 'package:shirube_app/src/widgets/word_visual_badge.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

Future<AppController> _createController({
  DateTime Function()? clock,
}) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: clock ?? () => DateTime(2026, 12, 11, 10),
  );
  await c.initialize();
  return c;
}

Widget _wrap(Widget child) => MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: child,
    );

void main() {
  testWidgets(
      'all 92 basic Hiragana and Katakana have custom vector visual cue illustrations',
      (tester) async {
    final catalog = JapaneseKanaCatalog.build();
    final basics = catalog.items
        .where((i) =>
            (i.script == 'hiragana' || i.script == 'katakana') &&
            i.symbol.runes.length == 1 &&
            !catalog.batches.any((b) =>
                (b.id.contains('dakuten') || b.id.contains('yoon')) &&
                b.itemIds.contains(i.id)))
        .toList();

    expect(basics, hasLength(92));
    for (final item in basics) {
      expect(
        MnemonicVisualOverlay.hasCustomIllustration(item.symbol),
        isTrue,
        reason: 'Missing custom visual illustration for ${item.symbol}',
      );
    }

    // Spot-render several Hiragana & Katakana overlays including く.
    await tester.pumpWidget(
      _wrap(
        const Scaffold(
          body: Wrap(
            children: <Widget>[
              MnemonicVisualOverlay(symbol: 'く', size: 120),
              MnemonicVisualOverlay(symbol: 'き', size: 120),
              MnemonicVisualOverlay(symbol: 'ク', size: 120),
              MnemonicVisualOverlay(symbol: 'シ', size: 120),
              MnemonicVisualOverlay(symbol: 'ツ', size: 120),
              MnemonicVisualOverlay(symbol: 'ン', size: 120),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Home opens dedicated Visual Cues screen and Reading Sprint cleanly',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);
    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    await c.markBatchCompleted(rowA);

    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    // No "Mnemônico" jargon anywhere on Home.
    expect(find.textContaining('Mnemôn'), findsNothing);

    await tester.tap(find.text('Mais treino').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dicas visuais').first);
    await tester.pumpAndSettle();
    expect(find.byType(VisualCuesScreen), findsOneWidget);
    expect(find.text('Ver só o kana'), findsOneWidget);

    // Flip illustration off and back on.
    await tester.tap(find.text('Ver só o kana'));
    await tester.pumpAndSettle();
    expect(find.text('Mostrar desenho'), findsOneWidget);

    // Reading practice is reached from the Study screen, not from Visual Cues.
    Navigator.of(tester.element(find.byType(VisualCuesScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Treino de sons'));
    await tester.pumpAndSettle();
    expect(find.byType(KanaSprintScreen), findsOneWidget);
    expect(find.text('Ver dica visual'), findsOneWidget);
    expect(find.text('Conferir'), findsOneWidget);

    await tester.tap(find.text('Ver dica visual'));
    await tester.pumpAndSettle();
    expect(find.text('Esconder dica'), findsOneWidget);

    // Selecting an option never auto-advances until Conferir -> Continuar.
    final optionReadings = <String>['a', 'i', 'u', 'e', 'o'];
    final firstChoice = optionReadings.firstWhere(
      (r) => find.text(r).evaluate().isNotEmpty,
    );
    await tester.ensureVisible(find.text(firstChoice));
    await tester.pumpAndSettle();
    await tester.tap(find.text(firstChoice));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Continuar'), findsNothing);
    expect(find.text('Conferir'), findsOneWidget);

    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.textContaining('1/'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Conferir'), findsOneWidget);
  });

  testWidgets(
      'KanaStudioScreen runs phased visual cues -> sight check before tracing',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);
    final rowKa =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_ka');

    await tester.pumpWidget(
      _wrap(KanaStudioScreen(controller: c, batch: rowKa)),
    );
    await tester.pumpAndSettle();

    // Phase 1: Visual cues for all 5 items (ka, ki, ku, ke, ko).
    expect(find.textContaining('Dica visual e som'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
    }

    // Phase 2: Quick sight check before guided tracing.
    expect(find.textContaining('Reconhecer no olho'), findsOneWidget);
    expect(find.text('Ver dica visual'), findsOneWidget);
  });

  testWidgets(
      'ConfusablePairsScreen defaults to studied-only and offers Include all toggle',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);

    await tester.pumpWidget(
      _wrap(ConfusablePairsScreen(controller: c, initialScript: 'hiragana')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Poucos pares estudados ainda'), findsOneWidget);
    await tester.tap(find.text('Incluir todos').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Ouça e toque no caractere'), findsOneWidget);
  });

  testWidgets(
      'ReviewSessionScreen supports visual hint reveal during reading and writing review',
      (tester) async {
    var now = DateTime(2026, 12, 10, 10);
    final c = await _createController(clock: () => now);
    addTearDown(c.dispose);
    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    for (final id in rowA.itemIds) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    await c.markBatchCompleted(rowA);
    now = DateTime(2026, 12, 11, 10);
    final firstReviewTask = c
        .reviewTasksFor(
          filter: ReviewCategoryFilter.all,
          includeRecognition: true,
        )
        .first;
    final hintItem = switch (firstReviewTask) {
      WritingTask(:final item) => item,
      RecognitionTask(:final item) => item,
      _ => throw StateError('The row A review should contain kana tasks.'),
    };

    await tester.pumpWidget(
      _wrap(
        ReviewSessionScreen(
          controller: c,
          filter: ReviewCategoryFilter.all,
          includeRecognition: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // D+1 review uses reading-first recognition with visual hint button.
    expect(find.text('Ver dica visual'), findsOneWidget);
    await tester.tap(find.text('Ver dica visual'));
    await tester.pumpAndSettle();
    expect(find.text('Esconder dica'), findsOneWidget);
    expect(find.text(c.mnemonicForItem(hintItem)), findsNothing);
  });

  testWidgets(
      'Quick word session teaches unseen words (e.g. iie) with WordVisualBadge before quizzing',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);
    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    await c.markBatchCompleted(rowA);

    final iie = c.content.words.firstWhere((w) => w.id == 'ja:word:iie');
    final session = c.createQuickWordSession(<WordEntry>[iie]);
    await tester.pumpWidget(
      _wrap(WordPracticeScreen(controller: c, session: session)),
    );
    await tester.pumpAndSettle();

    // Unseen word opens on WordExploreStep with visual badge + meaning first!
    expect(find.byType(WordVisualBadge), findsOneWidget);
    expect(find.text(iie.translationFor('pt-BR')), findsOneWidget);
    expect(find.text('Começar exercícios'), findsOneWidget);
  });
}
