import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

String _lesson(String kind, String slug, {List<String>? teaches}) =>
    jsonEncode(<String, Object?>{
      'schemaVersion': 2,
      'lesson': <String, Object?>{
        'id': 'ja:$kind:$slug',
        'language': 'ja',
        'kind': kind,
        'level': 'pre-n5',
        'order': 1,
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
            'sentence': 'あ',
            'options': <String>['あ', 'い'],
            'answer': 'あ',
          },
        ],
        if (kind == 'writing') 'before': 'ja:hiragana:row_a',
        if (teaches != null) 'teaches': teaches,
      },
    });

final _today = CivilDate(2026, 12, 5);

ReviewEvent _right(String id, CivilDate on) => ReviewEvent.create(
      itemId: id,
      rating: FsrsRating.good,
      localDate: on,
      recordedAtUtc: DateTime.utc(on.year, on.month, on.day, 12),
      deviceId: 'test',
    );

void main() {
  final catalog = JapaneseKanaCatalog.build();
  final content = StudyContent.parse(
    indexJson: jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'words': <String>['words/a.json'],
      'grammar': <String>['grammar/01-g.json'],
      'writing': <String>['writing/01-tsu.json'],
      'kanji': <String>[],
    }),
    files: <String, String>{
      'words/a.json': jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'words': <Object?>[
          for (final (slug, text) in <(String, String)>[
            ('ai', 'あい'),
            ('atta', 'あった'),
          ])
            <String, Object?>{
              'id': 'ja:word:$slug',
              'language': 'ja',
              'script': 'hiragana',
              'text': text,
              'reading': slug,
              'translations': _loc(slug),
            },
        ],
      }),
      'grammar/01-g.json': _lesson('grammar', 'g'),
      'writing/01-tsu.json': _lesson('writing', 'tsu', teaches: <String>['っ']),
    },
  );
  final vowels = catalog.batches.first.id;

  LearnerProgress progress(List<ReviewEvent> reviews) =>
      LearnerProgress.fromReviews(
        catalog: catalog,
        content: content,
        completedBatchIds: <String>{vowels, 'ja:hiragana:row_ta'},
        reviews: reviews,
        today: _today,
        batchesPerDay: 1,
      );

  test('a word with っ waits for the lesson that teaches っ', () {
    final before = progress(const <ReviewEvent>[]);
    expect(before.unlockedWords.map((w) => w.id), <String>['ja:word:ai']);
    final after = progress(<ReviewEvent>[_right('ja:writing:tsu:e1', _today)]);
    expect(after.unlockedWords.map((w) => w.id),
        <String>['ja:word:ai', 'ja:word:atta']);
  });

  test('finishing a lesson today meets the new-study part of the goal', () {
    expect(progress(const <ReviewEvent>[]).dailyGoal.newDone, isFalse);
    expect(
        progress(<ReviewEvent>[_right('ja:grammar:g:e1', _today)])
            .dailyGoal
            .newDone,
        isTrue);
  });

  test('a lesson finished on an earlier day does not count today', () {
    final p =
        progress(<ReviewEvent>[_right('ja:grammar:g:e1', _today.addDays(-1))]);
    expect(p.dailyGoal.newDone, isFalse);
  });

  test('the goal waits for words and lesson answers that are due', () {
    final p = progress(<ReviewEvent>[
      _right('ja:word:ai', _today.addDays(-30)),
    ]);
    expect(p.reviewPlan.tasks.whereType<WordTask>(), hasLength(1));
    expect(p.dailyGoal.dueToday, p.reviewPlan.dueCount);
    expect(p.dailyGoal.reviewsCleared, isFalse);
  });

  test('writing only drops words from the goal', () {
    final p = LearnerProgress.fromReviews(
      catalog: catalog,
      content: content,
      completedBatchIds: <String>{vowels},
      reviews: <ReviewEvent>[_right('ja:word:ai', _today.addDays(-30))],
      today: _today,
      batchesPerDay: 1,
      writingOnly: true,
    );
    expect(p.reviewPlan.tasks, isEmpty);
    expect(p.dailyGoal.reviewsCleared, isTrue);
  });
}
