import 'dart:convert';

import '../catalog/models.dart';
import '../errors/domain_error.dart';

/// Reads the study content shipped as JSON (words, grammar). The files are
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
            }),
            ids),
    ]);
  }

  static List<GrammarLesson> parseGrammar(String raw) {
    final doc =
        _Obj(_decode(raw), 'root', const <String>{'schemaVersion', 'lessons'});
    _checkVersion(doc);
    final ids = <String>{};
    final orders = <int>{};
    final drillIds = <String>{};
    return List<GrammarLesson>.unmodifiable(<GrammarLesson>[
      for (final (i, item) in doc.list('lessons').indexed)
        _lesson(
            _Obj(item, 'lessons[$i]', const <String>{
              'id',
              'language',
              'level',
              'order',
              'titles',
              'explanations',
              'examples',
              'drills',
            }),
            ids,
            orders,
            drillIds),
    ]);
  }

  static Object? _decode(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      throw const DomainError('CATALOG_INVALID_JSON');
    }
  }

  static void _checkVersion(_Obj doc) {
    final version = doc.raw['schemaVersion'];
    if (version is! int) {
      throw const DomainError(
          'CATALOG_INVALID_FIELD', <String, Object?>{'field': 'schemaVersion'});
    }
    if (version != schemaVersion) {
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
    );
  }

  static GrammarLesson _lesson(
      _Obj o, Set<String> ids, Set<int> orders, Set<String> drillIds) {
    final order = o.integer('order');
    if (!orders.add(order)) o.fail('order');
    return GrammarLesson(
      id: o.unique('id', ids),
      language: o.string('language'),
      level: o.string('level'),
      order: order,
      titles: o.localized('titles'),
      explanations: o.localized('explanations'),
      examples: <GrammarExample>[
        for (final (i, item) in o.list('examples').indexed)
          _example(_Obj(item, '${o.path}.examples[$i]',
              const <String>{'sentence', 'tokens', 'translations'})),
      ],
      drills: <GrammarDrill>[
        for (final (i, item) in o.list('drills').indexed)
          _drill(
              _Obj(item, '${o.path}.drills[$i]', const <String>{
                'srsItemId',
                'prompt',
                'options',
                'correctOption',
              }),
              drillIds),
      ],
    );
  }

  static GrammarExample _example(_Obj o) => GrammarExample(
        sentence: o.string('sentence'),
        tokens: <GrammarToken>[
          for (final (i, item) in o.list('tokens').indexed)
            _token(_Obj(item, '${o.path}.tokens[$i]',
                const <String>{'surface', 'gloss'})),
        ],
        translations: o.localized('translations'),
      );

  static GrammarToken _token(_Obj o) =>
      GrammarToken(surface: o.string('surface'), gloss: o.localized('gloss'));

  static GrammarDrill _drill(_Obj o, Set<String> drillIds) {
    final options = <String>[
      for (final (i, opt) in o.list('options').indexed)
        if (opt is String && opt.trim().isNotEmpty)
          opt
        else
          o.fail('options[$i]'),
    ];
    final correct = o.string('correctOption');
    if (!options.contains(correct)) o.fail('correctOption');
    return GrammarDrill(
      srsItemId: o.unique('srsItemId', drillIds),
      prompt: o.localized('prompt'),
      options: List<String>.unmodifiable(options),
      correctOption: correct,
    );
  }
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
