import 'dart:convert';

import '../catalog/models.dart';
import '../catalog/ruby_text.dart';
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
              'politeForm',
            }),
            ids),
    ]);
  }

  /// Lessons moved to version 2 when they became step-by-step lessons; words
  /// and kanji stay on version 1.
  static const int lessonSchemaVersion = 2;

  /// Reading stories moved to version 3 for ruby markup, scenes, shared vocab,
  /// cultural notes, and attribution.
  static const int readingSchemaVersion = 3;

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
    }));
  }

  static final RegExp _vocabId =
      RegExp(r'^ja:(word|particle|name):[a-z0-9_]+$');
  static final RegExp _storyImagePath =
      RegExp(r'^assets/images/stories/[a-z0-9_]+\.webp$');
  static final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final RegExp _leadingPunct = RegExp(r'^[「『（]+');
  static final RegExp _trailingPunct = RegExp(r'[」』）、。！？]+$');

  static List<StoryVocabEntry> parseReadingVocab(String raw) {
    final doc = _Obj(
      _decode(raw),
      'root',
      const <String>{'schemaVersion', 'entries'},
    );
    _checkVersion(doc);
    final ids = <String>{};
    return List<StoryVocabEntry>.unmodifiable(<StoryVocabEntry>[
      for (final (i, item) in doc.list('entries').indexed)
        _vocabEntry(
          _Obj(item, 'entries[$i]', const <String>{
            'id',
            'kind',
            'surface',
            'kana',
            'romaji',
            'translations',
            'descriptions',
            'audio',
            'forms',
          }),
          ids,
        ),
    ]);
  }

  static StoryVocabEntry _vocabEntry(_Obj o, Set<String> ids) {
    final id = o.unique('id', ids);
    if (!_vocabId.hasMatch(id)) o.fail('id');
    final kind = switch (o.raw['kind']) {
      'word' => StoryVocabKind.word,
      'particle' => StoryVocabKind.particle,
      'properNoun' => StoryVocabKind.properNoun,
      _ => o.fail('kind'),
    };
    final surface = o.string('surface');
    final kana = o.string('kana');
    if (!_kana.hasMatch(kana)) o.fail('kana');
    final romaji = o.string('romaji');
    final audio = _audio(o, 'audio', optional: true);
    final forms =
        o.raw['forms'] == null ? const <String>[] : _texts(o, 'forms');
    return StoryVocabEntry(
      id: id,
      kind: kind,
      surface: surface,
      kana: kana,
      romaji: romaji,
      translations: o.localized('translations'),
      descriptions:
          o.raw['descriptions'] == null ? null : o.localized('descriptions'),
      audio: audio,
      forms: List<String>.unmodifiable(forms),
    );
  }

  static ReadingDictionary parseReadingDictionary(
    String raw, {
    required Map<String, StoryVocabEntry> vocabById,
    required Map<String, StoryVocabEntry> vocabBySurface,
  }) {
    final doc = _Obj(
      _decode(raw),
      'root',
      const <String>{
        'schemaVersion',
        'particleRoles',
        'clips',
        'kanji',
        'examples',
      },
    );
    _checkVersion(doc);

    final rawRoles = doc.raw['particleRoles'];
    if (rawRoles is! Map<String, Object?>) doc.fail('particleRoles');
    final particleRoles = <String, Map<String, String>>{};
    for (final entry in rawRoles.entries) {
      if (entry.key.trim().isEmpty) doc.fail('particleRoles');
      final roleObj = _Obj(
        <String, Object?>{'label': entry.value},
        'particleRoles.${entry.key}',
        const <String>{'label'},
      );
      particleRoles[entry.key] = roleObj.localized('label');
    }

    final rawClips = doc.raw['clips'];
    if (rawClips is! Map<String, Object?>) doc.fail('clips');
    final clips = <String, String>{};
    for (final entry in rawClips.entries) {
      final val = entry.value;
      if (entry.key.trim().isEmpty ||
          val is! String ||
          !_audioId.hasMatch(val)) {
        doc.fail('clips.${entry.key}');
      }
      clips[entry.key] = val;
    }

    final kanjiBySymbol = <String, KanjiDictionaryEntry>{};
    final seenSymbols = <String>{};
    for (final (i, item) in doc.list('kanji').indexed) {
      final ko = _Obj(item, 'kanji[$i]', const <String>{
        'symbol',
        'meanings',
        'radical',
        'radicalMeaning',
        'parts',
        'on',
        'kun',
      });
      final symbol = ko.unique('symbol', seenSymbols);
      if (symbol.runes.length != 1 ||
          !RubyText.isKanjiRune(symbol.runes.first)) {
        ko.fail('symbol');
      }
      final parts = _stringsAllowEmpty(ko, 'parts');
      final on = _stringsAllowEmpty(ko, 'on');
      final kun = _stringsAllowEmpty(ko, 'kun');
      kanjiBySymbol[symbol] = KanjiDictionaryEntry(
        symbol: symbol,
        meanings: ko.localized('meanings'),
        radical: ko.string('radical'),
        radicalMeaning: ko.localized('radicalMeaning'),
        parts: parts,
        onReadings: on,
        kunReadings: kun,
      );
    }

    final examples = <GrammarExample>[
      for (final (i, item) in doc.list('examples').indexed)
        _storyLine(
          _Obj(
            item,
            'examples[$i]',
            const <String>{'text', 'audio', 'translations', 'vocab'},
          ),
          vocabById: vocabById,
          vocabBySurface: vocabBySurface,
        ),
    ];

    return ReadingDictionary(
      particleRoles: particleRoles,
      clips: clips,
      kanjiBySymbol: kanjiBySymbol,
      examples: examples,
    );
  }

  static List<String> _stringsAllowEmpty(_Obj o, String key) {
    final list = o.list(key);
    return List<String>.unmodifiable(<String>[
      for (final (i, item) in list.indexed)
        if (item is String && item.trim().isNotEmpty)
          item
        else
          o.fail('$key[$i]'),
    ]);
  }

  static GrammarLesson parseReading(
    String raw, {
    required Map<String, StoryVocabEntry> vocabById,
    required Map<String, StoryVocabEntry> vocabBySurface,
  }) {
    final doc = _Obj(
      _decode(raw),
      'root',
      const <String>{'schemaVersion', 'reading'},
    );
    _checkVersion(doc, readingSchemaVersion);
    final o = _Obj(doc.raw['reading'], 'reading', const <String>{
      'id',
      'language',
      'level',
      'readingLevel',
      'order',
      'minutes',
      'titles',
      'summary',
      'nativeTitle',
      'readingAge',
      'guide',
      'after',
      'beforeReading',
      'scenes',
      'exercises',
      'notes',
      'attribution',
    });

    final id = o.string('id');
    if (!id.startsWith('ja:reading:')) o.fail('id');
    final readingLevel = o.integer('readingLevel');
    if (readingLevel < 1) o.fail('readingLevel');
    final order = o.integer('order');
    if (order < 1) o.fail('order');
    final minutes = o.integer('minutes');
    if (minutes < 1) o.fail('minutes');

    final afterRaw = o.raw['after'];
    final StudyStageKind? after;
    if (afterRaw == null) {
      after = null;
    } else if (afterRaw is String) {
      after =
          StudyStageKind.values.where((s) => s.name == afterRaw).firstOrNull ??
              o.fail('after');
    } else {
      o.fail('after');
    }

    final beforeReading = <String>[];
    if (o.raw['beforeReading'] != null) {
      for (final (i, item) in o.list('beforeReading').indexed) {
        if (item is! String) o.fail('beforeReading[$i]');
        final entry = vocabById[item];
        if (entry == null || !entry.isSaveable) o.fail('beforeReading[$i]');
        beforeReading.add(item);
      }
    }

    final rawScenes = o.list('scenes');
    if (rawScenes.isEmpty) o.fail('scenes');
    final scenes = <StoryScene>[];
    final allExamples = <GrammarExample>[];
    for (final (si, item) in rawScenes.indexed) {
      final sceneObj = _Obj(
        item,
        'reading.scenes[$si]',
        const <String>{'image', 'alt', 'lines'},
      );
      final imageRaw = sceneObj.raw['image'];
      final String? image;
      final Map<String, String>? alt;
      if (imageRaw == null) {
        if (sceneObj.raw['alt'] != null) sceneObj.fail('alt');
        image = null;
        alt = null;
      } else {
        image = sceneObj.string('image');
        if (!_storyImagePath.hasMatch(image)) sceneObj.fail('image');
        alt = sceneObj.localized('alt');
      }

      final rawLines = sceneObj.list('lines');
      if (rawLines.isEmpty) sceneObj.fail('lines');
      final lines = <GrammarExample>[
        for (final (li, lineRaw) in rawLines.indexed)
          _storyLine(
            _Obj(
              lineRaw,
              'reading.scenes[$si].lines[$li]',
              const <String>{'text', 'audio', 'translations', 'vocab'},
            ),
            vocabById: vocabById,
            vocabBySurface: vocabBySurface,
          ),
      ];
      scenes.add(StoryScene(
        image: image,
        alt: alt,
        lines: List<GrammarExample>.unmodifiable(lines),
      ));
      allExamples.addAll(lines);
    }

    final exerciseIds = <String>{};
    final exercises = <LessonExercise>[
      for (final (i, item) in o.list('exercises').indexed)
        _exercise(item, 'reading.exercises[$i]', exerciseIds),
    ];
    if (exercises.isEmpty) o.fail('exercises');

    final notes = <CulturalNote>[];
    if (o.raw['notes'] != null) {
      for (final (i, item) in o.list('notes').indexed) {
        notes.add(_culturalNote(_Obj(
          item,
          'reading.notes[$i]',
          const <String>{
            'title',
            'body',
            'sourceUrl',
            'sourceLabel',
            'accessedOn',
          },
        )));
      }
    }

    final attrObj = _Obj(
      o.raw['attribution'],
      'reading.attribution',
      const <String>{'source', 'sourceUrl', 'license'},
    );
    final sourceUrlRaw = attrObj.raw['sourceUrl'];
    if (sourceUrlRaw != null &&
        (sourceUrlRaw is! String || !sourceUrlRaw.startsWith('https://'))) {
      attrObj.fail('sourceUrl');
    }
    const sections = {'prompt', 'appeal', 'lesson', 'fact'};
    final guide = o.raw['guide'] == null
        ? null
        : _Obj(o.raw['guide'], 'reading.guide', sections);
    final attribution = StoryAttribution(
      source: attrObj.string('source'),
      sourceUrl: sourceUrlRaw as String?,
      license: attrObj.string('license'),
    );

    return GrammarLesson(
      id: id,
      language: o.string('language'),
      kind: LessonKind.reading,
      level: o.string('level'),
      order: order,
      titles: o.localized('titles'),
      steps: const <LessonStep>[],
      examples: List<GrammarExample>.unmodifiable(allExamples),
      exercises: List<LessonExercise>.unmodifiable(exercises),
      after: after,
      readingLevel: readingLevel,
      minutes: minutes,
      summary: o.localized('summary'),
      guide: Map.unmodifiable({
        if (guide != null)
          for (final key in sections) key: guide.localized(key)
      }),
      nativeTitle:
          o.raw['nativeTitle'] == null ? null : o.string('nativeTitle'),
      readingAge:
          o.raw['readingAge'] == null ? null : o.localized('readingAge'),
      beforeReading: List<String>.unmodifiable(beforeReading),
      scenes: List<StoryScene>.unmodifiable(scenes),
      notes: List<CulturalNote>.unmodifiable(notes),
      attribution: attribution,
    );
  }

  static GrammarExample _storyLine(
    _Obj o, {
    required Map<String, StoryVocabEntry> vocabById,
    required Map<String, StoryVocabEntry> vocabBySurface,
  }) {
    final text = o.string('text');
    final audio = _audio(o, 'audio')!;
    final translations = o.localized('translations');

    final overrides = <String, String>{};
    if (o.raw['vocab'] != null) {
      final rawMap = o.raw['vocab'];
      if (rawMap is! Map<String, Object?>) o.fail('vocab');
      for (final entry in rawMap.entries) {
        if (entry.value is! String || !vocabById.containsKey(entry.value)) {
          o.fail('vocab.${entry.key}');
        }
        overrides[entry.key] = entry.value! as String;
      }
    }

    final chunks = text.trim().split(RegExp(r'\s+'));
    final tokens = <GrammarToken>[];
    final sentenceParts = <String>[];

    for (final (ti, rawChunk) in chunks.indexed) {
      final lead = _leadingPunct.firstMatch(rawChunk)?.group(0) ?? '';
      final withoutLead = rawChunk.substring(lead.length);
      final trail = _trailingPunct.firstMatch(withoutLead)?.group(0) ?? '';
      final core = withoutLead.substring(0, withoutLead.length - trail.length);
      if (core.isEmpty) o.fail('text');

      final parsed = RubyText.parse(
        core,
        strict: true,
        fieldPath: '${o.path}.text[$ti]',
      );

      final overrideId = overrides['$ti'] ?? overrides[parsed.plain];
      final entry = overrideId != null
          ? vocabById[overrideId]
          : (vocabBySurface[parsed.plain] ?? vocabBySurface[parsed.kana]);
      if (entry == null) {
        throw DomainError(
          'CATALOG_INVALID_FIELD',
          <String, Object?>{'field': '${o.path}.text[$ti]:${parsed.plain}'},
        );
      }

      // Particles keep their spoken kana (は -> わ, を -> お, へ -> え), while
      // inflected words keep the kana of the form written in the sentence.
      final tokenKana =
          entry.kind == StoryVocabKind.particle ? entry.kana : parsed.kana;
      final tokenRomaji = entry.kind == StoryVocabKind.particle ||
              parsed.plain == entry.surface ||
              parsed.kana == entry.kana
          ? entry.romaji
          : RubyText.moraHint(parsed.kana, romaji: true).replaceAll('-', '');

      tokens.add(GrammarToken(
        surface: parsed.plain,
        reading: tokenRomaji,
        kana: tokenKana,
        ruby: parsed.segments,
        gloss: entry.translations,
        wordId: entry.isSaveable ? entry.id : null,
        isParticle: entry.kind == StoryVocabKind.particle,
        isProperNoun: entry.kind == StoryVocabKind.properNoun,
        leadingPunctuation: lead,
        trailingPunctuation: trail,
      ));
      sentenceParts.add('$lead${parsed.plain}$trail');
    }

    return GrammarExample(
      sentence: sentenceParts.join(' '),
      tokens: List<GrammarToken>.unmodifiable(tokens),
      translations: translations,
      audio: audio,
    );
  }

  static CulturalNote _culturalNote(_Obj o) {
    final url = o.string('sourceUrl');
    if (!url.startsWith('https://')) o.fail('sourceUrl');
    final accessedOn = o.string('accessedOn');
    if (!_isoDate.hasMatch(accessedOn)) o.fail('accessedOn');
    return CulturalNote(
      title: o.localized('title'),
      body: o.localized('body'),
      sourceUrl: url,
      sourceLabel: o.string('sourceLabel'),
      accessedOn: accessedOn,
    );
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
      'readingVocab',
      'readingDictionary',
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
    String? optionalPath(String key) {
      final rawPath = doc.raw[key];
      if (rawPath == null) return null;
      if (rawPath is String &&
          _catalogPath.hasMatch(rawPath) &&
          seen.add(rawPath)) {
        return rawPath;
      }
      doc.fail(key);
    }

    final readingVocab = optionalPath('readingVocab');
    final readingDictionary = optionalPath('readingDictionary');
    return StudyContentIndex(
        words: paths('words'),
        grammar: paths('grammar'),
        writing: paths('writing'),
        // Optional, so an index written before readings existed still loads.
        reading:
            doc.raw['reading'] == null ? const <String>[] : paths('reading'),
        readingVocab: readingVocab,
        readingDictionary: readingDictionary,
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
      politeForm: _politeForm(o),
    );
  }

  static String? _politeForm(_Obj o) {
    if (o.raw['politeForm'] == null) return null;
    final form = o.string('politeForm');
    if (!_kana.hasMatch(form) || !form.endsWith('ます')) {
      o.fail('politeForm');
    }
    return form;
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
    final steps = <LessonStep>[
      for (final (i, item) in o.list('steps').indexed)
        _step(_Obj(
            item, '${o.path}.steps[$i]', const <String>{'body', 'pattern'})),
    ];
    if (steps.isEmpty) o.fail('steps');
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
    this.readingVocab,
    this.readingDictionary,
    required this.kanji,
  });

  final List<String> words;
  final List<String> grammar;
  final List<String> writing;
  final List<String> reading;
  final String? readingVocab;
  final String? readingDictionary;
  final List<String> kanji;

  List<String> get files => <String>[
        ...words,
        ...grammar,
        ...writing,
        if (readingVocab != null) readingVocab!,
        if (readingDictionary != null) readingDictionary!,
        ...reading,
        ...kanji,
      ];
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
