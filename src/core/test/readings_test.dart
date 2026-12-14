import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

Map<String, Object?> _vocabDoc() => <String, Object?>{
      'schemaVersion': 1,
      'entries': <Object?>[
        <String, Object?>{
          'id': 'ja:word:inu',
          'kind': 'word',
          'surface': '犬',
          'kana': 'いぬ',
          'romaji': 'inu',
          'forms': <String>['いぬ'],
          'translations': _loc('dog'),
          'descriptions': _loc('A familiar animal.'),
        },
        <String, Object?>{
          'id': 'ja:word:neko',
          'kind': 'word',
          'surface': 'ねこ',
          'kana': 'ねこ',
          'romaji': 'neko',
          'translations': _loc('cat'),
        },
        <String, Object?>{
          'id': 'ja:word:tori',
          'kind': 'word',
          'surface': 'とり',
          'kana': 'とり',
          'romaji': 'tori',
          'translations': _loc('bird'),
        },
        <String, Object?>{
          'id': 'ja:particle:desu',
          'kind': 'particle',
          'surface': 'です',
          'kana': 'です',
          'romaji': 'desu',
          'translations': _loc('is'),
        },
        <String, Object?>{
          'id': 'ja:name:pochi',
          'kind': 'properNoun',
          'surface': 'ぽち',
          'kana': 'ぽち',
          'romaji': 'pochi',
          'translations': _loc('Pochi'),
        },
      ],
    };

Map<String, Object?> _line(String text, String audio) => <String, Object?>{
      'text': text,
      'audio': audio,
      'translations': _loc('x'),
    };

Map<String, Object?> _reading(
  String slug, {
  String? after = 'hiragana',
  int readingLevel = 1,
  List<Object?>? scenes,
  List<String> beforeReading = const <String>['ja:word:inu'],
  Map<String, String>? readingAge,
  Map<String, Object?>? extra,
}) =>
    <String, Object?>{
      'schemaVersion': 3,
      'reading': <String, Object?>{
        'id': 'ja:reading:$slug',
        'language': 'ja',
        'level': 'pre-n5',
        'readingLevel': readingLevel,
        'order': 1,
        'minutes': 2,
        'titles': _loc(slug),
        'summary': _loc('Summary.'),
        if (readingAge != null) 'readingAge': _loc(readingAge['en']!),
        if (after != null) 'after': after,
        'beforeReading': beforeReading,
        'scenes': scenes ??
            <Object?>[
              <String, Object?>{
                'lines': <Object?>[
                  _line('{犬:いぬ} です。', '${slug}_1'),
                  _line('ねこ です。', '${slug}_2'),
                  _line('とり です。', '${slug}_3'),
                ],
              },
            ],
        'exercises': <Object?>[
          <String, Object?>{
            'type': 'choose',
            'srsItemId': 'ja:reading:$slug:q1',
            'prompt': _loc('Pick.'),
            'sentence': '＿ です。',
            'options': <String>['いぬ', 'うま'],
            'answer': 'いぬ',
            'why': _loc('The text says so.'),
          },
        ],
        'notes': <Object?>[],
        'attribution': <String, Object?>{
          'source': 'Original Shirube reading',
          'license': 'GPL-3.0-or-later',
        },
        if (extra != null) ...extra,
      },
    };

StudyContent _content(Map<String, Object?> reading) => StudyContent.parse(
      indexJson: jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'words': <String>[],
        'grammar': <String>[],
        'writing': <String>[],
        'readingVocab': 'reading/vocab.json',
        'reading': <String>['reading/01.json'],
        'kanji': <String>[],
      }),
      files: <String, String>{
        'reading/vocab.json': jsonEncode(_vocabDoc()),
        'reading/01.json': jsonEncode(reading),
      },
    );

ReviewEvent _right(String itemId) => ReviewEvent.create(
      itemId: itemId,
      rating: FsrsRating.good,
      localDate: CivilDate(2026, 12, 5),
      recordedAtUtc: DateTime.utc(2026, 12, 5, 12),
      deviceId: 'test',
    );

Matcher _invalid(String field) => throwsA(isA<DomainError>()
    .having((e) => e.params['field'], 'field', contains(field)));

void main() {
  group('reading v3 codec', () {
    test('parses scenes, ruby tokens, shared vocab, and optional stage gate',
        () {
      final content =
          _content(_reading('dog', readingAge: const {'en': 'Ages 5–6'}));
      final r = content.readings.single;
      expect(r.kind, LessonKind.reading);
      expect(r.after, StudyStageKind.hiragana);
      expect(r.readingLevel, 1);
      expect(r.minutes, 2);
      expect(r.readingAgeFor('pt-BR'), 'Ages 5–6');
      expect(content.readingVocab['ja:word:inu']!.descriptionFor('pt-BR'),
          'A familiar animal.');
      expect(r.steps, isEmpty);
      expect(r.scenes, hasLength(1));
      expect(r.examples, hasLength(3));

      final dogToken = r.examples.first.tokens.first;
      expect(dogToken.surface, '犬');
      expect(dogToken.kana, 'いぬ');
      expect(dogToken.ruby, const <RubySegment>[
        RubySegment(text: '犬', ruby: 'いぬ'),
      ]);
      expect(dogToken.wordId, 'ja:word:inu');
      expect(dogToken.isSaveable, isTrue);

      final desuToken = r.examples.first.tokens[1];
      expect(desuToken.isParticle, isTrue);
      expect(desuToken.isSaveable, isFalse);

      // Context example from the story is attached to the vocab entry.
      expect(content.wordById('ja:word:inu')?.example?.audio, 'dog_1');
    });

    test('allows library stories without "after" and rejects unknown stages',
        () {
      final libStory =
          _content(_reading('folktale', after: null, readingLevel: 2))
              .readings
              .single;
      expect(libStory.after, isNull);
      expect(libStory.readingLevel, 2);

      expect(() => _content(_reading('dog', after: 'kana')), _invalid('after'));
    });

    test(
        'rejects unannotated kanji, unknown vocab, and scene image without alt',
        () {
      expect(
        () => _content(_reading(
          'dog',
          scenes: <Object?>[
            <String, Object?>{
              'lines': <Object?>[_line('犬 です。', 'dog_1')],
            },
          ],
        )),
        _invalid('text'),
      );
      expect(
        () => _content(_reading(
          'dog',
          scenes: <Object?>[
            <String, Object?>{
              'lines': <Object?>[_line('きつね です。', 'dog_1')],
            },
          ],
        )),
        _invalid('きつね'),
      );
      expect(
        () => _content(_reading(
          'dog',
          scenes: <Object?>[
            <String, Object?>{
              'image': 'assets/images/stories/dog_1.webp',
              'lines': <Object?>[_line('ねこ です。', 'dog_1')],
            },
          ],
        )),
        _invalid('alt'),
      );
      expect(
        () => _content(_reading('dog', extra: <String, Object?>{'bogus': 1})),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'CATALOG_UNKNOWN_FIELD')),
      );
    });

    test(
        'proper nouns and particles are not saveable and cannot be beforeReading',
        () {
      expect(
        () => _content(
            _reading('dog', beforeReading: const <String>['ja:name:pochi'])),
        _invalid('beforeReading'),
      );
      expect(
        () => _content(
            _reading('dog', beforeReading: const <String>['ja:particle:desu'])),
        _invalid('beforeReading'),
      );
    });
  });

  group('a reading in progress', () {
    final catalog = JapaneseKanaCatalog.build();
    final hiragana = catalog.items.where((i) => i.script == 'hiragana');
    final content = _content(_reading('dog'));
    LearnerProgress progress(List<ReviewEvent> reviews) =>
        LearnerProgress.fromReviews(
          catalog: catalog,
          content: content,
          completedBatchIds: const <String>{},
          reviews: reviews,
          today: CivilDate(2026, 12, 5),
          batchesPerDay: 1,
        );
    final allHiragana = <ReviewEvent>[for (final i in hiragana) _right(i.id)];

    test(
        'is always open in the library while home suggestion waits for its stage',
        () {
      final before = progress(allHiragana.skip(1).toList());
      expect(before.readingStatuses.single.unlocked, isTrue);
      expect(before.readingStatuses.single.stageReady, isFalse);
      expect(before.suggestedReading, isNull);
      final after = progress(allHiragana);
      expect(after.readingStatuses.single.unlocked, isTrue);
      expect(after.readingStatuses.single.stageReady, isTrue);
      expect(after.suggestedReading?.id, 'ja:reading:dog');
    });

    test('is done once every question is answered right', () {
      final p = progress(<ReviewEvent>[
        ...allHiragana,
        _right('ja:reading:dog:q1'),
      ]);
      expect(p.readingStatuses.single.completed, isTrue);
      expect(p.suggestedReading, isNull);
    });

    test('neither counts toward the daily goal nor comes back in review', () {
      final p = progress(<ReviewEvent>[_right('ja:reading:dog:q1')]);
      expect(p.lessonFinishedToday, isFalse);
      expect(p.reviewPlan.tasks.whereType<ExerciseTask>(), isEmpty);
    });

    test('shows its whole text on one screen, then its questions', () {
      final reading = content.readings.single;
      final session = LessonSession(reading);
      expect(session.total, 2);
      expect((session.current as ReadingScreen).examples, hasLength(3));
      session.next();
      expect(session.current, isA<ExerciseScreen>());
    });
  });
}
