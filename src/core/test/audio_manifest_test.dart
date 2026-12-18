import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Map<String, Object?> _manifest({Map<String, Object?>? clips, Object? format}) =>
    {
      'schemaVersion': 1,
      'format': format ?? 'm4a',
      'clips': clips ??
          {
            'sentence_te_iru_1': 'library/0123456789abcdef.m4a',
            'word_pochi': 'library/0123456789abcdef.m4a',
          },
    };

void main() {
  test('two keys with the same spoken text resolve to one library file', () {
    final manifest = AudioManifest.fromJson(_manifest());
    expect(
        manifest.pathFor('sentence_te_iru_1'), 'library/0123456789abcdef.m4a');
    expect(
        manifest.pathFor('word_pochi'), manifest.pathFor('sentence_te_iru_1'));
  });

  test('an unknown key has no clip instead of a guessed path', () {
    final manifest = AudioManifest.fromJson(_manifest());
    expect(manifest.pathFor('sentence_missing'), isNull);
  });

  test('rejects an unknown top-level field', () {
    final json = _manifest()..['extra'] = true;
    expect(() => AudioManifest.fromJson(json), throwsA(isA<DomainError>()));
  });

  test('rejects another format or schema version', () {
    expect(() => AudioManifest.fromJson(_manifest(format: 'mp3')),
        throwsA(isA<DomainError>()));
    final v2 = _manifest()..['schemaVersion'] = 2;
    expect(() => AudioManifest.fromJson(v2), throwsA(isA<DomainError>()));
  });

  test('rejects a clip path outside the library folder', () {
    final json = _manifest(clips: {
      'sentence_x': '../secret.m4a',
    });
    expect(() => AudioManifest.fromJson(json), throwsA(isA<DomainError>()));
  });
}
