import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Map<String, String> _loc(String en, {String? pt, String? es}) =>
    <String, String>{
      'en': en,
      'pt-BR': pt ?? en,
      'es': es ?? en,
    };

StudyContent _loadRealCatalog() {
  String read(String path) => File(path).readAsStringSync();
  final indexJson = read(StudyContent.indexAsset);
  final index = StudyContentCodec.parseIndex(indexJson);
  return StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in index.files)
        path: read('${StudyContent.catalogDir}/$path'),
    },
  );
}

void main() {
  group('reading dictionary codec', () {
    test('rejects unknown root fields in reading dictionary', () {
      expect(
        () => StudyContentCodec.parseReadingDictionary(
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'particleRoles': <String, Object?>{},
            'clips': <String, Object?>{},
            'kanji': <Object?>[],
            'examples': <Object?>[],
            'unexpected': true,
          }),
          vocabById: const <String, StoryVocabEntry>{},
          vocabBySurface: const <String, StoryVocabEntry>{},
        ),
        throwsA(isA<DomainError>()),
      );
    });

    test('rejects invalid audio clip ids and non-kanji symbols', () {
      expect(
        () => StudyContentCodec.parseReadingDictionary(
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'particleRoles': <String, Object?>{},
            'clips': <String, Object?>{'おに': '../bad'},
            'kanji': <Object?>[],
            'examples': <Object?>[],
          }),
          vocabById: const <String, StoryVocabEntry>{},
          vocabBySurface: const <String, StoryVocabEntry>{},
        ),
        throwsA(isA<DomainError>()),
      );
      expect(
        () => StudyContentCodec.parseReadingDictionary(
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'particleRoles': <String, Object?>{},
            'clips': <String, Object?>{},
            'kanji': <Object?>[
              <String, Object?>{
                'symbol': 'あ',
                'meanings': _loc('a'),
                'radical': '一',
                'radicalMeaning': _loc('one'),
                'parts': <String>[],
                'on': <String>[],
                'kun': <String>[],
              },
            ],
            'examples': <Object?>[],
          }),
          vocabById: const <String, StoryVocabEntry>{},
          vocabBySurface: const <String, StoryVocabEntry>{},
        ),
        throwsA(isA<DomainError>()),
      );
    });
  });

  group('WordDetailResolver', () {
    test('attaches following particle, keeps ruby, and formats pronunciation',
        () {
      const oniToken = GrammarToken(
        surface: '鬼',
        kana: 'おに',
        reading: 'oni',
        ruby: <RubySegment>[RubySegment(text: '鬼', ruby: 'おに')],
        gloss: <String, String>{'pt-BR': 'ogro', 'en': 'ogre', 'es': 'ogro'},
        wordId: 'ja:word:oni',
      );
      const woToken = GrammarToken(
        surface: 'を',
        kana: 'お',
        reading: 'o',
        gloss: <String, String>{
          'pt-BR': 'marca o objeto',
          'en': 'object marker',
          'es': 'marca el objeto',
        },
        wordId: 'ja:particle:wo',
        isParticle: true,
      );
      const verbToken = GrammarToken(
        surface: 'みます',
        kana: 'みます',
        reading: 'mimasu',
        gloss: <String, String>{'pt-BR': 'vê', 'en': 'sees', 'es': 've'},
        wordId: 'ja:word:miru',
      );
      const line = GrammarExample(
        sentence: '鬼 を みます。',
        tokens: <GrammarToken>[oniToken, woToken, verbToken],
        translations: <String, String>{
          'pt-BR': 'Vê o ogro.',
          'en': 'Sees the ogre.',
          'es': 'Ve al ogro.',
        },
        audio: 'test_1',
      );
      final content = StudyContent(
        words: const <WordEntry>[],
        lessons: const <GrammarLesson>[],
        readingVocab: const <String, StoryVocabEntry>{
          'ja:word:oni': StoryVocabEntry(
            id: 'ja:word:oni',
            kind: StoryVocabKind.word,
            surface: '鬼',
            kana: 'おに',
            romaji: 'oni',
            translations: <String, String>{
              'pt-BR': 'ogro',
              'en': 'ogre',
              'es': 'ogro',
            },
            audio: 'oni',
          ),
        },
        readingDictionary: ReadingDictionary(
          particleRoles: <String, Map<String, String>>{
            'を': _loc('object', pt: 'objeto', es: 'objeto'),
          },
          clips: const <String, String>{
            '鬼+を': 'reader_oni_wo',
          },
          kanjiBySymbol: <String, KanjiDictionaryEntry>{
            '鬼': KanjiDictionaryEntry(
              symbol: '鬼',
              meanings:
                  _loc('ogre, demon', pt: 'ogro, demônio', es: 'ogro, demonio'),
              radical: '鬼',
              radicalMeaning: _loc('ghost', pt: 'fantasma', es: 'fantasma'),
              parts: const <String>['田', '儿', '匕', '厶'],
              onReadings: const <String>['キ'],
              kunReadings: const <String>['おに'],
            ),
          },
          examples: const <GrammarExample>[],
        ),
      );

      final detail = WordDetailResolver.resolve(
        content: content,
        token: oniToken,
        contextLine: line,
        locale: 'pt-BR',
      );

      expect(detail.headerSegments, const <RubySegment>[
        RubySegment(text: '鬼', ruby: 'おに'),
        RubySegment(text: 'を'),
      ]);
      expect(detail.displayText, '鬼を');
      expect(detail.dictionaryForm, '鬼');
      expect(detail.attachedParticle, 'を');
      expect(detail.attachedParticleRole, 'objeto');
      expect(detail.spokenKana, 'おにお');
      expect(detail.moraRomaji, 'o-ni-o');
      expect(detail.showBracketedKana, isTrue);
      expect(detail.audioId, 'reader_oni_wo');
      expect(detail.kanji, hasLength(1));
      expect(detail.kanji.single.symbol, '鬼');
      expect(detail.kanji.single.radical, '鬼');
      expect(detail.kanji.single.parts, const <String>['田', '儿', '匕', '厶']);
      expect(detail.examples.first.kanaReading, 'おにお みます');
      expect(detail.examples.first.romajiReading, 'o-ni-o mi-ma-su');
    });

    test(
        'does not attach sentence-final copula or punctuation-separated particles',
        () {
      const noun = GrammarToken(
        surface: 'いぬ',
        kana: 'いぬ',
        reading: 'inu',
        gloss: <String, String>{
          'pt-BR': 'cachorro',
          'en': 'dog',
          'es': 'perro'
        },
        wordId: 'ja:word:inu',
      );
      const desu = GrammarToken(
        surface: 'です',
        kana: 'です',
        reading: 'desu',
        gloss: <String, String>{'pt-BR': 'é', 'en': 'is', 'es': 'es'},
        wordId: 'ja:particle:desu',
        isParticle: true,
      );
      const line = GrammarExample(
        sentence: 'いぬ です。',
        tokens: <GrammarToken>[noun, desu],
        translations: <String, String>{
          'pt-BR': 'É um cachorro.',
          'en': 'It is a dog.',
          'es': 'Es un perro.',
        },
        audio: 'test_2',
      );

      final detail = WordDetailResolver.resolve(
        content: const StudyContent(
            words: <WordEntry>[], lessons: <GrammarLesson>[]),
        token: noun,
        contextLine: line,
        locale: 'pt-BR',
      );

      expect(detail.attachedParticle, isNull);
      expect(detail.displayText, 'いぬ');
      expect(detail.showBracketedKana, isFalse);
      expect(detail.moraRomaji, 'i-nu');
    });
  });

  group('shipped reading dictionary coverage', () {
    test(
        'every reading token resolves 3 distinct examples, kanji info, and audio',
        () {
      final content = _loadRealCatalog();
      expect(content.readingDictionary.kanjiBySymbol.length,
          greaterThanOrEqualTo(100));
      expect(
          content.readingDictionary.examples.length, greaterThanOrEqualTo(150));

      for (final story in content.readings) {
        for (final line in story.examples) {
          for (final token in line.tokens) {
            final detail = WordDetailResolver.resolve(
              content: content,
              token: token,
              contextLine: line,
              locale: 'pt-BR',
            );
            expect(
              detail.examples.length,
              3,
              reason:
                  '${story.id} "${token.surface}" (${token.wordId}) has ${detail.examples.length} examples',
            );
            expect(
              detail.examples.map((e) => e.sentence).toSet().length,
              3,
              reason: '${story.id} "${token.surface}" has duplicate examples',
            );
            expect(
              detail.audioId,
              isNotNull,
              reason: '${story.id} "${token.surface}" missing audio clip',
            );
            for (final rune in token.surface.runes) {
              if (RubyText.isKanjiRune(rune)) {
                final ch = String.fromCharCode(rune);
                expect(
                  detail.kanji.any((k) => k.symbol == ch),
                  isTrue,
                  reason: 'Missing kanji info for $ch in ${token.surface}',
                );
              }
            }
          }
        }
      }
    });
  });
}
