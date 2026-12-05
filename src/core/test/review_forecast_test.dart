import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

FsrsCard _due(String id, CivilDate due) =>
    FsrsCard.initial(id, availableOn: due);

void main() {
  final today = CivilDate(2026, 12, 5);

  group('ReviewForecast', () {
    test('with no cards there is nothing due and no next review', () {
      final f = ReviewForecast.compute(cards: const <FsrsCard>[], today: today);
      expect(f.dueToday, 0);
      expect(f.nextDate, isNull);
      expect(f.nextCount, 0);
      expect(f.daysUntilNext, isNull);
    });

    test('counts overdue cards as due today', () {
      final f = ReviewForecast.compute(cards: <FsrsCard>[
        _due('a', CivilDate(2026, 12, 3)),
        _due('b', today),
        _due('c', CivilDate(2026, 12, 9)),
      ], today: today);
      expect(f.dueToday, 2);
      expect(f.nextDate, isNull);
    });

    test('when nothing is due, reports the earliest future day and its count',
        () {
      final f = ReviewForecast.compute(cards: <FsrsCard>[
        _due('a', CivilDate(2026, 12, 8)),
        _due('b', CivilDate(2026, 12, 6)),
        _due('c', CivilDate(2026, 12, 6)),
      ], today: today);
      expect(f.dueToday, 0);
      expect(f.nextDate, CivilDate(2026, 12, 6));
      expect(f.nextCount, 2);
      expect(f.daysUntilNext, 1);
    });

    test('a clock moved back counts against the local today it reports', () {
      final f = ReviewForecast.compute(cards: <FsrsCard>[
        _due('a', CivilDate(2026, 12, 5)),
      ], today: CivilDate(2026, 12, 1));
      expect(f.dueToday, 0);
      expect(f.nextDate, CivilDate(2026, 12, 5));
      expect(f.nextCount, 1);
      expect(f.daysUntilNext, 4);
    });
  });

  group('AutoUpdateCheckSchedule', () {
    test('checks when it never checked before', () {
      expect(AutoUpdateCheckSchedule.isDue(lastCheckedOn: null, today: today),
          isTrue);
    });

    test('checks at most once per local day', () {
      expect(AutoUpdateCheckSchedule.isDue(lastCheckedOn: today, today: today),
          isFalse);
      expect(
          AutoUpdateCheckSchedule.isDue(
              lastCheckedOn: CivilDate(2026, 12, 4), today: today),
          isTrue);
    });

    test('a clock moved back does not trigger extra checks', () {
      expect(
          AutoUpdateCheckSchedule.isDue(
              lastCheckedOn: CivilDate(2026, 12, 7), today: today),
          isFalse);
    });
  });
}
