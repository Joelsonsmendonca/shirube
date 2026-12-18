import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/mini_words_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/kana_mora_bar.dart';
import 'package:shirube_core/shirube_core.dart';

import 'test_content.dart';

class MiniWordsAudio extends NoopAudioService {
  final List<String> words = <String>[];
  final List<String> sentences = <String>[];

  @override
  Future<bool> playWordId(String wordId) async {
    words.add(wordId);
    return true;
  }

  @override
  Future<bool> playSentence(String audioId) async {
    sentences.add(audioId);
    return true;
  }
}

/// With [vowelsDone] the first vowel batch is complete, which unlocks
/// fourteen real words in the same order the screen lists them.
Future<(AppController, MiniWordsAudio)> bootMiniWords({
  bool vowelsDone = true,
}) async {
  final audio = MiniWordsAudio();
  // Strictly increasing so first-answered order is not decided by id ties.
  var now = DateTime(2026, 12, 7, 10);
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: audio,
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => now = now.add(const Duration(milliseconds: 1)),
  );
  await c.initialize();
  if (vowelsDone) await c.markBatchCompleted(c.activeBatch);
  addTearDown(c.dispose);
  return (c, audio);
}

WordEntry wordBySlug(AppController c, String slug) =>
    c.unlockedMiniWords.firstWhere((w) => w.id == 'ja:word:$slug');

/// A tall surface keeps every lazily built tile on screen without scrolling.
Future<void> pumpMiniWords(
  WidgetTester tester,
  AppController c, {
  double width = 900,
}) async {
  tester.view.physicalSize = Size(width, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: Scaffold(body: MiniWordsScreen(controller: c)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> selectFilter(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pumpAndSettle();
}

/// A Text widget, so the same words typed into the search box do not count.
Finder translation(WordEntry w) {
  final text = w.translationFor('pt-BR');
  return find.byWidgetPredicate((o) => o is Text && o.data == text);
}

/// The card holding one word; it is the only container with this margin.
Finder tileOf(WordEntry w) => find.ancestor(
      of: find.byWidgetPredicate(
        (o) => o is KanaMoraBar && o.wordText == w.text,
      ),
      matching: find.byWidgetPredicate(
        (o) => o is Container && o.margin == const EdgeInsets.only(bottom: 12),
      ),
    );
