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
    this.readingVocab = const <String, StoryVocabEntry>{},
    this.readingDictionary = const ReadingDictionary.empty(),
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
    final explicitVocab = index.readingVocab == null
        ? const <StoryVocabEntry>[]
        : _inFile(
            index.readingVocab!,
            files,
            StudyContentCodec.parseReadingVocab,
          );
    final (vocabById, vocabBySurface) = _buildVocabMaps(words, explicitVocab);
    final readingDictionary = index.readingDictionary == null
        ? const ReadingDictionary.empty()
        : _inFile(
            index.readingDictionary!,
            files,
            (raw) => StudyContentCodec.parseReadingDictionary(
              raw,
              vocabById: vocabById,
              vocabBySurface: vocabBySurface,
            ),
          );
    final readings = <GrammarLesson>[
      for (final path in index.reading)
        _inFile(
          path,
          files,
          (raw) => StudyContentCodec.parseReading(
            raw,
            vocabById: vocabById,
            vocabBySurface: vocabBySurface,
          ),
        ),
    ]..sort((a, b) {
        final byLevel = (a.readingLevel ?? 1).compareTo(b.readingLevel ?? 1);
        return byLevel != 0 ? byLevel : a.order.compareTo(b.order);
      });
    final kanji = <StudyItem>[
      for (final path in index.kanji)
        ..._inFile(path, files, StudyContentCodec.parseKanji),
    ];

    _unique(words.map((w) => w.id));
    final all = <GrammarLesson>[...lessons, ...writing, ...readings];
    _unique(all.map((l) => l.id));
    _unique(lessons.map((l) => 'order ${l.order}'));
    _unique(writing.map((l) => 'writing order ${l.order}'));
    _unique(readings
        .where((l) => l.after != null)
        .map((l) => 'reading after ${l.after!.name}'));
    _unique(all.expand((l) => l.exercises).map((e) => e.srsItemId));
    _unique(kanji.map((k) => k.id));

    final enrichedVocab = _attachStoryExamples(vocabById, readings);
    return StudyContent(
      words: List<WordEntry>.unmodifiable(words),
      lessons: List<GrammarLesson>.unmodifiable(lessons),
      writingLessons: List<GrammarLesson>.unmodifiable(writing),
      readings: List<GrammarLesson>.unmodifiable(readings),
      readingVocab: Map<String, StoryVocabEntry>.unmodifiable(enrichedVocab),
      readingDictionary: readingDictionary,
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

  /// Reading stories in the library; stage-closing ones also carry [after] so
  /// home can suggest them after each stage without locking library access.
  final List<GrammarLesson> readings;

  /// Shared reading vocabulary keyed by canonical ID (`ja:word:...`,
  /// `ja:particle:...`, `ja:name:...`).
  final Map<String, StoryVocabEntry> readingVocab;
  final ReadingDictionary readingDictionary;
  final List<StudyItem> kanji;
  final List<StudyBatch> kanjiBatches;

  /// Looks up a study [WordEntry] across both catalog words and saveable
  /// reading vocabulary.
  WordEntry? wordById(String id) {
    for (final w in words) {
      if (w.id == id) return w;
    }
    final v = readingVocab[id];
    if (v != null && v.isSaveable) return v.toWordEntry();
    return null;
  }

  /// All distinct saveable words (catalog words plus reading-only words).
  List<WordEntry> get allWords {
    final catalogIds = <String>{for (final w in words) w.id};
    return List<WordEntry>.unmodifiable(<WordEntry>[
      ...words,
      for (final v in readingVocab.values)
        if (v.isSaveable && !catalogIds.contains(v.id)) v.toWordEntry(),
    ]);
  }

  static (Map<String, StoryVocabEntry>, Map<String, StoryVocabEntry>)
      _buildVocabMaps(
    List<WordEntry> words,
    List<StoryVocabEntry> explicit,
  ) {
    final byId = <String, StoryVocabEntry>{};
    final bySurface = <String, StoryVocabEntry>{};

    for (final w in words) {
      final entry = StoryVocabEntry(
        id: w.id,
        kind: StoryVocabKind.word,
        surface: w.text,
        kana: w.text,
        romaji: w.reading,
        translations: w.translations,
        audio: w.id.startsWith('ja:word:') ? w.id.substring(8) : null,
        example: w.example,
      );
      byId[entry.id] = entry;
      bySurface.putIfAbsent(entry.surface, () => entry);
    }

    for (final entry in explicit) {
      final existing = byId[entry.id];
      final merged = existing == null
          ? entry
          : StoryVocabEntry(
              id: entry.id,
              kind: entry.kind,
              surface: entry.surface,
              kana: entry.kana,
              romaji: entry.romaji,
              translations: entry.translations,
              audio: entry.audio ?? existing.audio,
              forms: entry.forms,
              example: entry.example ?? existing.example,
            );
      byId[merged.id] = merged;
      bySurface[merged.surface] = merged;
      bySurface.putIfAbsent(merged.kana, () => merged);
      for (final form in merged.forms) {
        bySurface[form] = merged;
      }
    }
    return (byId, bySurface);
  }

  static Map<String, StoryVocabEntry> _attachStoryExamples(
    Map<String, StoryVocabEntry> vocabById,
    List<GrammarLesson> readings,
  ) {
    final firstContext = <String, WordExample>{};
    for (final r in readings) {
      for (final line in r.examples) {
        for (final token in line.tokens) {
          final id = token.wordId;
          if (id == null || firstContext.containsKey(id)) continue;
          firstContext[id] = line.asWordExample();
        }
      }
    }
    return <String, StoryVocabEntry>{
      for (final e in vocabById.entries)
        e.key: e.value.example != null || !firstContext.containsKey(e.key)
            ? e.value
            : StoryVocabEntry(
                id: e.value.id,
                kind: e.value.kind,
                surface: e.value.surface,
                kana: e.value.kana,
                romaji: e.value.romaji,
                translations: e.value.translations,
                audio: e.value.audio,
                descriptions: e.value.descriptions,
                forms: e.value.forms,
                example: firstContext[e.key],
              ),
    };
  }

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
