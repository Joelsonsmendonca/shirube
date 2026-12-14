import 'dart:math' as math;

import 'models.dart';
import 'ruby_text.dart';

enum WordDrillKind { listen, read, build, context }

/// One practice question about a word, recorded on the word's own card.
/// Listening hides the word until it is answered; reading shows it.
class WordDrill {
  const WordDrill._(this.kind, this.exercise);

  static const List<WordDrillKind> _reviewCycle = <WordDrillKind>[
    WordDrillKind.listen,
    WordDrillKind.read,
    WordDrillKind.build,
  ];

  final WordDrillKind kind;
  final LessonExercise exercise;

  static const Set<String> _small = <String>{
    'ゃ', 'ゅ', 'ょ', 'ぁ', 'ぃ', 'ぅ', 'ぇ', 'ぉ', //
    'ャ', 'ュ', 'ョ', 'ァ', 'ィ', 'ゥ', 'ェ', 'ォ',
  };

  /// A small ゃ ゅ ょ belongs to the kana before it, so きょう is two taps.
  static List<String> morae(String text) {
    final out = <String>[];
    for (final glyph in text.runes.map(String.fromCharCode)) {
      if (_small.contains(glyph) && out.isNotEmpty) {
        out[out.length - 1] += glyph;
      } else {
        out.add(glyph);
      }
    }
    return out;
  }

  static List<String> moraeForWord(WordEntry word) => morae(
        RubyText.containsKanji(word.text) && word.kana != null
            ? word.kana!
            : word.text,
      );

  /// [variant] picks the kind in turn (listen, read, build), usually the
  /// number of times the word was practised. [pool] supplies the wrong
  /// meanings and the decoy kana, so it should hold words already open.
  factory WordDrill.forWord(
    WordEntry word, {
    required int variant,
    required List<WordEntry> pool,
    List<WordEntry> fallbackPool = const <WordEntry>[],
  }) {
    final kind = _reviewCycle[variant % _reviewCycle.length];
    return WordDrill.ofKind(
      word,
      kind: kind,
      pool: pool,
      fallbackPool: fallbackPool,
      seed: variant,
    );
  }

  /// Builds a specific drill kind for [word], gracefully falling back to
  /// [WordDrillKind.read] if a one-kana word cannot be built or has no
  /// matching example sentence for a context fill-in-the-blank.
  factory WordDrill.ofKind(
    WordEntry word, {
    required WordDrillKind kind,
    required List<WordEntry> pool,
    List<WordEntry> fallbackPool = const <WordEntry>[],
    int seed = 0,
  }) {
    final random = math.Random(_stableHash('${word.id}#${kind.name}#$seed'));
    final parts = moraeForWord(word);
    var resolvedKind = kind;
    if (resolvedKind == WordDrillKind.build && parts.length < 2) {
      resolvedKind = WordDrillKind.read;
    }
    final example = word.example;
    if (resolvedKind == WordDrillKind.context &&
        (example == null || !example.sentence.contains(word.text))) {
      resolvedKind = WordDrillKind.read;
    }

    if (resolvedKind == WordDrillKind.build) {
      final decoys = _collectDecoyMorae(word, parts, pool);
      if (decoys.isEmpty && fallbackPool.isNotEmpty) {
        decoys.addAll(_collectDecoyMorae(word, parts, fallbackPool));
      }
      return WordDrill._(
        resolvedKind,
        BuildExercise(
          srsItemId: word.id,
          prompt: const <String, String>{},
          blocks: parts,
          extra: decoys.isEmpty
              ? const <String>[]
              : <String>[decoys[random.nextInt(decoys.length)]],
        ),
      );
    }

    if (resolvedKind == WordDrillKind.context) {
      final blanked = example!.sentence.replaceFirst(word.text, '＿＿');
      final wrong = _pickDistinctSurface(
        word,
        primary: pool,
        fallback: fallbackPool,
        random: random,
        count: 2,
      );
      final options = <String>[word.text, ...wrong]..shuffle(random);
      return WordDrill._(
        resolvedKind,
        ChooseExercise(
          srsItemId: word.id,
          prompt: const <String, String>{},
          sentence: blanked,
          options: options,
          answer: word.text,
          audio: example.audio,
        ),
      );
    }

    final distinct = _pickDistinctMeanings(
      word,
      primary: pool,
      fallback: fallbackPool,
      random: random,
      count: 2,
    );
    final options = <Map<String, String>>[
      word.translations,
      for (final o in distinct) o.translations,
    ]..shuffle(random);
    return WordDrill._(
      resolvedKind,
      MeaningExercise(
        srsItemId: word.id,
        prompt: const <String, String>{},
        sentence: word.text,
        options: options,
        answer: options.indexOf(word.translations),
      ),
    );
  }

  static List<String> _collectDecoyMorae(
    WordEntry word,
    List<String> parts,
    List<WordEntry> source,
  ) {
    final decoys = <String>{
      for (final other in source)
        if (other.id != word.id) ...moraeForWord(other),
    }.where((m) => !parts.contains(m) && !RubyText.containsKanji(m)).toList()
      ..sort();
    return decoys;
  }

  static List<WordEntry> _pickDistinctMeanings(
    WordEntry word, {
    required List<WordEntry> primary,
    required List<WordEntry> fallback,
    required math.Random random,
    required int count,
  }) {
    final distinct = <WordEntry>[];
    void takeFrom(List<WordEntry> source) {
      if (distinct.length >= count) return;
      final candidates = source
          .where((o) => o.id != word.id && !_sameMeaning(o, word))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id))
        ..shuffle(random);
      for (final o in candidates) {
        if (distinct.length >= count) break;
        if (distinct.every((d) => !_sameMeaning(d, o))) distinct.add(o);
      }
    }

    takeFrom(primary);
    if (distinct.length < count && fallback.isNotEmpty) {
      takeFrom(fallback);
    }
    return distinct;
  }

  static List<String> _pickDistinctSurface(
    WordEntry word, {
    required List<WordEntry> primary,
    required List<WordEntry> fallback,
    required math.Random random,
    required int count,
  }) {
    final chosen = <String>[];
    void takeFrom(List<WordEntry> source) {
      if (chosen.length >= count) return;
      final candidates =
          source.where((o) => o.id != word.id && o.text != word.text).toList()
            ..sort((a, b) => a.id.compareTo(b.id))
            ..shuffle(random);
      for (final o in candidates) {
        if (chosen.length >= count) break;
        if (!chosen.contains(o.text)) chosen.add(o.text);
      }
    }

    takeFrom(primary);
    if (chosen.length < count && fallback.isNotEmpty) {
      takeFrom(fallback);
    }
    return chosen;
  }

  static bool _sameMeaning(WordEntry a, WordEntry b) =>
      a.translations.entries.any(
          (e) => b.translations[e.key]?.toLowerCase() == e.value.toLowerCase());

  // String.hashCode may differ between the VM and the web, and a drill must
  // look the same wherever it is rebuilt.
  static int _stableHash(String s) {
    var h = 0;
    for (final unit in s.codeUnits) {
      h = (h * 31 + unit) & 0x7fffffff;
    }
    return h;
  }
}
