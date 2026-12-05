import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  final catalog = JapaneseKanaCatalog.build();
  StudyItem item(String symbol) =>
      catalog.items.firstWhere((i) => i.symbol == symbol);
  String title(String batchId, String locale) =>
      catalog.batches.firstWhere((b) => b.id == batchId).titles[locale]!;

  test('card ids stay the same, so progress carries over', () {
    expect(item('が').id, 'ja:hiragana:dakuten:0_ga');
    expect(item('きゃ').id, 'ja:hiragana:yoon:0_kya');
    expect(item('ピョ').id, 'ja:katakana:yoon:32_pyo');
  });

  test('derived batches have titles in every language', () {
    expect(
        title('ja:hiragana:dakuten_1', 'pt-BR'), 'Hiragana com ゛ e ゜, grupo 1');
    expect(
        title('ja:hiragana:dakuten_1', 'en'), 'Hiragana with ゛ and ゜, group 1');
    expect(title('ja:hiragana:dakuten_1', 'es'), 'Hiragana con ゛ y ゜, grupo 1');
    expect(title('ja:hiragana:yoon_2', 'pt-BR'),
        'Hiragana com ゃ ゅ ょ pequenos, grupo 2');
    expect(title('ja:katakana:yoon_1', 'en'),
        'Katakana with small ャ ュ ョ, group 1');
    expect(title('ja:katakana:dakuten_5', 'es'), 'Katakana con ゛ y ゜, grupo 5');
  });

  test('each card shows what it is built from', () {
    expect(item('が').mnemonics['pt-BR'], startsWith('か (ka) + ゛ → が (ga)'));
    expect(item('ぱ').mnemonics['en'], startsWith('は (ha) + ゜ → ぱ (pa)'));
    expect(
        item('きゃ').mnemonics['es'], startsWith('き (ki) + ゃ (ya) → きゃ (kya)'));
    expect(item('ギョ').mnemonics['pt-BR'],
        startsWith('ギ (gi) + ョ (yo) → ギョ (gyo)'));
    expect(item('ヂ').mnemonics['pt-BR'], startsWith('チ (chi) + ゛ → ヂ (ji)'));
  });

  test('ぢ and づ explain that they sound like じ and ず', () {
    expect(item('ぢ').mnemonics['pt-BR'], contains('じ'));
    expect(item('づ').mnemonics['en'], contains('ず'));
  });

  test('every derived kana has a stroke guide that ships', () {
    for (final i in catalog.items.where((i) => i.category != 'basic')) {
      expect(File('assets/kanjivg/${i.kanjiVgFile}').existsSync(), isTrue,
          reason: i.symbol);
      if (i.category == 'yoon') {
        expect(
            File('assets/kanjivg/${i.kanjiVgSmallFile}').existsSync(), isTrue,
            reason: i.symbol);
      } else {
        expect(i.kanjiVgSmallFile, isNull, reason: i.symbol);
      }
    }
  });

  test('a yoon is drawn as its two kana side by side', () {
    KanjiVgGlyph read(String file) =>
        KanjiVgParser.parseSvg(File('assets/kanjivg/$file').readAsStringSync());
    final kya = item('きゃ');
    final big = read(kya.kanjiVgFile!);
    final small = read(kya.kanjiVgSmallFile!);
    final glyph = KanjiVgGlyph.sideBySide(big, small);
    expect(glyph.strokes, hasLength(big.strokes.length + small.strokes.length));
    final points = glyph.strokes.expand((s) => s.points);
    for (final p in points) {
      expect(p.x, inInclusiveRange(0, KanjiVgGlyph.coordinateSize));
      expect(p.y, inInclusiveRange(0, KanjiVgGlyph.coordinateSize));
    }
    double maxX(Iterable<StrokePolyline> s) => s
        .expand((s) => s.points)
        .map((p) => p.x)
        .reduce((a, b) => a > b ? a : b);
    double minX(Iterable<StrokePolyline> s) => s
        .expand((s) => s.points)
        .map((p) => p.x)
        .reduce((a, b) => a < b ? a : b);
    final left = glyph.strokes.take(big.strokes.length);
    final right = glyph.strokes.skip(big.strokes.length);
    expect(maxX(left), lessThan(minX(right)));
  });
}
