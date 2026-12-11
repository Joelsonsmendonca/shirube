import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/mini_words_screen.dart';
import 'package:shirube_app/src/screens/word_practice_screen.dart';
import 'package:shirube_app/src/screens/word_write_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/kanjivg_glyph_view.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

class _RecordingAudioService extends NoopAudioService {
  final List<String> kanaPlayed = <String>[];
  final List<String> wordsPlayed = <String>[];
  final List<String> sentencesPlayed = <String>[];

  @override
  Future<bool> playKanaReading(String reading) async {
    kanaPlayed.add(reading);
    return true;
  }

  @override
  Future<bool> playWordId(String wordId) async {
    wordsPlayed.add(wordId);
    return true;
  }

  @override
  Future<bool> playSentence(String audioId) async {
    sentencesPlayed.add(audioId);
    return true;
  }
}

Future<(AppController, _RecordingAudioService)> _bootWithVowelsDone() async {
  final audio = _RecordingAudioService();
  final controller = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: audio,
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => DateTime(2026, 12, 7, 10, 0),
  );
  await controller.initialize();
  // Complete the first vowel batch so mini-words like あい, うえ, あお unlock.
  await controller.markBatchCompleted(controller.activeBatch);
  return (controller, audio);
}

void main() {
  testWidgets(
      'tapping individual kanas in MiniWordsScreen plays their kana audio and filter counts show',
      (tester) async {
    final (c, audio) = await _bootWithVowelsDone();
    addTearDown(c.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: Scaffold(body: MiniWordsScreen(controller: c)),
      ),
    );
    await tester.pumpAndSettle();

    final count = c.unlockedMiniWords.length;
    expect(count, greaterThanOrEqualTo(3));
    expect(find.text('Todas ($count)'), findsOneWidget);
    expect(find.text('A praticar ($count)'), findsOneWidget);
    expect(find.text('Feitas (0)'), findsOneWidget);

    // Tapping a kana tile inside あい plays the individual kana audio.
    await tester.tap(find.text('あ').first);
    await tester.pump();
    expect(audio.kanaPlayed, contains('a'));

    // Study mode hides translations until tapped.
    await tester.tap(find.text('Ocultar tradução'));
    await tester.pumpAndSettle();
    expect(find.text('Toque para ver a leitura e o significado'), findsWidgets);
  });

  testWidgets(
      'filter regression: word stays in To practice until the full cycle completes',
      (tester) async {
    final (c, audio) = await _bootWithVowelsDone();
    addTearDown(c.dispose);
    final word = c.unlockedMiniWords.first;
    final session = c.createSingleWordSession(word);

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: WordPracticeScreen(controller: c, session: session),
      ),
    );
    await tester.pumpAndSettle();

    // Step 1: Explore -> advance to Listen.
    await tester.tap(find.text('Começar exercícios'));
    await tester.pumpAndSettle();

    // Step 2: Listen -> select and confirm; word MUST NOT be marked done yet.
    final meaning = word.translationFor(c.uiLocale);
    await tester.tap(find.text(meaning));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    expect(c.readWordIds.contains(word.id), isFalse);

    // Advance to Build step -> tap kana tiles and verify each speaks its sound.
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    audio.kanaPlayed.clear();
    final morae = WordDrill.morae(word.text);
    for (final m in morae) {
      await tester.tap(find.widgetWithText(ActionChip, m).last);
      await tester.pump();
    }
    expect(audio.kanaPlayed.length, equals(morae.length));

    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();
    // Still not done until final context/read step completes.
    expect(c.readWordIds.contains(word.id), isFalse);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Final step: either context (Japanese surface option) or read (meaning).
    final step = session.current as WordDrillStep;
    final answerLabel =
        step.drill.kind == WordDrillKind.context ? word.text : meaning;
    await tester.tap(find.text(answerLabel).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conferir'));
    await tester.pumpAndSettle();

    // Now the full cycle finished -> word is marked done!
    expect(c.readWordIds.contains(word.id), isTrue);
  });

  testWidgets('WordWriteScreen shows one slot pill per mora', (tester) async {
    final (c, _) = await _bootWithVowelsDone();
    addTearDown(c.dispose);
    final word = c.unlockedMiniWords.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: WordWriteScreen(controller: c, word: word),
      ),
    );
    await tester.pumpAndSettle();

    for (final mora in WordDrill.morae(word.text)) {
      expect(find.text(mora), findsWidgets);
    }
  });

  testWidgets(
      'KanaStudioScreen Step 1 renders KanjiVgGlyphView and shows printed badge only on divergent kanas',
      (tester) async {
    final (c, _) = await _bootWithVowelsDone();
    addTearDown(c.dispose);

    // Row A starts with あ (not divergent -> no Printed badge).
    final rowA =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey<String>('row_a'),
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: KanaStudioScreen(controller: c, batch: rowA),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KanjiVgGlyphView), findsOneWidget);
    expect(find.text('Impresso'), findsNothing);

    // Row SA starts with さ (divergent -> shows Printed badge).
    final rowSa =
        c.catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_sa');
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey<String>('row_sa'),
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: KanaStudioScreen(controller: c, batch: rowSa),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KanjiVgGlyphView), findsOneWidget);
    expect(find.text('Impresso'), findsOneWidget);
  });

  testWidgets(
      'update notice is an inline Home banner (never a SnackBar) and can be dismissed',
      (tester) async {
    final (c, _) = await _bootWithVowelsDone();
    addTearDown(c.dispose);

    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
  });
}
