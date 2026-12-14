import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/batch_fixation_screen.dart';
import 'package:shirube_app/src/screens/notebook_screen.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';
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

Future<AppController> _createController({
  MemoryLocalStore? store,
  NoopAudioService? audio,
  DateTime Function()? clock,
}) async {
  final c = AppController(
    content: testContent(),
    store: store ?? MemoryLocalStore(),
    audio: audio ?? NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: clock ?? () => DateTime(2026, 12, 8, 10),
  );
  await c.initialize();
  await c.completeOnboarding();
  return c;
}

Widget _wrap(Widget child) => MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: child,
    );

void main() {
  testWidgets(
      'Proposal A Home opens Practice Notebook, draws freely, and saves a page only when requested',
      (tester) async {
    final store = MemoryLocalStore();
    final c = await _createController(store: store);
    addTearDown(c.dispose);

    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    expect(find.textContaining('Unidade 1'), findsOneWidget);
    await tester.tap(find.text('Caderno').first);
    await tester.pumpAndSettle();

    expect(find.byType(PracticeNotebookScreen), findsOneWidget);
    expect(c.savedNotebookPages, isEmpty);

    // Draw a stroke on the first practice square
    final firstCanvas = find.byType(CalligraphyCanvas).first;
    await tester.drag(firstCanvas, const Offset(50, 40));
    await tester.pumpAndSettle();

    // Saving is opt-in: still empty until user taps Save page
    expect(c.savedNotebookPages, isEmpty);

    await tester.tap(find.byTooltip('Salvar página'));
    await tester.pumpAndSettle();

    expect(c.savedNotebookPages, hasLength(1));
    expect(c.totalReviewsCount, equals(0));
  });

  testWidgets(
      'ReviewSessionScreen requeues Again within the session and supports Undo rating',
      (tester) async {
    var now = DateTime(2026, 12, 5, 10);
    final c = await _createController(clock: () => now);
    addTearDown(c.dispose);

    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.good);
    await c.recordReview(itemId: 'ja:hiragana:i', rating: FsrsRating.good);
    now = DateTime(2026, 12, 6, 10);
    final beforeReviews = c.totalReviewsCount;

    await tester.pumpWidget(_wrap(ReviewSessionScreen(controller: c)));
    await tester.pumpAndSettle();

    // Draw and rate "De novo" (Again) -> item is requeued and Undo appears
    await tester.drag(find.byType(CalligraphyCanvas), const Offset(50, 50));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Comparar traço'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comparar traço'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('De novo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('De novo'));
    await tester.pumpAndSettle();

    expect(c.totalReviewsCount, equals(beforeReviews + 1));
    expect(find.byTooltip('Desfazer'), findsOneWidget);
    expect(
      find.text('Este item volta daqui a pouco na sessão.'),
      findsOneWidget,
    );

    // Undo restores the previous review count cleanly
    await tester.tap(find.byTooltip('Desfazer'));
    await tester.pumpAndSettle();

    expect(c.totalReviewsCount, equals(beforeReviews));
  });

  testWidgets(
      'PlacementQuizScreen marks Hiragana & Katakana known to unlock Kanji and allows undo',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);

    expect(c.kanjiOpen, isFalse);

    await tester.pumpWidget(
      _wrap(PlacementQuizScreen(controller: c, script: 'hiragana')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar Hiragana como já sei'));
    await tester.pumpAndSettle();
    expect(c.isScriptMastered('hiragana'), isTrue);

    await c.markScriptMastered('katakana');
    expect(c.kanjiOpen, isTrue);

    await c.unmarkScriptMastered('katakana');
    expect(c.kanjiOpen, isFalse);
  });

  test('leftHanded and audioSlow preferences persist and update AudioService',
      () async {
    final store = MemoryLocalStore();
    final audio = NoopAudioService();
    final c = await _createController(store: store, audio: audio);
    addTearDown(c.dispose);

    await c.setLeftHanded(true);
    await c.setAudioSlow(true);
    expect(audio.playbackRate, equals(0.75));

    final reloadedAudio = NoopAudioService();
    final reloaded =
        await _createController(store: store, audio: reloadedAudio);
    addTearDown(reloaded.dispose);

    expect(reloaded.leftHanded, isTrue);
    expect(reloaded.audioSlow, isTrue);
    expect(reloadedAudio.playbackRate, equals(0.75));
  });

  testWidgets('BatchFixationScreen opens with recognition phase for row_a',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);

    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    await tester.pumpWidget(
      _wrap(BatchFixationScreen(controller: c, batch: rowA)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Rodada de fixação'), findsOneWidget);
    expect(find.textContaining('Reconhecimento'), findsOneWidget);
  });

  testWidgets(
      'PracticeNotebookScreen renders every mora of a multi-kana word (e.g. すみません)',
      (tester) async {
    final c = await _createController();
    addTearDown(c.dispose);

    final sumimasen = c.content.words.firstWhere(
      (w) => w.text == 'すみません',
      orElse: () => c.content.words.firstWhere((w) => w.text.length >= 4),
    );
    await tester.pumpWidget(
      _wrap(PracticeNotebookScreen(controller: c, initialWord: sumimasen)),
    );
    await tester.pumpAndSettle();

    expect(find.text(sumimasen.text), findsOneWidget);
    for (final mora in WordDrill.morae(sumimasen.text)) {
      expect(find.textContaining(mora), findsWidgets);
    }
  });
}
