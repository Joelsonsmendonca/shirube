import 'package:test/test.dart';

import '../tool/jlpt/n5_coverage.dart';
import 'support/content.dart';

/// Ceilings only go down: each batch that teaches more of N5 lowers them, so
/// nothing already covered can silently drop out of the catalog.
const int _grammarGaps = 23;
const int _kanjiGaps = 30;
const int _vocabGaps = 608;

void main() {
  final gaps = n5Gaps(loadTestContent());

  test('the catalog never teaches less of the Tanos N5 lists', () {
    expect(gaps.grammar.length, lessThanOrEqualTo(_grammarGaps),
        reason: gaps.grammar.join(' '));
    expect(gaps.kanji.length, lessThanOrEqualTo(_kanjiGaps),
        reason: gaps.kanji.join());
    expect(gaps.vocab.length, lessThanOrEqualTo(_vocabGaps));
  });
}
