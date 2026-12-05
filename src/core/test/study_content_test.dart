import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

Map<String, Object?> _wordsDoc(List<Map<String, Object?>> words) =>
    <String, Object?>{'schemaVersion': 1, 'words': words};

Map<String, Object?> _word([Map<String, Object?> extra = const {}]) =>
    <String, Object?>{
      'id': 'ja:word:neko',
      'language': 'ja',
      'script': 'hiragana',
      'text': 'ねこ',
      'reading': 'neko',
      'translations': <String, String>{
        'en': 'cat',
        'pt-BR': 'gato',
        'es': 'gato'
      },
      ...extra,
    };

void main() {
  group('StudyContentCodec.parseWords', () {
    test('reads a valid word', () {
      final words =
          StudyContentCodec.parseWords(jsonEncode(_wordsDoc([_word()])));
      expect(words.single.text, 'ねこ');
      expect(words.single.translationFor('pt-BR'), 'gato');
    });

    test('rejects malformed JSON and unknown versions', () {
      expect(() => StudyContentCodec.parseWords('{'),
          _domainError('CATALOG_INVALID_JSON'));
      expect(
          () => StudyContentCodec.parseWords(
              jsonEncode(<String, Object?>{'schemaVersion': 2, 'words': []})),
          _domainError('CATALOG_UNSUPPORTED_VERSION'));
    });

    test('rejects unknown fields at every level', () {
      expect(
          () => StudyContentCodec.parseWords(jsonEncode(_wordsDoc([
                _word(<String, Object?>{'audio': 'x'})
              ]))),
          _domainError('CATALOG_UNKNOWN_FIELD'));
      expect(
          () => StudyContentCodec.parseWords(jsonEncode(<String, Object?>{
                ..._wordsDoc([_word()]),
                'extra': true,
              })),
          _domainError('CATALOG_UNKNOWN_FIELD'));
    });

    test('rejects empty text, missing English and duplicate ids', () {
      for (final bad in <Map<String, Object?>>[
        _word(<String, Object?>{'text': ''}),
        _word(<String, Object?>{
          'translations': <String, String>{'pt-BR': 'gato'}
        }),
        _word(<String, Object?>{'script': 7}),
      ]) {
        expect(() => StudyContentCodec.parseWords(jsonEncode(_wordsDoc([bad]))),
            _domainError('CATALOG_INVALID_FIELD'),
            reason: '$bad');
      }
      expect(
          () => StudyContentCodec.parseWords(
              jsonEncode(_wordsDoc([_word(), _word()]))),
          _domainError('CATALOG_INVALID_FIELD'));
    });
  });

  group('StudyContentCodec.parseGrammar', () {
    test('rejects a drill whose answer is not one of its options', () {
      final doc =
          jsonDecode(File('assets/catalog/grammar.json').readAsStringSync())
              as Map<String, Object?>;
      final lessons = doc['lessons']! as List<Object?>;
      final first = lessons.first! as Map<String, Object?>;
      final drill =
          (first['drills']! as List<Object?>).first! as Map<String, Object?>;
      drill['correctOption'] = 'ぬ';
      expect(() => StudyContentCodec.parseGrammar(jsonEncode(doc)),
          _domainError('CATALOG_INVALID_FIELD'));
    });
  });

  test('the shipped files load and carry pt-BR, en and es everywhere', () {
    final content = loadTestContent();
    expect(content.words, hasLength(195));
    expect(content.lessons, hasLength(20));
    for (final w in content.words) {
      for (final l in <String>['pt-BR', 'en', 'es']) {
        expect(w.translations[l], isNotNull, reason: '${w.id} $l');
      }
    }
    for (final lesson in content.lessons) {
      for (final l in <String>['pt-BR', 'en', 'es']) {
        expect(lesson.titles[l], isNotNull, reason: '${lesson.id} $l');
        expect(lesson.explanations[l], isNotNull, reason: '${lesson.id} $l');
      }
    }
  });
}
