import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

ReviewEvent _review(String id, String item, String date, FsrsRating rating) =>
    ReviewEvent(
      reviewId: id,
      itemId: item,
      rating: rating,
      localDate: CivilDate.parse(date),
      recordedAtUtc: DateTime.utc(2026, 12, 1, 12),
      deviceId: 'test',
    );

void main() {
  final today = CivilDate.parse('2026-12-14');

  List<String> ids(List<ReviewEvent> reviews, {int days = 7, int limit = 10}) =>
      RecentMistakes.itemIds(
        reviews: reviews,
        today: today,
        days: days,
        limit: limit,
      );

  test('only forgotten reviews count, hard and good do not', () {
    expect(
      ids(<ReviewEvent>[
        _review('1', 'a', '2026-12-14', FsrsRating.again),
        _review('2', 'b', '2026-12-14', FsrsRating.hard),
        _review('3', 'c', '2026-12-14', FsrsRating.good),
      ]),
      <String>['a'],
    );
  });

  test('the most recent mistake comes first', () {
    expect(
      ids(<ReviewEvent>[
        _review('1', 'old', '2026-12-10', FsrsRating.again),
        _review('2', 'new', '2026-12-13', FsrsRating.again),
      ]),
      <String>['new', 'old'],
    );
  });

  test('an item missed twice is listed once', () {
    expect(
      ids(<ReviewEvent>[
        _review('1', 'a', '2026-12-10', FsrsRating.again),
        _review('2', 'a', '2026-12-13', FsrsRating.again),
      ]),
      <String>['a'],
    );
  });

  test('an item that was missed and then remembered is no longer a mistake',
      () {
    expect(
      ids(<ReviewEvent>[
        _review('1', 'a', '2026-12-10', FsrsRating.again),
        _review('2', 'a', '2026-12-12', FsrsRating.good),
      ]),
      isEmpty,
    );
  });

  test('mistakes older than the window are ignored', () {
    expect(
      ids(<ReviewEvent>[_review('1', 'a', '2026-12-07', FsrsRating.again)]),
      isEmpty,
    );
    expect(
      ids(<ReviewEvent>[_review('1', 'a', '2026-12-08', FsrsRating.again)]),
      <String>['a'],
    );
  });

  test('reviews dated in the future are ignored', () {
    expect(
      ids(<ReviewEvent>[_review('1', 'a', '2026-12-20', FsrsRating.again)]),
      isEmpty,
    );
  });

  test('the list is cut at the limit, keeping the most recent', () {
    expect(
      ids(<ReviewEvent>[
        _review('1', 'a', '2026-12-10', FsrsRating.again),
        _review('2', 'b', '2026-12-11', FsrsRating.again),
        _review('3', 'c', '2026-12-12', FsrsRating.again),
      ], limit: 2),
      <String>['c', 'b'],
    );
  });

  test('a duplicated review id does not change the outcome', () {
    expect(
      ids(<ReviewEvent>[
        _review('1', 'a', '2026-12-13', FsrsRating.again),
        _review('1', 'a', '2026-12-13', FsrsRating.again),
      ]),
      <String>['a'],
    );
  });

  test('a window or limit below one is rejected', () {
    expect(() => ids(<ReviewEvent>[], days: 0), throwsA(isA<DomainError>()));
    expect(() => ids(<ReviewEvent>[], limit: 0), throwsA(isA<DomainError>()));
  });

  test('two reviews at the same instant resolve the way the scheduler does',
      () {
    ReviewEvent at(String id, FsrsRating rating) => ReviewEvent(
          reviewId: id,
          itemId: 'a',
          rating: rating,
          localDate: CivilDate.parse('2026-12-14'),
          recordedAtUtc: DateTime.utc(2026, 12, 14, 9),
          deviceId: 'test',
        );

    // Same date and timestamp: the lower review id counts as earlier, so the
    // later "good" wins whatever order the log was read in.
    final forward = <ReviewEvent>[
      at('r1', FsrsRating.again),
      at('r2', FsrsRating.good),
    ];

    expect(ids(forward), isEmpty);
    expect(ids(forward.reversed.toList()), isEmpty);
  });
}
