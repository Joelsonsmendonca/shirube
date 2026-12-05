import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/font_cmap.dart';

// Kanji drawn with a font that lacks them fall back to the system font, and
// offline Web or a Linux desktop without a Japanese font shows blanks.
void main() {
  final kanji = RegExp(r'[㐀-䶿一-鿿]');
  final sources = <File>[
    ...Directory('../core/assets/catalog')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json')),
    ...Directory('../core/lib/src/i18n/bundles').listSync().whereType<File>(),
  ];
  final needed = <int>{
    for (final f in sources)
      for (final m in kanji.allMatches(f.readAsStringSync()))
        m.group(0)!.runes.single,
  };

  test('the app text has kanji to check', () {
    expect(needed.length, greaterThan(80));
  });

  for (final font in <String>['NotoSansJP', 'NotoSerifJP']) {
    test('$font draws every kanji the app shows', () {
      final drawn =
          fontCharacters(File('assets/fonts/$font.ttf').readAsBytesSync());
      expect(drawn, contains('あ'.runes.single));
      final missing = needed.where((c) => !drawn.contains(c));
      expect(missing.map(String.fromCharCode).join(), isEmpty);
    });
  }
}
