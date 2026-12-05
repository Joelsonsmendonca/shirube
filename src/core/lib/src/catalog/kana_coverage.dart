/// Which kana a text still needs before a learner can read it. Only glyphs the
/// catalog teaches are required: punctuation, the long-vowel mark or kanji
/// never lock content, and a small kana counts once a combined syllable that
/// contains it (for example きゃ) is known.
class KanaCoverage {
  KanaCoverage(Iterable<String> catalogSymbols)
      : _taught = <String>{
          for (final symbol in catalogSymbols)
            ...symbol.runes.map(String.fromCharCode),
        };

  final Set<String> _taught;

  List<String> missing(String text, Set<String> knownSymbols) {
    final missing = <String>[];
    for (final glyph in text.runes.map(String.fromCharCode)) {
      if (!_taught.contains(glyph) || missing.contains(glyph)) continue;
      final covered = knownSymbols.contains(glyph) ||
          knownSymbols.any((symbol) => symbol.contains(glyph));
      if (!covered) missing.add(glyph);
    }
    return missing;
  }
}
