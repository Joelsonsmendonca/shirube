import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

Map<String, String> _loc(String en, [String? pt]) =>
    <String, String>{'en': en, 'pt-BR': pt ?? en, 'es': en};

Map<String, Object?> _example() => <String, Object?>{
      'sentence': 'わたし は がくせい です。',
      'audio': 'wa_desu_1',
      'tokens': <Object?>[
        <String, Object?>{
          'surface': 'わたし',
          'reading': 'watashi',
          'gloss': _loc('I', 'eu'),
        },
        <String, Object?>{
          'surface': 'は',
          'reading': 'wa',
          'gloss': _loc('topic marker', 'marca o assunto'),
        },
      ],
      'translations': _loc('I am a student.', 'Eu sou estudante.'),
    };

Map<String, Object?> _lesson([Map<String, Object?> extra = const {}]) =>
    <String, Object?>{
      'id': 'ja:grammar:wa_desu',
      'language': 'ja',
      'kind': 'grammar',
      'level': 'pre-n5',
      'order': 1,
      'titles': _loc('A は B です'),
      'steps': <Object?>[
        <String, Object?>{
          'body': _loc('は marks what the sentence is about.'),
          'pattern': 'A は B です',
        },
        <String, Object?>{'body': _loc('です makes it polite.')},
      ],
      'examples': <Object?>[_example()],
      'exercises': <Object?>[
        <String, Object?>{
          'type': 'choose',
          'srsItemId': 'ja:grammar:wa_desu:drill_1',
          'prompt': _loc('Pick the particle.'),
          'sentence': 'わたし ＿ がくせい です。',
          'options': <String>['は', 'を', 'に'],
          'answer': 'は',
          'why': _loc('は marks the topic.', 'は marca o assunto.'),
        },
        <String, Object?>{
          'type': 'meaning',
          'srsItemId': 'ja:grammar:wa_desu:meaning_1',
          'prompt': _loc('What does it mean?'),
          'sentence': 'これ は ねこ です。',
          'audio': 'wa_desu_2',
          'options': <Object?>[
            _loc('This is a cat.'),
            _loc('That is a dog.'),
          ],
          'answer': 0,
        },
        <String, Object?>{
          'type': 'build',
          'srsItemId': 'ja:grammar:wa_desu:build_1',
          'prompt': _loc('I am a student.'),
          'blocks': <String>['わたし', 'は', 'がくせい', 'です'],
          'extra': <String>['を'],
        },
      ],
      ...extra,
    };

String _doc(Map<String, Object?> lesson, {int version = 2}) =>
    jsonEncode(<String, Object?>{'schemaVersion': version, 'lesson': lesson});

void main() {
  group('StudyContentCodec.parseGrammarLesson v2', () {
    test('reads steps, examples with audio and the three exercise types', () {
      final lesson = StudyContentCodec.parseGrammarLesson(_doc(_lesson()));
      expect(lesson.kind, LessonKind.grammar);
      expect(lesson.before, isNull);
      expect(lesson.steps, hasLength(2));
      expect(lesson.steps.first.pattern, 'A は B です');
      expect(lesson.steps.last.pattern, isNull);
      expect(lesson.steps.first.bodyFor('pt-BR'),
          'は marks what the sentence is about.');
      expect(lesson.examples.single.audio, 'wa_desu_1');
      expect(lesson.examples.single.tokens.first.reading, 'watashi');
      expect(lesson.examples.single.tokens.last.glossFor('pt-BR'),
          'marca o assunto');

      final [choose, meaning, build] = lesson.exercises;
      expect(choose, isA<ChooseExercise>());
      expect(meaning, isA<MeaningExercise>());
      expect(build, isA<BuildExercise>());
      expect((meaning as MeaningExercise).audio, 'wa_desu_2');
      expect(choose.whyFor('pt-BR'), 'は marca o assunto.');
      expect(meaning.whyFor('pt-BR'), isNull);
      expect(lesson.exercises.map((e) => e.srsItemId), <String>[
        'ja:grammar:wa_desu:drill_1',
        'ja:grammar:wa_desu:meaning_1',
        'ja:grammar:wa_desu:build_1',
      ]);
    });

    test('checks answers for each exercise type', () {
      final [choose, meaning, build] =
          StudyContentCodec.parseGrammarLesson(_doc(_lesson())).exercises;
      choose as ChooseExercise;
      meaning as MeaningExercise;
      build as BuildExercise;
      expect(choose.isCorrect('は'), isTrue);
      expect(choose.isCorrect('を'), isFalse);
      expect(meaning.isCorrect(0), isTrue);
      expect(meaning.isCorrect(1), isFalse);
      expect(build.isCorrect(<String>['わたし', 'は', 'がくせい', 'です']), isTrue);
      expect(build.isCorrect(<String>['は', 'わたし', 'がくせい', 'です']), isFalse);
      expect(build.isCorrect(<String>['わたし', 'は', 'がくせい']), isFalse);
      expect(build.tiles.toSet(), <String>{'わたし', 'は', 'がくせい', 'です', 'を'});
    });

    test('a writing lesson names the batch or lesson it comes before', () {
      final lesson = StudyContentCodec.parseGrammarLesson(_doc(
          _lesson(<String, Object?>{
        'kind': 'writing',
        'before': 'ja:hiragana:dakuten_1'
      })));
      expect(lesson.kind, LessonKind.writing);
      expect(lesson.before, 'ja:hiragana:dakuten_1');
    });

    test('rejects version 1 lessons and unknown fields', () {
      expect(
          () =>
              StudyContentCodec.parseGrammarLesson(_doc(_lesson(), version: 1)),
          _domainError('CATALOG_UNSUPPORTED_VERSION'));
      expect(
          () => StudyContentCodec.parseGrammarLesson(
              _doc(_lesson(<String, Object?>{'drills': <Object?>[]}))),
          _domainError('CATALOG_UNKNOWN_FIELD'));
    });

    test('rejects malformed lessons', () {
      Map<String, Object?> withExercise(Map<String, Object?> e) =>
          _lesson(<String, Object?>{
            'exercises': <Object?>[e]
          });
      final choose = (_lesson()['exercises']! as List<Object?>)[0]!
          as Map<String, Object?>;
      final meaning = (_lesson()['exercises']! as List<Object?>)[1]!
          as Map<String, Object?>;
      final build = (_lesson()['exercises']! as List<Object?>)[2]!
          as Map<String, Object?>;
      for (final bad in <Map<String, Object?>>[
        _lesson(<String, Object?>{'kind': 'song'}),
        _lesson(<String, Object?>{'steps': <Object?>[]}),
        _lesson(<String, Object?>{'exercises': <Object?>[]}),
        _lesson(<String, Object?>{'before': 'ja:hiragana:dakuten_1'}),
        _lesson(<String, Object?>{
          'teaches': <String>['っ']
        }),
        _lesson(<String, Object?>{
          'steps': <Object?>[
            <String, Object?>{'body': _loc('One. Two. Three. Four.')}
          ]
        }),
        withExercise(<String, Object?>{...choose, 'answer': 'ぬ'}),
        withExercise(<String, Object?>{...choose, 'type': 'guess'}),
        withExercise(<String, Object?>{...meaning, 'answer': 2}),
        withExercise(<String, Object?>{
          ...build,
          'blocks': <String>['わたし']
        }),
        withExercise(<String, Object?>{
          ...build,
          'extra': <String>['は']
        }),
        _lesson(<String, Object?>{
          'exercises': <Object?>[choose, choose]
        }),
        _lesson(<String, Object?>{
          'examples': <Object?>[
            <String, Object?>{..._example(), 'audio': 'Bad Name'}
          ]
        }),
      ]) {
        expect(() => StudyContentCodec.parseGrammarLesson(_doc(bad)),
            _domainError('CATALOG_INVALID_FIELD'),
            reason: '$bad');
      }
    });
  });

  group('GrammarProgress completion', () {
    final lesson = StudyContentCodec.parseGrammarLesson(_doc(_lesson()));
    final allKana =
        JapaneseKanaCatalog.build().items.map((i) => i.symbol).toSet();
    final coverage = KanaCoverage(allKana);

    ReviewEvent review(String id, [FsrsRating rating = FsrsRating.good]) =>
        ReviewEvent.create(
          itemId: id,
          rating: rating,
          localDate: CivilDate(2026, 12, 5),
          recordedAtUtc: DateTime.utc(2026, 12, 5, 12),
          deviceId: 'test',
        );

    bool completed(List<ReviewEvent> reviews) => GrammarProgress.compute(
          lessons: <GrammarLesson>[lesson],
          coverage: coverage,
          knownSymbols: allKana,
          reviews: reviews,
        ).single.completed;

    test('needs every exercise answered right at least once', () {
      expect(completed(<ReviewEvent>[]), isFalse);
      expect(
          completed(<ReviewEvent>[
            review('ja:grammar:wa_desu:meaning_1'),
            review('ja:grammar:wa_desu:build_1'),
          ]),
          isFalse);
      expect(
          completed(<ReviewEvent>[
            review('ja:grammar:wa_desu:drill_1', FsrsRating.again),
            review('ja:grammar:wa_desu:drill_1'),
            review('ja:grammar:wa_desu:meaning_1'),
            review('ja:grammar:wa_desu:build_1', FsrsRating.hard),
          ]),
          isTrue);
    });

    test('a lesson finished in 0.3.1, with its single drill, stays finished',
        () {
      expect(completed(<ReviewEvent>[review('ja:grammar:wa_desu:drill_1')]),
          isTrue);
    });
  });
}
