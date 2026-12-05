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

  group('StudyContentCodec.parseGrammarLesson', () {
    test('rejects an exercise whose answer is not one of its options', () {
      final doc = jsonDecode(
          File('${StudyContent.catalogDir}/grammar/pre-n5/01-wa_desu.json')
              .readAsStringSync()) as Map<String, Object?>;
      final lesson = doc['lesson']! as Map<String, Object?>;
      final exercise = (lesson['exercises']! as List<Object?>).first!
          as Map<String, Object?>;
      exercise['answer'] = 'ぬ';
      expect(() => StudyContentCodec.parseGrammarLesson(jsonEncode(doc)),
          _domainError('CATALOG_INVALID_FIELD'));
    });
  });

  group('StudyContent.parse', () {
    final word = jsonEncode(_wordsDoc([_word()]));
    String index(List<String> words) => jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'words': words,
          'grammar': [],
          'writing': [],
          'kanji': [],
        });

    test('rejects index paths that escape the catalog or repeat', () {
      for (final bad in <String>['../x.json', '/abs.json', 'a.txt', 'A.json']) {
        expect(() => StudyContentCodec.parseIndex(index([bad])),
            _domainError('CATALOG_INVALID_FIELD'),
            reason: bad);
      }
      expect(() => StudyContentCodec.parseIndex(index(['a.json', 'a.json'])),
          _domainError('CATALOG_INVALID_FIELD'));
    });

    test('names the file that is missing or broken', () {
      expect(
          () => StudyContent.parse(
              indexJson: index(['words/a.json']), files: const {}),
          throwsA(isA<DomainError>()
              .having((e) => e.code, 'code', 'CATALOG_FILE_MISSING')
              .having((e) => e.params['file'], 'file', 'words/a.json')));
      expect(
          () => StudyContent.parse(
              indexJson: index(['words/a.json']),
              files: const {'words/a.json': '{'}),
          throwsA(isA<DomainError>()
              .having((e) => e.code, 'code', 'CATALOG_INVALID_JSON')
              .having((e) => e.params['file'], 'file', 'words/a.json')));
    });

    test('rejects the same word id in two files', () {
      expect(
          () => StudyContent.parse(
              indexJson: index(['words/a.json', 'words/b.json']),
              files: {'words/a.json': word, 'words/b.json': word}),
          _domainError('CATALOG_DUPLICATE_ID'));
    });
  });

  test('every catalog file is listed in the index and the index lists no ghost',
      () {
    final index = StudyContentCodec.parseIndex(
        File(StudyContent.indexAsset).readAsStringSync());
    final onDisk = Directory(StudyContent.catalogDir)
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.substring(StudyContent.catalogDir.length + 1))
        .where((p) => p != 'index.json')
        .toSet();
    expect(index.files.toSet(), onDisk);
  });

  test('every catalog folder is declared as a Flutter asset folder', () {
    // Flutter asset folders are not recursive: a folder missing from
    // pubspec.yaml ships without its files and the app fails at startup.
    final pubspec = File('pubspec.yaml').readAsLinesSync().map((l) => l.trim());
    final folders = StudyContentCodec.parseIndex(
            File(StudyContent.indexAsset).readAsStringSync())
        .files
        .map((p) =>
            '${StudyContent.catalogDir}/${p.substring(0, p.lastIndexOf('/') + 1)}')
        .toSet()
      ..add('${StudyContent.catalogDir}/');
    for (final folder in folders) {
      expect(pubspec, contains('- $folder'), reason: folder);
    }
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
        for (final step in lesson.steps) {
          expect(step.body[l], isNotNull, reason: '${lesson.id} $l');
        }
      }
    }
  });
}
