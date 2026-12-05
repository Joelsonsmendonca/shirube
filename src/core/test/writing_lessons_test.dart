import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

String _lessonJson(String slug, int order,
        {String kind = 'writing', String? before, String sentence = 'あ'}) =>
    jsonEncode(<String, Object?>{
      'schemaVersion': 2,
      'lesson': <String, Object?>{
        'id': 'ja:$kind:$slug',
        'language': 'ja',
        'kind': kind,
        'level': 'pre-n5',
        'order': order,
        'titles': _loc(slug),
        'steps': <Object?>[
          <String, Object?>{'body': _loc('One.')}
        ],
        'examples': <Object?>[],
        'exercises': <Object?>[
          <String, Object?>{
            'type': 'choose',
            'srsItemId': 'ja:$kind:$slug:e1',
            'prompt': _loc('Pick.'),
            'sentence': sentence,
            'options': <String>['は', 'を'],
            'answer': 'は',
          },
        ],
        if (before != null) 'before': before,
      },
    });

StudyContent _content({String grammarKind = 'grammar'}) => StudyContent.parse(
      indexJson: jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'words': <String>[],
        'grammar': <String>['grammar/01-wa_desu.json'],
        'writing': <String>[
          'writing/01-how.json',
          'writing/02-dakuten.json',
          'writing/03-particles.json',
        ],
        'kanji': <String>[],
      }),
      files: <String, String>{
        'grammar/01-wa_desu.json': _lessonJson('wa_desu', 1,
            kind: grammarKind,
            before: grammarKind == 'writing' ? 'x' : null,
            sentence: 'わたし は'),
        'writing/01-how.json':
            _lessonJson('how', 1, before: 'ja:hiragana:row_a'),
        'writing/02-dakuten.json':
            _lessonJson('dakuten', 2, before: 'ja:hiragana:dakuten_1'),
        'writing/03-particles.json':
            _lessonJson('particles', 3, before: 'ja:grammar:wa_desu'),
      },
    );

ReviewEvent _right(String itemId) => ReviewEvent.create(
      itemId: itemId,
      rating: FsrsRating.good,
      localDate: CivilDate(2026, 12, 5),
      recordedAtUtc: DateTime.utc(2026, 12, 5, 12),
      deviceId: 'test',
    );

void main() {
  final catalog = JapaneseKanaCatalog.build();
  final hiraganaBasic = catalog.batches
      .where((b) => b.script == 'hiragana' && b.category == 'basic')
      .map((b) => b.id)
      .toSet();

  LearnerProgress progress({
    Set<String> completed = const <String>{},
    List<ReviewEvent> reviews = const <ReviewEvent>[],
  }) =>
      LearnerProgress.fromReviews(
        catalog: catalog,
        content: _content(),
        completedBatchIds: completed,
        reviews: reviews,
        today: CivilDate(2026, 12, 5),
        batchesPerDay: 1,
      );

  Map<String, WritingLessonStatus> byId(LearnerProgress p) =>
      <String, WritingLessonStatus>{
        for (final s in p.writingStatuses) s.lesson.id: s
      };

  test('the first lesson opens before the first batch', () {
    final p = progress();
    final s = byId(p);
    expect(s['ja:writing:how']!.unlocked, isTrue);
    expect(s['ja:writing:dakuten']!.unlocked, isFalse);
    expect(p.suggestedLesson?.id, 'ja:writing:how');
  });

  test('a lesson opens when its batch is next, and stays open after', () {
    final reached = progress(completed: hiraganaBasic);
    expect(byId(reached)['ja:writing:dakuten']!.unlocked, isTrue);
    final passed = progress(completed: <String>{
      ...hiraganaBasic,
      'ja:hiragana:dakuten_1',
      'ja:hiragana:dakuten_2',
    });
    expect(byId(passed)['ja:writing:dakuten']!.unlocked, isTrue);
  });

  test('the suggestion moves on once a lesson is finished', () {
    final p = progress(
      completed: hiraganaBasic,
      reviews: <ReviewEvent>[_right('ja:writing:how:e1')],
    );
    expect(byId(p)['ja:writing:how']!.completed, isTrue);
    expect(p.suggestedLesson?.id, 'ja:writing:dakuten');
  });

  test('a lesson placed before a grammar lesson opens with it', () {
    expect(byId(progress())['ja:writing:particles']!.unlocked, isFalse);
    final knowsKana = progress(completed: hiraganaBasic);
    expect(byId(knowsKana)['ja:writing:particles']!.unlocked, isTrue);
  });

  test('nothing is suggested when every open lesson is finished', () {
    final p = progress(reviews: <ReviewEvent>[_right('ja:writing:how:e1')]);
    expect(p.suggestedLesson, isNull);
  });

  test('a file in the wrong list is rejected with its name', () {
    expect(
      () => _content(grammarKind: 'writing'),
      throwsA(isA<DomainError>()
          .having((e) => e.code, 'code', 'CATALOG_INVALID_FIELD')
          .having((e) => e.params['file'], 'file', 'grammar/01-wa_desu.json')),
    );
  });

  group('shipped writing lessons', () {
    final content = loadTestContent();
    final kana = JapaneseKanaCatalog.build();
    final batchIds = kana.batches.map((b) => b.id).toSet();
    final lessonIds = content.lessons.map((l) => l.id).toSet();

    test('come before a batch or lesson that exists', () {
      expect(content.writingLessons, hasLength(5));
      for (final lesson in content.writingLessons) {
        expect(
            batchIds.contains(lesson.before) ||
                lessonIds.contains(lesson.before),
            isTrue,
            reason: '${lesson.id} -> ${lesson.before}');
      }
    });

    test('carry pt-BR, en and es and explain every answer', () {
      for (final lesson in content.writingLessons) {
        for (final l in <String>['pt-BR', 'en', 'es']) {
          expect(lesson.titles[l], isNotNull, reason: lesson.id);
          for (final step in lesson.steps) {
            expect(step.body[l], isNotNull, reason: lesson.id);
          }
          for (final e in lesson.examples) {
            expect(e.translations[l], isNotNull, reason: e.sentence);
            for (final t in e.tokens) {
              expect(t.gloss[l], isNotNull, reason: t.surface);
              expect(t.reading, isNotNull, reason: t.surface);
            }
          }
          for (final e in lesson.exercises) {
            expect(e.prompt[l], isNotNull, reason: e.srsItemId);
            expect(e.why?[l], isNotNull, reason: e.srsItemId);
            if (e is MeaningExercise) {
              for (final o in e.options) {
                expect(o[l], isNotNull, reason: e.srsItemId);
              }
            }
          }
        }
      }
    });

    test('a beginner with no kana is first offered how Japanese works', () {
      final p = LearnerProgress.fromReviews(
        catalog: content.extendCatalog(kana),
        content: content,
        completedBatchIds: const <String>{},
        reviews: const <ReviewEvent>[],
        today: CivilDate(2026, 12, 5),
        batchesPerDay: 1,
      );
      expect(p.suggestedLesson?.id, 'ja:writing:how_japanese_works');
    });
  });
}
