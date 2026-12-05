import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:shirube_mcp/shirube_mcp.dart';
import 'package:test/test.dart';

void main() {
  final content = loadCatalog('../core/assets/catalog');
  final today = CivilDate.parse('2026-12-05');

  ProgressReport report({
    Set<String> completed = const <String>{'ja:hiragana:row_a'},
    List<ReviewEvent> reviews = const <ReviewEvent>[],
    String locale = 'pt-BR',
  }) => ProgressReport(
    snapshot: LearnerSnapshot(
      completedBatchIds: completed,
      reviews: reviews,
      uiLocale: locale,
      batchesPerDay: 1,
    ),
    content: content,
    today: today,
  );

  ReviewEvent review(String id, FsrsRating rating, String date) => ReviewEvent(
    reviewId: '$id-$date-${rating.value}',
    itemId: id,
    rating: rating,
    localDate: CivilDate.parse(date),
    recordedAtUtc: DateTime.utc(2026, 12, 5),
    deviceId: 'local',
  );

  test('the study path names the current stage and every stage', () {
    final path = report().studyPath();
    expect(path['currentStage'], 'hiragana');
    final stages = path['stages']! as List<Object?>;
    expect(stages, hasLength(5));
    expect(stages.first, containsPair('done', 5));
  });

  test('kana lists what was learned and the weakest first', () {
    final kana = report(
      reviews: <ReviewEvent>[
        review('ja:hiragana:ka', FsrsRating.good, '2026-12-01'),
        review('ja:hiragana:ka', FsrsRating.again, '2026-12-03'),
      ],
    ).kana();
    final learned = (kana['learned']! as List<Object?>).map(
      (k) => (k! as Map<String, Object?>)['symbol'],
    );
    expect(learned, containsAll(<String>['あ', 'い', 'う', 'え', 'お', 'か']));
    final weakest = kana['weakest']! as List<Object?>;
    expect((weakest.first! as Map<String, Object?>)['symbol'], 'か');
  });

  test('reviews today counts today only and the reviews due now', () {
    final r = report(
      reviews: <ReviewEvent>[
        review('ja:hiragana:a', FsrsRating.good, '2026-12-05'),
        review('ja:hiragana:i', FsrsRating.good, '2026-11-20'),
      ],
    ).reviewsToday();
    expect(r['today'], '2026-12-05');
    expect(r['reviewedToday'], 1);
    expect(r['dueNow'], isA<int>());
    expect(r['streakDays'], 1);
  });

  test('unlocked words and lessons come in the app language', () {
    final unlocked = report(locale: 'es').unlockedContent();
    final words = unlocked['words']! as List<Object?>;
    expect(
      words,
      contains(
        equals(<String, Object?>{
          'text': 'あい',
          'reading': 'ai',
          'meaning': (content.words.firstWhere(
            (w) => w.text == 'あい',
          )).translationFor('es'),
        }),
      ),
    );
    final lessons = unlocked['grammarLessons']! as List<Object?>;
    expect(lessons, hasLength(20));
    expect(
      (lessons.first! as Map<String, Object?>).keys,
      containsAll(<String>['title', 'unlocked', 'completed', 'missingKana']),
    );
  });

  test('the daily goal reports what is left for today', () {
    final goal = report().dailyGoal();
    expect(goal['newTarget'], 5);
    expect(goal['met'], isFalse);
  });

  test('no report carries device names or review ids', () {
    final r = report(
      reviews: <ReviewEvent>[
        review('ja:hiragana:a', FsrsRating.good, '2026-12-05'),
      ],
    );
    final all = jsonEncode(<Object?>[
      r.studyPath(),
      r.kana(),
      r.reviewsToday(),
      r.unlockedContent(),
      r.dailyGoal(),
    ]);
    expect(all, isNot(contains('local')));
    expect(all, isNot(contains('reviewId')));
    expect(all, isNot(contains('ja:hiragana:a-2026')));
  });
}
