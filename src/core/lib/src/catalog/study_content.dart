import '../contracts/study_content_codec.dart';
import '../errors/domain_error.dart';
import 'models.dart';

/// The words and grammar lessons shipped with the app as JSON
/// (assets/catalog), loaded once at startup. Callers read the files, so the
/// same code serves the Flutter asset bundle and plain disk reads.
class StudyContent {
  const StudyContent({
    required this.words,
    required this.lessons,
    this.writingLessons = const <GrammarLesson>[],
    this.readings = const <GrammarLesson>[],
    this.kanji = const <StudyItem>[],
    this.kanjiBatches = const <StudyBatch>[],
  });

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
    final lessons = _lessons(index.grammar, files, LessonKind.grammar);
    final writing = _lessons(index.writing, files, LessonKind.writing);
    final readings = _lessons(index.reading, files, LessonKind.reading);
    final kanji = <StudyItem>[
      for (final path in index.kanji)
        ..._inFile(path, files, StudyContentCodec.parseKanji),
    ];

    _unique(words.map((w) => w.id));
    final all = <GrammarLesson>[...lessons, ...writing, ...readings];
    _unique(all.map((l) => l.id));
    _unique(lessons.map((l) => 'order ${l.order}'));
    _unique(writing.map((l) => 'writing order ${l.order}'));
    _unique(readings.map((l) => 'reading after ${l.after!.name}'));
    _unique(all.expand((l) => l.exercises).map((e) => e.srsItemId));
    _unique(kanji.map((k) => k.id));
    return StudyContent(
      words: List<WordEntry>.unmodifiable(words),
      lessons: List<GrammarLesson>.unmodifiable(lessons),
      writingLessons: List<GrammarLesson>.unmodifiable(writing),
      readings: List<GrammarLesson>.unmodifiable(
          readings..sort((a, b) => a.after!.index.compareTo(b.after!.index))),
      kanji: List<StudyItem>.unmodifiable(kanji),
      kanjiBatches: List<StudyBatch>.unmodifiable(_batchesOf(kanji)),
    );
  }

  static const String catalogDir = 'assets/catalog';
  static const String indexAsset = '$catalogDir/index.json';

  final List<WordEntry> words;
  final List<GrammarLesson> lessons;

  /// How the script works (the three scripts, dakuten, yoon...), each placed
  /// right before the batch or lesson that needs it.
  final List<GrammarLesson> writingLessons;

  /// A short text at the end of each stage of the path, read for its own
  /// sake: it stays out of the daily goal and the review.
  final List<GrammarLesson> readings;
  final List<StudyItem> kanji;
  final List<StudyBatch> kanjiBatches;

  /// Kanji batches go after every kana batch: the next batch to study is the
  /// first one not completed, so kanji open only once the kana are done.
  StudyCatalog extendCatalog(StudyCatalog kana) => StudyCatalog(
        items: <StudyItem>[...kana.items, ...kanji],
        batches: <StudyBatch>[...kana.batches, ...kanjiBatches],
        confusablePairs: kana.confusablePairs,
      );

  static List<StudyBatch> _batchesOf(List<StudyItem> items) {
    final grouped = <String, List<StudyItem>>{};
    for (final item in items) {
      (grouped[item.groupId] ??= <StudyItem>[]).add(item);
    }
    return <StudyBatch>[
      for (final (i, entry) in grouped.entries.indexed)
        StudyBatch(
          id: entry.key,
          language: 'ja',
          script: 'kanji',
          category: entry.value.first.category,
          order: i + 1,
          itemIds: entry.value.map((k) => k.id).toList(),
          titles: <String, String>{
            'en': 'Kanji, set ${i + 1}',
            'pt-BR': 'Kanji, grupo ${i + 1}',
            'es': 'Kanji, grupo ${i + 1}',
          },
        ),
    ];
  }

  static List<GrammarLesson> _lessons(
      List<String> paths, Map<String, String> files, LessonKind kind) {
    return <GrammarLesson>[
      for (final path in paths)
        _inFile(path, files, (raw) {
          final lesson = StudyContentCodec.parseGrammarLesson(raw);
          if (lesson.kind != kind) {
            throw const DomainError('CATALOG_INVALID_FIELD',
                <String, Object?>{'field': 'lesson.kind'});
          }
          return lesson;
        }),
    ]..sort((a, b) => a.order.compareTo(b.order));
  }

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
