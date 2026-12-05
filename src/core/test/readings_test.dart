import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

Map<String, Object?> _example(String sentence, String audio) =>
    <String, Object?>{
      'sentence': sentence,
      'audio': audio,
      'tokens': <Object?>[
        <String, Object?>{
          'surface': sentence.replaceAll(RegExp(r'[\s。]'), ''),
          'reading': 'x',
          'gloss': _loc('x'),
        },
      ],
      'translations': _loc('x'),
    };

Map<String, Object?> _reading(
  String slug, {
  String? after = 'hiragana',
  List<Object?> steps = const <Object?>[],
  String kind = 'reading',
  String? before,
}) =>
    <String, Object?>{
      'schemaVersion': 2,
      'lesson': <String, Object?>{
        'id': 'ja:$kind:$slug',
        'language': 'ja',
        'kind': kind,
        'level': 'pre-n5',
        'order': 1,
        'titles': _loc(slug),
        'steps': steps,
        'examples': <Object?>[
          _example('いぬ です。', '${slug}_1'),
          _example('ねこ です。', '${slug}_2'),
          _example('とり です。', '${slug}_3'),
        ],
        'exercises': <Object?>[
          <String, Object?>{
            'type': 'choose',
            'srsItemId': 'ja:$kind:$slug:q1',
            'prompt': _loc('Pick.'),
            'sentence': '＿ です。',
            'options': <String>['いぬ', 'うま'],
            'answer': 'いぬ',
            'why': _loc('The text says so.'),
          },
        ],
        if (after != null) 'after': after,
        if (before != null) 'before': before,
      },
    };

StudyContent _content(Map<String, Object?> reading) => StudyContent.parse(
      indexJson: jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'words': <String>[],
        'grammar': <String>[],
        'writing': <String>[],
        'reading': <String>['reading/01.json'],
        'kanji': <String>[],
      }),
      files: <String, String>{'reading/01.json': jsonEncode(reading)},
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
  group('a reading file', () {
    test('names the stage it closes and needs no explanation screens', () {
      final r = _content(_reading('dog')).readings.single;
      expect(r.kind, LessonKind.reading);
      expect(r.after, StudyStageKind.hiragana);
      expect(r.steps, isEmpty);
    });

    test('without a stage, or with an unknown one, is rejected', () {
      expect(() => _content(_reading('dog', after: null)), _invalid('after'));
      expect(() => _content(_reading('dog', after: 'kana')), _invalid('after'));
    });

    test('cannot carry "before", and a lesson cannot carry "after"', () {
      expect(() => _content(_reading('dog', before: 'ja:hiragana:row_a')),
          _invalid('before'));
      expect(
          () => _content(_reading('dog',
                  kind: 'grammar',
                  after: 'hiragana',
                  steps: <Object?>[
                    <String, Object?>{'body': _loc('One.')}
                  ])),
          _invalid('after'));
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

    test('stays closed until its stage is finished', () {
      final before = progress(allHiragana.skip(1).toList());
      expect(before.readingStatuses.single.unlocked, isFalse);
      expect(before.suggestedReading, isNull);
      final after = progress(allHiragana);
      expect(after.readingStatuses.single.unlocked, isTrue);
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
