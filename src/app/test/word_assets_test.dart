import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/audio_clips.dart';
import 'support/test_content.dart';

void main() {
  test('every mini word has offline audio, three translations and taught kana',
      () {
    final catalog = JapaneseKanaCatalog.build();
    // Signs like っ and ー are taught by a writing lesson, not a kana card.
    final allKana = <String>{
      ...catalog.items.map((i) => i.symbol),
      for (final lesson in testContent().writingLessons) ...lesson.teaches,
    };
    final ids = <String>{};
    for (final word in testContent().words) {
      expect(ids.add(word.id), isTrue, reason: 'duplicate ${word.id}');
      final slug = word.id.split(':').last;
      expect(hasClip('word_$slug'), isTrue,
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
