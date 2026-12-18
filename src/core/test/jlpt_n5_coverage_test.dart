import 'package:test/test.dart';

import '../tool/jlpt/n5_coverage.dart';
import 'support/content.dart';

void main() {
  final gaps = n5Gaps(loadTestContent());

  test('the catalog teaches every Tanos N5 grammar point, kanji and word', () {
    expect(gaps.grammar, isEmpty, reason: gaps.grammar.join(' '));
    expect(gaps.kanji, isEmpty, reason: gaps.kanji.join());
    expect(gaps.vocab, isEmpty, reason: gaps.vocab.join(' '));
  });
}
