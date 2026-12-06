import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('Offline smart daily ReminderScheduler', () {
    const prefs = ReminderPreferences(
      enabled: true,
      hour: 20,
      minute: 0,
      activeWeekdays: <int>{1, 2, 3, 4, 5, 6, 7},
    );

    test(
        'schedules for today when session is not yet completed and reminder time is upcoming',
        () {
      final decision = ReminderScheduler.computeNext(
        preferences: prefs,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5), // Saturday (weekday 6)
          hour: 18,
          minute: 30,
        ),
        completedToday: false,
        permissionGranted: true,
      );

      expect(decision.action, equals(ReminderAction.schedule));
      expect(decision.cancelTodayPending, isFalse);
      expect(decision.triggerDate, equals(CivilDate(2026, 12, 5)));
      expect(decision.hour, equals(20));
      expect(decision.minute, equals(0));
    });

    test(
        'cancels today reminder and reschedules for next eligible day once session completes',
        () {
      final decision = ReminderScheduler.computeNext(
        preferences: prefs,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5),
          hour: 18,
          minute: 30,
        ),
        completedToday: true,
        permissionGranted: true,
      );

      expect(decision.action, equals(ReminderAction.schedule));
      expect(decision.cancelTodayPending, isTrue);
      expect(decision.triggerDate, equals(CivilDate(2026, 12, 6)));
    });

    test('skips inactive weekdays cleanly', () {
      const weekdaysOnly = ReminderPreferences(
        enabled: true,
        hour: 9,
        minute: 15,
        activeWeekdays: <int>{1, 2, 3, 4, 5}, // Mon-Fri
      );

      // 2026-12-05 is Saturday -> next eligible is Monday 2026-12-07.
      final decision = ReminderScheduler.computeNext(
        preferences: weekdaysOnly,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5),
          hour: 8,
          minute: 0,
        ),
        completedToday: false,
        permissionGranted: true,
      );

      expect(decision.action, equals(ReminderAction.schedule));
      expect(decision.triggerDate, equals(CivilDate(2026, 12, 7)));
    });

    test('degrades gracefully without throwing when OS permission is denied',
        () {
      final decision = ReminderScheduler.computeNext(
        preferences: prefs,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5),
          hour: 10,
          minute: 0,
        ),
        completedToday: false,
        permissionGranted: false,
      );

      expect(decision.action, equals(ReminderAction.permissionDenied));
      expect(decision.triggerDate, isNull);
    });

    test(
        'does not duplicate reminder when local clock rolls backward after scheduling',
        () {
      final decision = ReminderScheduler.computeNext(
        preferences: prefs,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5),
          hour: 19,
          minute: 0,
        ),
        completedToday: false,
        permissionGranted: true,
        lastCompletedDate: CivilDate(2026, 12, 6), // clock moved back 1 day
      );

      expect(decision.action, equals(ReminderAction.schedule));
      expect(decision.cancelTodayPending, isTrue);
      expect(decision.triggerDate, equals(CivilDate(2026, 12, 7)));
    });

    test(
        'computeUpcoming returns a rolling 7-day window starting from the first eligible day',
        () {
      final dates = ReminderScheduler.computeUpcomingDates(
        preferences: prefs,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5),
          hour: 18,
          minute: 0,
        ),
        completedToday: true,
        permissionGranted: true,
        count: 7,
      );

      expect(dates, hasLength(7));
      expect(dates.first, equals(CivilDate(2026, 12, 6)));
      expect(dates.last, equals(CivilDate(2026, 12, 12)));
    });

    test('computeUpcoming skips inactive weekdays across multiple weeks', () {
      const weekdaysOnly = ReminderPreferences(
        enabled: true,
        hour: 9,
        minute: 0,
        activeWeekdays: <int>{1, 3, 5}, // Mon, Wed, Fri
      );

      final dates = ReminderScheduler.computeUpcomingDates(
        preferences: weekdaysOnly,
        nowLocal: LocalWallClock(
          date: CivilDate(2026, 12, 5), // Saturday
          hour: 8,
          minute: 0,
        ),
        completedToday: false,
        permissionGranted: true,
        count: 4,
      );

      expect(
        dates,
        equals(<CivilDate>[
          CivilDate(2026, 12, 7), // Mon
          CivilDate(2026, 12, 9), // Wed
          CivilDate(2026, 12, 11), // Fri
          CivilDate(2026, 12, 14), // Mon
        ]),
      );
    });

    test('computeUpcoming returns empty list when disabled or denied', () {
      expect(
        ReminderScheduler.computeUpcomingDates(
          preferences: prefs,
          nowLocal: LocalWallClock(
            date: CivilDate(2026, 12, 5),
            hour: 10,
            minute: 0,
          ),
          completedToday: false,
          permissionGranted: false,
          count: 7,
        ),
        isEmpty,
      );
    });
  });
}
