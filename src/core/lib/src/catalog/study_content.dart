import '../contracts/study_content_codec.dart';
import '../errors/domain_error.dart';
import 'models.dart';

/// The words and grammar lessons shipped with the app as JSON
/// (assets/catalog), loaded once at startup. Callers read the files, so the
/// same code serves the Flutter asset bundle and plain disk reads.
class StudyContent {
  const StudyContent({required this.words, required this.lessons});

  /// [files] maps each path listed in [indexJson] to its contents. Every
  /// error carries the file it came from, so a broken contribution points at
  /// the exact file to fix.
  factory StudyContent.parse({
    required String indexJson,
    required Map<String, String> files,
  }) {
    final index = StudyContentCodec.parseIndex(indexJson);
    final words = <WordEntry>[
      for (final path in index.words)
        ..._inFile(path, files, StudyContentCodec.parseWords),
    ];
    final lessons = <GrammarLesson>[
      for (final path in index.grammar)
        _inFile(path, files, StudyContentCodec.parseGrammarLesson),
    ]..sort((a, b) => a.order.compareTo(b.order));

    _unique(words.map((w) => w.id));
    _unique(lessons.map((l) => l.id));
    _unique(lessons.map((l) => 'order ${l.order}'));
    _unique(lessons.expand((l) => l.drills).map((d) => d.srsItemId));
    return StudyContent(
      words: List<WordEntry>.unmodifiable(words),
      lessons: List<GrammarLesson>.unmodifiable(lessons),
    );
  }

  static const String catalogDir = 'assets/catalog';
  static const String indexAsset = '$catalogDir/index.json';

  final List<WordEntry> words;
  final List<GrammarLesson> lessons;

  static T _inFile<T>(
      String path, Map<String, String> files, T Function(String raw) parse) {
    final raw = files[path];
    if (raw == null) {
      throw DomainError(
          'CATALOG_FILE_MISSING', <String, Object?>{'file': path});
    }
    try {
      return parse(raw);
    } on DomainError catch (e) {
      throw DomainError(e.code, <String, Object?>{...e.params, 'file': path});
    }
  }

  static void _unique(Iterable<String> ids) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) {
        throw DomainError('CATALOG_DUPLICATE_ID', <String, Object?>{'id': id});
      }
    }
  }
}
