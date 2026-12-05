import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

void main() {
  final content = loadTestContent();
  final catalog = content.extendCatalog(JapaneseKanaCatalog.build());
  final today = CivilDate.parse('2026-12-05');

  ReviewEvent review(String itemId, FsrsRating rating, String date) =>
      ReviewEvent.create(
        itemId: itemId,
        rating: rating,
        localDate: CivilDate.parse(date),
        recordedAtUtc: DateTime.utc(2026, 12, 5),
        deviceId: 'test',
      );

  LearnerProgress progress({
    Set<String> completed = const <String>{},
    List<ReviewEvent> reviews = const <ReviewEvent>[],
  }) =>
      LearnerProgress.fromReviews(
        catalog: catalog,
        content: content,
        completedBatchIds: completed,
        reviews: reviews,
        today: today,
        batchesPerDay: 1,
      );

  test('a fresh learner is at hiragana with nothing learned', () {
    final p = progress();
    expect(p.studyPath.current.kind, StudyStageKind.hiragana);
    expect(p.learnedItems, isEmpty);
    expect(p.unlockedWords, isEmpty);
    expect(p.reviewsToday, 0);
    expect(p.dailyGoal.newTarget, LearnerProgress.batchSize);
  });

  test('a completed batch or a reviewed kana both count as learned', () {
    final p = progress(
      completed: <String>{'ja:hiragana:row_a'},
      reviews: <ReviewEvent>[
        review('ja:hiragana:ka', FsrsRating.good, '2026-12-05'),
      ],
    );
    expect(p.knownSymbols, containsAll(<String>['あ', 'い', 'う', 'え', 'お', 'か']));
    expect(p.unlockedWords.map((w) => w.text), contains('あい'));
    expect(p.reviewsToday, 1);
    expect(p.dailyGoal.newLearnedToday, 1);
  });

  test('the weakest items are the ones forgotten most', () {
    final p = progress(reviews: <ReviewEvent>[
      review('ja:hiragana:a', FsrsRating.good, '2026-12-01'),
      review('ja:hiragana:i', FsrsRating.good, '2026-12-01'),
      review('ja:hiragana:i', FsrsRating.again, '2026-12-03'),
    ]);
    expect(p.weakItemIds.first, 'ja:hiragana:i');
  });

  test('kanji open only once every kana batch is completed', () {
    final kana = <String>{
      for (final b in catalog.batches)
        if (b.script != 'kanji') b.id,
    };
    expect(progress().kanjiOpen, isFalse);
    expect(progress(completed: kana).kanjiOpen, isTrue);
  });
}
