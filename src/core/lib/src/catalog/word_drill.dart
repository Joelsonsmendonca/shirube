import 'dart:math' as math;

import 'models.dart';

enum WordDrillKind { listen, read, build }

/// One practice question about a word, recorded on the word's own card.
/// Listening hides the word until it is answered; reading shows it.
class WordDrill {
  const WordDrill._(this.kind, this.exercise);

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

  /// [variant] picks the kind in turn (listen, read, build), usually the
  /// number of times the word was practised. [pool] supplies the wrong
  /// meanings and the decoy kana, so it should hold words already open.
  factory WordDrill.forWord(
    WordEntry word, {
    required int variant,
    required List<WordEntry> pool,
  }) {
    final random = math.Random(_stableHash('${word.id}#$variant'));
    final parts = morae(word.text);
    var kind = WordDrillKind.values[variant % WordDrillKind.values.length];
    if (kind == WordDrillKind.build && parts.length < 2) {
      kind = WordDrillKind.read;
    }
    if (kind == WordDrillKind.build) {
      final decoys = <String>{
        for (final other in pool)
          if (other.id != word.id) ...morae(other.text),
      }.where((m) => !parts.contains(m)).toList()
        ..sort();
      return WordDrill._(
        kind,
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
    final wrong =
        pool.where((o) => o.id != word.id && !_sameMeaning(o, word)).toList()
          ..sort((a, b) => a.id.compareTo(b.id))
          ..shuffle(random);
    final distinct = <WordEntry>[];
    for (final o in wrong) {
      if (distinct.length == 2) break;
      if (distinct.every((d) => !_sameMeaning(d, o))) distinct.add(o);
    }
    final options = <Map<String, String>>[
      word.translations,
      for (final o in distinct) o.translations,
    ]..shuffle(random);
    return WordDrill._(
      kind,
      MeaningExercise(
        srsItemId: word.id,
        prompt: const <String, String>{},
        sentence: word.text,
        options: options,
        answer: options.indexOf(word.translations),
      ),
    );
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
