import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

void main() {
  test('every mini word has offline audio, three translations and taught kana',
      () {
    final catalog = JapaneseKanaCatalog.build();
    final allKana = catalog.items.map((i) => i.symbol).toSet();
    final ids = <String>{};
    for (final word in testContent().words) {
      expect(ids.add(word.id), isTrue, reason: 'duplicate ${word.id}');
      final slug = word.id.split(':').last;
      expect(File('assets/audio/word_$slug.mp3').existsSync(), isTrue,
          reason: 'missing audio for ${word.id}');
      for (final locale in <String>['pt-BR', 'en', 'es']) {
        expect(word.translations[locale]?.trim(), isNotEmpty,
            reason: '${word.id} has no $locale translation');
      }
      expect(MiniWordUnlocker.isWordUnlocked(word.text, allKana), isTrue,
          reason: '${word.id} uses kana the app does not teach');
    }
  });
}
