import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/batch_fixation_screen.dart';
import 'package:shirube_app/src/screens/kana_sprint_screen.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_app/src/screens/word_write_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/word_visual_badge.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

Future<AppController> _bootController({
  bool completeRowA = true,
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
  if (completeRowA) {
    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    await c.markBatchCompleted(rowA);
  }
  return c;
}

Widget _host(Widget child) => MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: child,
    );

void main() {
  testWidgets(
      'WordPracticeScreen quick session shows Next word before last explore and step counter in title',
      (tester) async {
    final c = await _bootController();
    addTearDown(c.dispose);
    final words = c.unlockedMiniWords.take(2).toList();
    expect(words, hasLength(2));

    final session = c.createQuickWordSession(words);
    await tester.pumpWidget(
      _host(
        WordPracticeScreen(
          controller: c,
          session: session,
          title: 'Sessão rápida',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Title includes step counter 1/N and button says Próxima palavra (not Começar exercícios).
    expect(find.text('Sessão rápida · 1/${session.total}'), findsOneWidget);
    expect(find.text('Próxima palavra'), findsOneWidget);
    expect(find.text('Começar exercícios'), findsNothing);

    await tester.tap(find.text('Próxima palavra'));
    await tester.pumpAndSettle();

    // Second (final) explore updates counter and switches CTA to Começar exercícios.
    expect(find.text('Sessão rápida · 2/${session.total}'), findsOneWidget);
    expect(find.text('Começar exercícios'), findsOneWidget);
    expect(find.text('Próxima palavra'), findsNothing);
  });

  testWidgets('WordWriteScreen renders WordVisualBadge in the word header',
      (tester) async {
    final c = await _bootController();
    addTearDown(c.dispose);
    final word = c.unlockedMiniWords.first;

    await tester.pumpWidget(_host(WordWriteScreen(controller: c, word: word)));
    await tester.pumpAndSettle();

    expect(find.byType(WordVisualBadge), findsOneWidget);
  });

  testWidgets(
      'PlacementQuizScreen uses select -> Conferir -> Continuar without 520ms auto-advance',
      (tester) async {
    final c = await _bootController(completeRowA: false);
    addTearDown(c.dispose);

    await tester.pumpWidget(
      _host(PlacementQuizScreen(controller: c, script: 'hiragana')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(c.t('placement.start_quiz')));
    await tester.pumpAndSettle();

    expect(
      find.text(c.t('placement.progress', <String, Object>{
        'current': 1,
        'total': 10,
      })),
      findsOneWidget,
    );
    expect(find.text('Conferir'), findsOneWidget);

    // Tap first option pill (inside GridView) and wait > 600ms: must NOT auto-advance.
    final gridInkWells = find.descendant(
      of: find.byType(GridView),
      matching: find.byType(InkWell),
    );
    await tester.tap(gridInkWells.first);
    await tester.pump(const Duration(milliseconds: 700));
    expect(
      find.text(c.t('placement.progress', <String, Object>{
        'current': 1,
        'total': 10,
      })),
      findsOneWidget,
    );
    expect(find.text('Continuar'), findsNothing);

    // Confirming reveals feedback and Continuar; tapping Continuar advances to question 2.
    await tester.ensureVisible(find.text('Conferir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar'), findsOneWidget);

    await tester.ensureVisible(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(
      find.text(c.t('placement.progress', <String, Object>{
        'current': 2,
        'total': 10,
      })),
      findsOneWidget,
    );
    expect(find.text('Conferir'), findsOneWidget);
  });

  testWidgets(
      'KanaSprintScreen, BatchFixationScreen, and ReviewSessionScreen ask before leaving mid-session',
      (tester) async {
    var now = DateTime(2026, 12, 10, 10);
    final c = await _bootController(clock: () => now);
    addTearDown(c.dispose);
    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    for (final id in rowA.itemIds) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    now = DateTime(2026, 12, 11, 10);

    // Helper: push a screen on top of a root scaffold so Back pops cleanly.
    Future<void> pushScreen(Widget screen) async {
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(builder: (_) => screen),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    // 1) KanaSprintScreen: at step 0 back pops immediately without dialog.
    await pushScreen(KanaSprintScreen(controller: c));
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.text(c.t('study.leave_session_title')), findsNothing);

    // Answer 1 item -> now back asks for confirmation.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final sprintChoice = <String>['a', 'i', 'u', 'e', 'o']
        .firstWhere((r) => find.text(r).evaluate().isNotEmpty);
    await tester.tap(find.text(sprintChoice));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text(c.t('study.leave_session_title')), findsOneWidget);
    await tester.tap(find.text(c.t('study.leave_batch_confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);

    // 2) ReviewSessionScreen: answer 1 recognition card -> back asks for confirmation.
    await pushScreen(
      ReviewSessionScreen(
        controller: c,
        filter: ReviewCategoryFilter.all,
        includeRecognition: true,
      ),
    );
    final reviewChoice = <String>['a', 'i', 'u', 'e', 'o']
        .firstWhere((r) => find.text(r).evaluate().isNotEmpty);
    await tester.tap(find.text(reviewChoice));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text(c.t('study.leave_session_title')), findsOneWidget);
    await tester.tap(find.text(c.t('study.leave_batch_confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);

    // 3) BatchFixationScreen: advance 1 step -> back asks for confirmation.
    await pushScreen(BatchFixationScreen(controller: c, batch: rowA));
    final firstFixChoice = <String>['a', 'i', 'u', 'e', 'o']
        .firstWhere((r) => find.text(r).evaluate().isNotEmpty);
    await tester.tap(find.text(firstFixChoice));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text(c.t('study.leave_session_title')), findsOneWidget);
    await tester.tap(find.text(c.t('lesson.stay')));
    await tester.pumpAndSettle();
    expect(find.byType(BatchFixationScreen), findsOneWidget);
  });

  testWidgets('Home mobile omits the duplicate floating Caderno pill',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final c = await _bootController();
    addTearDown(c.dispose);

    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    // Unit banners keep their inline Caderno pill, while no floating overlay pill exists.
    expect(find.text('Caderno'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(Positioned),
        matching: find.text('Caderno'),
      ),
      findsNothing,
    );
  });
}
