import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

String _words(Map<String, Object?> example) => jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'words': <Object?>[
        <String, Object?>{
          'id': 'ja:word:neko',
          'language': 'ja',
          'script': 'hiragana',
          'text': 'ねこ',
          'reading': 'neko',
          'translations': _loc('cat'),
          'example': example,
        },
      ],
    });

Map<String, Object?> _example() => <String, Object?>{
      'sentence': 'ねこ が います。',
      'reading': 'neko ga imasu.',
      'translations': _loc('There is a cat.'),
      'audio': 'w_neko',
    };

void main() {
  test('a word carries a short example sentence with its audio', () {
    final word = StudyContentCodec.parseWords(_words(_example())).single;
    expect(word.example?.sentence, 'ねこ が います。');
    expect(word.example?.reading, 'neko ga imasu.');
    expect(word.example?.audio, 'w_neko');
    expect(word.example?.translationFor('pt-BR'), 'There is a cat.');
  });

  test('a malformed example is rejected', () {
    for (final bad in <Map<String, Object?>>[
      <String, Object?>{..._example(), 'audio': 'Bad Name'},
      <String, Object?>{..._example(), 'sentence': ''},
      <String, Object?>{..._example(), 'tokens': <Object?>[]},
    ]) {
      expect(() => StudyContentCodec.parseWords(_words(bad)),
          throwsA(isA<DomainError>()),
          reason: '$bad');
    }
  });

  test('every shipped word has an example in pt-BR, en and es', () {
    final content = loadTestContent();
    final audios = <String>{};
    for (final word in content.words) {
      final e = word.example;
      expect(e, isNotNull, reason: word.id);
      expect(e!.reading, isNotEmpty, reason: word.id);
      for (final l in <String>['pt-BR', 'en', 'es']) {
        expect(e.translations[l], isNotEmpty, reason: '${word.id} $l');
      }
      expect(audios.add(e.audio), isTrue, reason: 'audio ${e.audio}');
    }
  });
}
