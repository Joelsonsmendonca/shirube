import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  test('a word with a small kana unlocks once its combined syllable is known',
      () {
    expect(MiniWordUnlocker.isWordUnlocked('きょう', <String>{'き', 'う'}),
        isFalse);
    expect(
        MiniWordUnlocker.isWordUnlocked('きょう', <String>{'き', 'きょ', 'う'}),
        isTrue);
  });

  test('every other glyph still has to be a known kana', () {
    expect(MiniWordUnlocker.isWordUnlocked('ねこ', <String>{'ね'}), isFalse);
    expect(MiniWordUnlocker.isWordUnlocked('ねこ', <String>{'ね', 'こ'}), isTrue);
  });
}
