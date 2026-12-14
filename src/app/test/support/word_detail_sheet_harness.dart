import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/word_detail_sheet.dart';
import 'package:shirube_core/shirube_core.dart';

import 'test_content.dart';

class RecordingAudio extends NoopAudioService {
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

const testWord = WordEntry(
  id: 'ja:word:test',
  language: 'ja',
  script: 'jpan',
  text: '本',
  reading: 'hon',
  translations: <String, String>{'en': 'book'},
);

const saveableToken = GrammarToken(
  surface: '本',
  gloss: <String, String>{'en': 'book'},
  wordId: 'ja:word:test',
);

const particleToken = GrammarToken(
  surface: 'は',
  gloss: <String, String>{'en': 'topic'},
  wordId: 'ja:word:test',
  isParticle: true,
);

WordDetailEntry buildDetail({
  List<RubySegment> header = const <RubySegment>[RubySegment(text: '本')],
  String displayText = '本',
  String? dictionaryForm,
  String? attachedParticle,
  String? attachedParticleRole,
  String spokenKana = 'ほん',
  String moraRomaji = 'ho-n',
  bool showBracketedKana = false,
  String meaning = 'livro',
  String? audioId,
  String? contextNote,
  List<KanjiDictionaryEntry> kanji = const <KanjiDictionaryEntry>[],
  List<WordUsageExample> examples = const <WordUsageExample>[],
}) =>
    WordDetailEntry(
      headerSegments: header,
      displayText: displayText,
      spokenKana: spokenKana,
      moraRomaji: moraRomaji,
      showBracketedKana: showBracketedKana,
      meaning: meaning,
      dictionaryForm: dictionaryForm,
      attachedParticle: attachedParticle,
      attachedParticleRole: attachedParticleRole,
      audioId: audioId,
      contextNote: contextNote,
      kanji: kanji,
      examples: examples,
    );

KanjiDictionaryEntry buildKanji({
  List<String> parts = const <String>[],
  List<String> on = const <String>[],
  List<String> kun = const <String>[],
}) =>
    KanjiDictionaryEntry(
      symbol: '食',
      meanings: const <String, String>{'pt-BR': 'comer', 'en': 'eat'},
      radical: '食',
      radicalMeaning: const <String, String>{'pt-BR': 'comida'},
      parts: parts,
      onReadings: on,
      kunReadings: kun,
    );

const usageExample = WordUsageExample(
  sentence: 'ほんをよむ',
  kanaReading: 'ほんをよむ',
  romajiReading: 'hon o yomu',
  translation: 'Eu leio um livro.',
  audio: 'example_audio_1',
);

class SheetHarness {
  late AppController c;
  late RecordingAudio audio;

  Future<void> setUp() async {
    audio = RecordingAudio();
    c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: audio,
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
    );
    await c.initialize();
    await c.completeOnboarding();
    addTearDown(c.dispose);
  }

  Future<void> open(
    WidgetTester tester,
    WordDetailEntry detail, {
    GrammarToken token = saveableToken,
    WordEntry? word = testWord,
  }) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: Scaffold(
        body: WordDetailSheet(
          controller: c,
          token: token,
          detail: detail,
          word: word,
          readingId: 'ja:reading:test',
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }
}
