import '../contracts/study_content_codec.dart';
import 'models.dart';

/// The words and grammar lessons shipped with the app as JSON
/// (assets/catalog), loaded once at startup.
class StudyContent {
  const StudyContent({required this.words, required this.lessons});

  factory StudyContent.parse({
    required String wordsJson,
    required String grammarJson,
  }) =>
      StudyContent(
        words: StudyContentCodec.parseWords(wordsJson),
        lessons: List<GrammarLesson>.unmodifiable(
          List<GrammarLesson>.of(StudyContentCodec.parseGrammar(grammarJson))
            ..sort((a, b) => a.order.compareTo(b.order)),
        ),
      );

  static const String wordsAsset = 'assets/catalog/words.json';
  static const String grammarAsset = 'assets/catalog/grammar.json';

  final List<WordEntry> words;
  final List<GrammarLesson> lessons;
}
