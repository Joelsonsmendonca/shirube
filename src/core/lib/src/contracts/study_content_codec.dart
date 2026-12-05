import 'dart:convert';

import '../catalog/models.dart';
import '../catalog/study_path.dart';
import '../errors/domain_error.dart';

/// Reads the study content shipped as JSON: an index plus one file per word
/// category and per grammar lesson. The files are
/// edited by hand and by contributors, so every level rejects unknown or
/// malformed fields instead of guessing: a typo must fail the test suite,
/// never reach a learner as a blank card.
class StudyContentCodec {
  static const int schemaVersion = 1;
  static const String fallbackLocale = 'en';

  static List<WordEntry> parseWords(String raw) {
    final doc =
        _Obj(_decode(raw), 'root', const <String>{'schemaVersion', 'words'});
    _checkVersion(doc);
    final ids = <String>{};
    return List<WordEntry>.unmodifiable(<WordEntry>[
      for (final (i, item) in doc.list('words').indexed)
        _word(
            _Obj(item, 'words[$i]', const <String>{
              'id',
              'language',
              'script',
              'text',
              'reading',
              'translations',
              'example',
            }),
            ids),
    ]);
  }

  /// Lessons moved to version 2 when they became step-by-step lessons; words
  /// and kanji stay on version 1.
  static const int lessonSchemaVersion = 2;

  static GrammarLesson parseGrammarLesson(String raw) {
    final doc =
        _Obj(_decode(raw), 'root', const <String>{'schemaVersion', 'lesson'});
    _checkVersion(doc, lessonSchemaVersion);
    return _lesson(_Obj(doc.raw['lesson'], 'lesson', const <String>{
      'id',
      'language',
      'kind',
      'level',
      'order',
      'titles',
      'steps',
      'examples',
      'exercises',
      'before',
      'teaches',
      'after',
    }));
  }

  static final RegExp _hiragana = RegExp(r'^[\u3041-\u3096]+$');
  static final RegExp _katakana = RegExp(r'^[\u30A1-\u30FA\u30FC]+$');
  static final RegExp _kun = RegExp(r'^[\u3041-\u3096]+(\.[\u3041-\u3096]+)?$');
  static final RegExp _kana = RegExp(r'^[\u3041-\u3096\u30A1-\u30FA\u30FC]+$');
  static final RegExp _level = RegExp(r'^[a-z0-9_]+$');
  static const int kanjiBatchSize = 5;

  /// One file holds one level (such as grade1); its kanji are studied in
  /// file order, five per batch, like the kana.
  static List<StudyItem> parseKanji(String raw) {
    final doc = _Obj(_decode(raw), 'root',
        const <String>{'schemaVersion', 'level', 'kanji'});
    _checkVersion(doc);
    final level = doc.string('level');
    if (!_level.hasMatch(level)) doc.fail('level');
    final symbols = <String>{};
    return List<StudyItem>.unmodifiable(<StudyItem>[
      for (final (i, item) in doc.list('kanji').indexed)
        _kanji(
            _Obj(item, 'kanji[$i]', const <String>{
              'symbol',
              'reading',
              'on',
              'kun',
              'meanings',
              'mnemonics',
              'example',
            }),
            level,
            'ja:kanji:${level}_${(i ~/ kanjiBatchSize + 1).toString().padLeft(2, '0')}',
            symbols),
    ]);
  }

  static StudyItem _kanji(
      _Obj o, String level, String batchId, Set<String> symbols) {
    final symbol = o.unique('symbol', symbols);
    final runes = symbol.runes.toList();
    if (runes.length != 1 || runes.single < 0x4E00 || runes.single > 0x9FFF) {
      o.fail('symbol');
    }
    final reading = o.string('reading');
    if (!_hiragana.hasMatch(reading)) o.fail('reading');
    List<String> readings(String key, RegExp shape) => <String>[
          for (final (i, r) in o.list(key).indexed)
            if (r is String && shape.hasMatch(r)) r else o.fail('$key[$i]'),
        ];
    final on = readings('on', _katakana);
    final kun = readings('kun', _kun);
    if (on.isEmpty && kun.isEmpty) o.fail('on');
    final ex = _Obj(o.raw['example'], '${o.path}.example',
        const <String>{'written', 'kana', 'meanings'});
    final written = ex.string('written');
    if (!written.contains(symbol)) ex.fail('written');
    final kana = ex.string('kana');
    if (!_kana.hasMatch(kana)) ex.fail('kana');
    final hex = runes.single.toRadixString(16);
    return StudyItem(
      id: 'ja:kanji:$hex',
      language: 'ja',
      script: 'kanji',
      category: level,
      symbol: symbol,
      reading: reading,
      groupId: batchId,
      kanjiVgFile: '${hex.padLeft(5, '0')}.svg',
      meanings: o.localized('meanings'),
      mnemonics: o.localized('mnemonics'),
      onReadings: on,
      kunReadings: kun,
      example: KanjiExample(
          written: written, kana: kana, meanings: ex.localized('meanings')),
    );
  }

  static final RegExp _catalogPath =
      RegExp(r'^[a-z0-9_-]+(/[a-z0-9_-]+)*\.json$');

  /// Paths are relative to the catalog folder and limited to lowercase
  /// segments, so an index can never point outside it.
  static StudyContentIndex parseIndex(String raw) {
    final doc = _Obj(_decode(raw), 'root', const <String>{
      'schemaVersion',
      'words',
      'grammar',
      'writing',
      'reading',
      'kanji'
    });
    _checkVersion(doc);
    final seen = <String>{};
    List<String> paths(String key) => List<String>.unmodifiable(<String>[
          for (final (i, path) in doc.list(key).indexed)
            if (path is String && _catalogPath.hasMatch(path) && seen.add(path))
              path
            else
              doc.fail('$key[$i]'),
        ]);
    return StudyContentIndex(
        words: paths('words'),
        grammar: paths('grammar'),
        writing: paths('writing'),
        // Optional, so an index written before readings existed still loads.
        reading:
            doc.raw['reading'] == null ? const <String>[] : paths('reading'),
        kanji: paths('kanji'));
  }

  static Object? _decode(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      throw const DomainError('CATALOG_INVALID_JSON');
    }
  }

  static void _checkVersion(_Obj doc, [int expected = schemaVersion]) {
    final version = doc.raw['schemaVersion'];
    if (version is! int) {
      throw const DomainError(
          'CATALOG_INVALID_FIELD', <String, Object?>{'field': 'schemaVersion'});
    }
    if (version != expected) {
      throw DomainError(
          'CATALOG_UNSUPPORTED_VERSION', <String, Object?>{'version': version});
    }
  }

  static WordEntry _word(_Obj o, Set<String> ids) {
    final id = o.unique('id', ids);
    return WordEntry(
      id: id,
      language: o.string('language'),
      script: o.string('script'),
      text: o.string('text'),
      reading: o.string('reading'),
      translations: o.localized('translations'),
      example: o.raw['example'] == null
          ? null
          : _wordExample(_Obj(o.raw['example'], '${o.path}.example',
              const <String>{'sentence', 'reading', 'translations', 'audio'})),
    );
  }

  static WordExample _wordExample(_Obj o) => WordExample(
        sentence: o.string('sentence'),
        reading: o.string('reading'),
        translations: o.localized('translations'),
        audio: _audio(o, 'audio')!,
      );

  static final RegExp _audioId = RegExp(r'^[a-z0-9_]+$');

  /// A screen holds one idea; more than three sentences stops fitting a phone
  /// without scrolling.
  static const int maxStepSentences = 3;
  static final RegExp _sentenceEnd = RegExp(r'[.!?](\s|$)|[。！？]');

  static GrammarLesson _lesson(_Obj o) {
    final kind = switch (o.raw['kind']) {
      'grammar' => LessonKind.grammar,
      'writing' => LessonKind.writing,
      'reading' => LessonKind.reading,
      _ => o.fail('kind'),
    };
    final before = o.raw['before'];
    if (kind == LessonKind.writing
        ? before is! String || before.trim().isEmpty
        : before != null) {
      o.fail('before');
    }
    if (kind != LessonKind.writing && o.raw['teaches'] != null) {
      o.fail('teaches');
    }
    final teaches =
        o.raw['teaches'] == null ? const <String>[] : _texts(o, 'teaches');
    final after = switch ((kind, o.raw['after'])) {
      (LessonKind.reading, final String name) =>
        StudyStageKind.values.where((s) => s.name == name).firstOrNull ??
            o.fail('after'),
      (LessonKind.reading, _) => o.fail('after'),
      (_, null) => null,
      _ => o.fail('after'),
    };
    final steps = <LessonStep>[
      for (final (i, item) in o.list('steps').indexed)
        _step(_Obj(
            item, '${o.path}.steps[$i]', const <String>{'body', 'pattern'})),
    ];
    if (steps.isEmpty && kind != LessonKind.reading) o.fail('steps');
    final exerciseIds = <String>{};
    final exercises = <LessonExercise>[
      for (final (i, item) in o.list('exercises').indexed)
        _exercise(item, '${o.path}.exercises[$i]', exerciseIds),
    ];
    if (exercises.isEmpty) o.fail('exercises');
    return GrammarLesson(
      id: o.string('id'),
      language: o.string('language'),
      kind: kind,
      level: o.string('level'),
      order: o.integer('order'),
      titles: o.localized('titles'),
      steps: List<LessonStep>.unmodifiable(steps),
      examples: List<GrammarExample>.unmodifiable(<GrammarExample>[
        for (final (i, item) in o.list('examples').indexed)
          _example(_Obj(item, '${o.path}.examples[$i]',
              const <String>{'sentence', 'audio', 'tokens', 'translations'})),
      ]),
      exercises: List<LessonExercise>.unmodifiable(exercises),
      before: before as String?,
      teaches: List<String>.unmodifiable(teaches),
      after: after,
    );
  }

  static LessonStep _step(_Obj o) {
    final body = o.localized('body');
    for (final entry in body.entries) {
      if (_sentenceEnd.allMatches(entry.value).length > maxStepSentences) {
        o.fail('body.${entry.key}');
      }
    }
    final pattern = o.raw['pattern'];
    if (pattern != null && (pattern is! String || pattern.trim().isEmpty)) {
      o.fail('pattern');
    }
    return LessonStep(body: body, pattern: pattern as String?);
  }

  static GrammarExample _example(_Obj o) => GrammarExample(
        sentence: o.string('sentence'),
        audio: _audio(o, 'audio')!,
        tokens: <GrammarToken>[
          for (final (i, item) in o.list('tokens').indexed)
            _token(_Obj(item, '${o.path}.tokens[$i]',
                const <String>{'surface', 'reading', 'gloss'})),
        ],
        translations: o.localized('translations'),
      );

  static String? _audio(_Obj o, String key, {bool optional = false}) {
    if (optional && o.raw[key] == null) return null;
    final id = o.string(key);
    if (!_audioId.hasMatch(id)) o.fail(key);
    return id;
  }

  static GrammarToken _token(_Obj o) => GrammarToken(
        surface: o.string('surface'),
        reading: o.raw['reading'] == null ? null : o.string('reading'),
        gloss: o.localized('gloss'),
      );

  static List<String> _texts(_Obj o, String key, {bool allowEmpty = false}) {
    final out = <String>[
      for (final (i, v) in o.list(key).indexed)
        if (v is String && v.trim().isNotEmpty) v else o.fail('$key[$i]'),
    ];
    if (!allowEmpty && out.isEmpty) o.fail(key);
    return out;
  }

  static LessonExercise _exercise(Object? raw, String path, Set<String> ids) {
    final type = raw is Map<String, Object?> ? raw['type'] : null;
    switch (type) {
      case 'choose':
        final o = _Obj(raw, path, const <String>{
          'type',
          'srsItemId',
          'prompt',
          'sentence',
          'audio',
          'options',
          'answer',
          'why',
        });
        final options = _texts(o, 'options');
        final answer = o.string('answer');
        if (options.length < 2 || options.toSet().length != options.length) {
          o.fail('options');
        }
        if (!options.contains(answer)) o.fail('answer');
        if (o.raw['sentence'] == null && o.raw['audio'] == null) {
          o.fail('sentence');
        }
        return ChooseExercise(
          srsItemId: o.unique('srsItemId', ids),
          prompt: o.localized('prompt'),
          why: o.raw['why'] == null ? null : o.localized('why'),
          sentence: o.raw['sentence'] == null ? null : o.string('sentence'),
          audio: _audio(o, 'audio', optional: true),
          options: List<String>.unmodifiable(options),
          answer: answer,
        );
      case 'meaning':
        final o = _Obj(raw, path, const <String>{
          'type',
          'srsItemId',
          'prompt',
          'sentence',
          'audio',
          'options',
          'answer',
          'why',
        });
        final options = <Map<String, String>>[
          for (final (i, option) in o.list('options').indexed)
            _Obj(<String, Object?>{'option': option}, '${o.path}.options[$i]',
                const <String>{'option'}).localized('option'),
        ];
        if (options.length < 2) o.fail('options');
        final answer = o.integer('answer');
        if (answer < 0 || answer >= options.length) o.fail('answer');
        return MeaningExercise(
          srsItemId: o.unique('srsItemId', ids),
          prompt: o.localized('prompt'),
          why: o.raw['why'] == null ? null : o.localized('why'),
          sentence: o.string('sentence'),
          audio: _audio(o, 'audio', optional: true),
          options: List<Map<String, String>>.unmodifiable(options),
          answer: answer,
        );
      case 'build':
        final o = _Obj(raw, path, const <String>{
          'type',
          'srsItemId',
          'prompt',
          'blocks',
          'extra',
          'why'
        });
        final blocks = _texts(o, 'blocks');
        final extra = _texts(o, 'extra', allowEmpty: true);
        if (blocks.length < 2) o.fail('blocks');
        // A decoy equal to a real block would make two orders look right.
        if (extra.any(blocks.contains)) o.fail('extra');
        return BuildExercise(
          srsItemId: o.unique('srsItemId', ids),
          prompt: o.localized('prompt'),
          why: o.raw['why'] == null ? null : o.localized('why'),
          blocks: List<String>.unmodifiable(blocks),
          extra: List<String>.unmodifiable(extra),
        );
      default:
        throw DomainError(
            'CATALOG_INVALID_FIELD', <String, Object?>{'field': '$path.type'});
    }
  }
}

class StudyContentIndex {
  const StudyContentIndex({
    required this.words,
    required this.grammar,
    required this.writing,
    this.reading = const <String>[],
    required this.kanji,
  });

  final List<String> words;
  final List<String> grammar;
  final List<String> writing;
  final List<String> reading;
  final List<String> kanji;

  List<String> get files =>
      <String>[...words, ...grammar, ...writing, ...reading, ...kanji];
}

class _Obj {
  _Obj(Object? value, this.path, Set<String> allowed)
      : raw = value is Map<String, Object?>
            ? value
            : throw DomainError(
                'CATALOG_INVALID_FIELD', <String, Object?>{'field': path}) {
    for (final key in raw.keys) {
      if (!allowed.contains(key)) {
        throw DomainError(
            'CATALOG_UNKNOWN_FIELD', <String, Object?>{'field': '$path.$key'});
      }
    }
  }

  final Map<String, Object?> raw;
  final String path;

  Never fail(String key) => throw DomainError(
      'CATALOG_INVALID_FIELD', <String, Object?>{'field': '$path.$key'});

  String string(String key) {
    final v = raw[key];
    if (v is! String || v.trim().isEmpty) fail(key);
    return v;
  }

  int integer(String key) {
    final v = raw[key];
    if (v is! int) fail(key);
    return v;
  }

  String unique(String key, Set<String> seen) {
    final v = string(key);
    if (!seen.add(v)) fail(key);
    return v;
  }

  List<Object?> list(String key) {
    final v = raw[key];
    if (v is! List<Object?>) fail(key);
    return v;
  }

  /// Any BCP-47 locale may appear, but English must, because it is the last
  /// fallback of the locale registry.
  Map<String, String> localized(String key) {
    final v = raw[key];
    if (v is! Map<String, Object?>) fail(key);
    final out = <String, String>{};
    for (final entry in v.entries) {
      final text = entry.value;
      if (entry.key.trim().isEmpty || text is! String || text.trim().isEmpty) {
        fail('$key.${entry.key}');
      }
      out[entry.key] = text;
    }
    if (!out.containsKey(StudyContentCodec.fallbackLocale)) {
      fail('$key.${StudyContentCodec.fallbackLocale}');
    }
    return Map<String, String>.unmodifiable(out);
  }
}
