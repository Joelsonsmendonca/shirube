import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

ReviewEvent _review(String id, String date, FsrsRating rating) => ReviewEvent(
      reviewId: id,
      itemId: 'ja:hiragana:a',
      rating: rating,
      localDate: CivilDate.parse(date),
      recordedAtUtc: DateTime.utc(2026, 12, 1, 12),
      deviceId: 'test',
    );

void main() {
  final today = CivilDate.parse('2026-12-14');

  test('lists one entry per day, oldest first, ending today', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[],
      today: today,
      windowDays: 7,
    );

    expect(activity.days, hasLength(7));
    expect(activity.days.first.date, CivilDate.parse('2026-12-08'));
    expect(activity.days.last.date, today);
    expect(activity.days.every((d) => d.reviews == 0), isTrue);
  });

  test('counts several reviews on the same local day', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[
        _review('1', '2026-12-13', FsrsRating.good),
        _review('2', '2026-12-13', FsrsRating.again),
        _review('3', '2026-12-14', FsrsRating.easy),
      ],
      today: today,
      windowDays: 7,
    );

    expect(activity.days[5].reviews, 2);
    expect(activity.days[6].reviews, 1);
    expect(activity.activeDays, 2);
    expect(activity.windowReviews, 3);
  });

  test('a review older than the window counts in the total only', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[
        _review('1', '2026-11-01', FsrsRating.good),
        _review('2', '2026-12-14', FsrsRating.good),
      ],
      today: today,
      windowDays: 7,
    );

    expect(activity.totalReviews, 2);
    expect(activity.windowReviews, 1);
    expect(activity.activeDays, 1);
  });

  test('accuracy is the share of reviews that were not forgotten', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[
        _review('1', '2026-12-14', FsrsRating.again),
        _review('2', '2026-12-14', FsrsRating.hard),
        _review('3', '2026-12-13', FsrsRating.good),
        _review('4', '2026-12-13', FsrsRating.easy),
      ],
      today: today,
      windowDays: 7,
    );

    expect(activity.accuracy, 0.75);
  });

  test('accuracy is unknown when nothing was reviewed in the window', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[_review('1', '2026-11-01', FsrsRating.good)],
      today: today,
      windowDays: 7,
    );

    expect(activity.accuracy, isNull);
  });

  test('the same review pushed twice is counted once', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[
        _review('1', '2026-12-14', FsrsRating.good),
        _review('1', '2026-12-14', FsrsRating.good),
      ],
      today: today,
      windowDays: 7,
    );

    expect(activity.totalReviews, 1);
  });

  test('a review dated after today does not crash or count in the window', () {
    final activity = StudyActivity.compute(
      reviews: <ReviewEvent>[_review('1', '2026-12-20', FsrsRating.good)],
      today: today,
      windowDays: 7,
    );

    expect(activity.windowReviews, 0);
    expect(activity.totalReviews, 1);
  });

  test('a window shorter than one day is rejected', () {
    expect(
      () => StudyActivity.compute(
        reviews: <ReviewEvent>[],
        today: today,
        windowDays: 0,
      ),
      throwsA(isA<DomainError>()),
    );
  });
}
