import 'dart:io';

// Reproducible fetcher for the Kana SVGs from KanjiVG (CC BY-SA 3.0): the 92
// basic kana, the 50 with dakuten or handakuten, and the six small ya, yu, yo
// that yoon are drawn with.
// Run from src/core: dart run tool/fetch_kanjivg_kana.dart
const List<String> _kanaCharacters = <String>[
  // 46 basic Hiragana
  'あ', 'い', 'う', 'え', 'お',
  'か', 'き', 'く', 'け', 'こ',
  'さ', 'し', 'す', 'せ', 'そ',
  'た', 'ち', 'つ', 'て', 'と',
  'な', 'に', 'ぬ', 'ね', 'の',
  'は', 'ひ', 'ふ', 'へ', 'ほ',
  'ま', 'み', 'む', 'め', 'も',
  'や', 'ゆ', 'よ',
  'ら', 'り', 'る', 'れ', 'ろ',
  'わ', 'を', 'ん',
  // 46 basic Katakana
  'ア', 'イ', 'ウ', 'エ', 'オ',
  'カ', 'キ', 'ク', 'ケ', 'コ',
  'サ', 'シ', 'ス', 'セ', 'ソ',
  'タ', 'チ', 'ツ', 'テ', 'ト',
  'ナ', 'ニ', 'ヌ', 'ネ', 'ノ',
  'ハ', 'ヒ', 'フ', 'ヘ', 'ホ',
  'マ', 'ミ', 'ム', 'メ', 'モ',
  'ヤ', 'ユ', 'ヨ',
  'ラ', 'リ', 'ル', 'レ', 'ロ',
  'ワ', 'ヲ', 'ン',
  // 25 Hiragana with dakuten or handakuten
  'が', 'ぎ', 'ぐ', 'げ', 'ご',
  'ざ', 'じ', 'ず', 'ぜ', 'ぞ',
  'だ', 'ぢ', 'づ', 'で', 'ど',
  'ば', 'び', 'ぶ', 'べ', 'ぼ',
  'ぱ', 'ぴ', 'ぷ', 'ぺ', 'ぽ',
  // 25 Katakana with dakuten or handakuten
  'ガ', 'ギ', 'グ', 'ゲ', 'ゴ',
  'ザ', 'ジ', 'ズ', 'ゼ', 'ゾ',
  'ダ', 'ヂ', 'ヅ', 'デ', 'ド',
  'バ', 'ビ', 'ブ', 'ベ', 'ボ',
  'パ', 'ピ', 'プ', 'ペ', 'ポ',
  // Small ya, yu, yo for yoon
  'ゃ', 'ゅ', 'ょ', 'ャ', 'ュ', 'ョ',
];

const String _kanjiVgRawBase =
    'https://raw.githubusercontent.com/KanjiVG/kanjivg/master/kanji';
const Duration _requestTimeout = Duration(seconds: 10);

Future<void> main(List<String> args) async {
  final force = args.contains('--force');
  final outputDir = Directory('assets/kanjivg');
  await outputDir.create(recursive: true);

  final client = HttpClient()..connectionTimeout = _requestTimeout;
  var downloaded = 0;
  var skipped = 0;
  final failures = <String>[];

  try {
    for (final char in _kanaCharacters) {
      final hex = char.runes.single.toRadixString(16).padLeft(5, '0');
      final file = File('${outputDir.path}/$hex.svg');
      if (!force && await file.exists() && await file.length() > 0) {
        skipped++;
        continue;
      }

      final uri = Uri.parse('$_kanjiVgRawBase/$hex.svg');
      try {
        final request = await client.getUrl(uri).timeout(_requestTimeout);
        final response = await request.close().timeout(_requestTimeout);
        if (response.statusCode != HttpStatus.ok) {
          failures.add('$char ($hex): HTTP ${response.statusCode}');
          await response.drain<void>();
          continue;
        }
        final body = await response
            .transform(const SystemEncoding().decoder)
            .join()
            .timeout(_requestTimeout);
        if (!body.contains('<svg')) {
          failures.add('$char ($hex): invalid SVG payload');
          continue;
        }
        await file.writeAsString(body);
        downloaded++;
      } on Object catch (error) {
        failures.add('$char ($hex): $error');
      }
    }
  } finally {
    client.close(force: true);
  }

  stdout.writeln(
    'KanjiVG Kana sync complete: $downloaded downloaded, $skipped existing, ${failures.length} failed.',
  );
  if (failures.isNotEmpty) {
    stderr.writeln('Failures:\n${failures.join('\n')}');
    exitCode = 1;
  }
}
