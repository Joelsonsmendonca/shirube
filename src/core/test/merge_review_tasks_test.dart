import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

WordTask _task(String id) => WordTask(
      WordEntry(
        id: id,
        language: 'ja',
        script: 'hiragana',
        text: 'ねこ',
        reading: 'neko',
        translations: const <String, String>{'en': 'cat'},
      ),
      FsrsCard.initial(id),
    );

void main() {
  test('merging two task lists keeps the first task of each item, in order',
      () {
    final weak = <ReviewTask>[_task('ja:word:a'), _task('ja:word:b')];
    final mistakes = <ReviewTask>[_task('ja:word:b'), _task('ja:word:c')];

    final merged = ReviewPlan.mergeTasks(weak, mistakes);

    expect(
        merged.map((t) => t.itemId), ['ja:word:a', 'ja:word:b', 'ja:word:c']);
    expect(identical(merged[1], weak[1]), isTrue);
  });
}
