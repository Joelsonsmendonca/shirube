import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('CivilDate local timezone math', () {
    test('computes day differences across leap years and month boundaries', () {
      final feb28 = CivilDate(2024, 2, 28);
      final mar01 = CivilDate(2024, 3, 1);
      expect(mar01.daysSince(feb28), equals(2));
      expect(feb28.addDays(2), equals(mar01));
      expect(mar01.toIsoDate(), equals('2024-03-01'));
    });

    test('parses strict YYYY-MM-DD and rejects malformed dates', () {
      expect(CivilDate.parse('2026-12-05'), equals(CivilDate(2026, 12, 5)));
      expect(
        () => CivilDate.parse('2026-02-30'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'INVALID_CIVIL_DATE')),
      );
      expect(
        () => CivilDate.parse('not-a-date'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'INVALID_CIVIL_DATE')),
      );
    });
  });

  group('FSRS-5 scheduler', () {
    final engine = FsrsEngine();

    test(
        'schedules initial review with increasing intervals for Again < Hard < Good < Easy',
        () {
      final today = CivilDate(2026, 12, 5);
      final card = FsrsCard.initial('ja:hiragana:a');

      final again = engine.review(card, FsrsRating.again, reviewedOn: today);
      final hard = engine.review(card, FsrsRating.hard, reviewedOn: today);
      final good = engine.review(card, FsrsRating.good, reviewedOn: today);
      final easy = engine.review(card, FsrsRating.easy, reviewedOn: today);

      expect(again.stability, lessThan(hard.stability));
      expect(hard.stability, lessThan(good.stability));
      expect(good.stability, lessThan(easy.stability));
      expect(good.dueDate.daysSince(today), greaterThanOrEqualTo(1));
      expect(easy.dueDate.daysSince(today),
          greaterThanOrEqualTo(good.dueDate.daysSince(today)));
    });

    test(
        'increases stability on subsequent recall and reduces stability on lapse',
        () {
      final day0 = CivilDate(2026, 12, 1);
      var card = FsrsCard.initial('ja:hiragana:i');
      card = engine.review(card, FsrsRating.good, reviewedOn: day0);

      final recallDay = card.dueDate;
      final afterGood =
          engine.review(card, FsrsRating.good, reviewedOn: recallDay);
      final afterLapse =
          engine.review(card, FsrsRating.again, reviewedOn: recallDay);

      expect(afterGood.stability, greaterThan(card.stability));
      expect(afterGood.lapses, equals(0));
      expect(afterLapse.stability, lessThan(afterGood.stability));
      expect(afterLapse.lapses, equals(1));
      expect(afterLapse.difficulty, greaterThan(afterGood.difficulty));
    });

    test('handles same-day short-term review without NaN or negative interval',
        () {
      final day0 = CivilDate(2026, 12, 5);
      final first = engine.review(
        FsrsCard.initial('ja:hiragana:u'),
        FsrsRating.again,
        reviewedOn: day0,
      );
      final second = engine.review(first, FsrsRating.good, reviewedOn: day0);

      expect(second.stability.isFinite, isTrue);
      expect(second.stability, greaterThan(0));
      expect(second.difficulty, inInclusiveRange(1.0, 10.0));
      expect(second.dueDate.daysSince(day0), greaterThanOrEqualTo(1));
    });
  });

  group('Local civil-date StreakCalculator', () {
    test(
        'counts consecutive local days and ignores multiple reviews on the same day',
        () {
      final streak = StreakCalculator.compute(
        reviewDates: <CivilDate>[
          CivilDate(2026, 12, 3),
          CivilDate(2026, 12, 4),
          CivilDate(2026, 12, 4),
          CivilDate(2026, 12, 5),
        ],
        today: CivilDate(2026, 12, 5),
      );

      expect(streak.currentDays, equals(3));
      expect(streak.longestDays, equals(3));
      expect(streak.completedToday, isTrue);
    });

    test('does not wipe streak when device clock rolls backward', () {
      final streak = StreakCalculator.compute(
        reviewDates: <CivilDate>[
          CivilDate(2026, 12, 3),
          CivilDate(2026, 12, 4),
          CivilDate(2026, 12, 5),
        ],
        today: CivilDate(2026, 12, 4),
      );

      expect(streak.currentDays, equals(3));
      expect(streak.longestDays, equals(3));
      expect(streak.completedToday, isTrue);
    });

    test(
        'preserves streak when yesterday was completed and today is still in progress',
        () {
      final streak = StreakCalculator.compute(
        reviewDates: <CivilDate>[
          CivilDate(2026, 12, 3),
          CivilDate(2026, 12, 4),
        ],
        today: CivilDate(2026, 12, 5),
      );

      expect(streak.currentDays, equals(2));
      expect(streak.completedToday, isFalse);
    });
  });

  group('Append-only ReviewLog and deterministic SyncReducer', () {
    test('generates unique client UUIDv4 reviewIds for append-only events', () {
      final first = ReviewEvent.create(
        itemId: 'ja:hiragana:a',
        rating: FsrsRating.good,
        localDate: CivilDate(2026, 12, 5),
        recordedAtUtc: DateTime.utc(2026, 12, 5, 6, 0),
        deviceId: 'phone-s25',
      );
      final second = ReviewEvent.create(
        itemId: 'ja:hiragana:a',
        rating: FsrsRating.good,
        localDate: CivilDate(2026, 12, 5),
        recordedAtUtc: DateTime.utc(2026, 12, 5, 6, 1),
        deviceId: 'phone-s25',
      );

      expect(first.reviewId, isNot(equals(second.reviewId)));
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(first.reviewId),
        isTrue,
      );
    });

    test(
        'merges simultaneous offline device logs idempotently without losing reviews',
        () {
      final phoneReviews = <ReviewEvent>[
        ReviewEvent(
          reviewId: '11111111-1111-4111-8111-111111111111',
          itemId: 'ja:hiragana:a',
          rating: FsrsRating.good,
          localDate: CivilDate(2026, 12, 1),
          recordedAtUtc: DateTime.utc(2026, 12, 1, 12, 0),
          deviceId: 'phone-s25',
        ),
        ReviewEvent(
          reviewId: '22222222-2222-4222-8222-222222222222',
          itemId: 'ja:hiragana:i',
          rating: FsrsRating.hard,
          localDate: CivilDate(2026, 12, 2),
          recordedAtUtc: DateTime.utc(2026, 12, 2, 14, 0),
          deviceId: 'phone-s25',
        ),
      ];

      final pcReviews = <ReviewEvent>[
        // Duplicate of first event re-sent on retry
        phoneReviews.first,
        ReviewEvent(
          reviewId: '33333333-3333-4333-8333-333333333333',
          itemId: 'ja:hiragana:a',
          rating: FsrsRating.good,
          localDate: CivilDate(2026, 12, 4),
          recordedAtUtc: DateTime.utc(2026, 12, 4, 18, 0),
          deviceId: 'linux-desktop',
        ),
      ];

      final mergedA = SyncReducer.mergeLogs(phoneReviews, pcReviews);
      final mergedB = SyncReducer.mergeLogs(pcReviews, phoneReviews);

      expect(mergedA.length, equals(3));
      expect(mergedA.map((e) => e.reviewId),
          equals(mergedB.map((e) => e.reviewId)));

      final cardsA = SyncReducer.rebuildCards(mergedA);
      final cardsB = SyncReducer.rebuildCards(mergedB);

      expect(cardsA['ja:hiragana:a']!.reps, equals(2));
      expect(cardsA['ja:hiragana:a']!.stability,
          equals(cardsB['ja:hiragana:a']!.stability));
      expect(cardsA['ja:hiragana:i']!.reps, equals(1));
    });
  });
}
