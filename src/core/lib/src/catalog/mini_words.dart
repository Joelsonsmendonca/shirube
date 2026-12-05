import 'models.dart';

/// Language-agnostic dynamic filter: unlocks words composed 100% of already known characters.
class MiniWordUnlocker {
  static const Set<String> _smallKana = <String>{
    'ゃ',
    'ゅ',
    'ょ',
    'ャ',
    'ュ',
    'ョ',
  };

  static List<WordEntry> unlockableWords({
    required Iterable<WordEntry> words,
    required Set<String> knownSymbols,
  }) {
    if (knownSymbols.isEmpty) {
      return const <WordEntry>[];
    }

    final unlocked = <WordEntry>[];
    for (final word in words) {
      if (isWordUnlocked(word.text, knownSymbols)) {
        unlocked.add(word);
      }
    }
    return List<WordEntry>.unmodifiable(unlocked);
  }

  static bool isWordUnlocked(String text, Set<String> knownSymbols) {
    final glyphs = text.runes.map(String.fromCharCode).toList();
    if (glyphs.isEmpty) {
      return false;
    }
    for (final glyph in glyphs) {
      if (knownSymbols.contains(glyph)) continue;
      // A small kana (ゃ, ゅ, ょ) is never a symbol of its own: it is known
      // through the combined syllable that contains it, such as きょ.
      if (_smallKana.contains(glyph) &&
          knownSymbols.any((symbol) => symbol.contains(glyph))) {
        continue;
      }
      return false;
    }
    return true;
  }
}

/// Real Japanese words unlocked progressively starting from the very first vowel batch.
