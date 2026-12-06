import 'package:meta/meta.dart';

import '../srs/civil_date.dart';

@immutable
class LocalWallClock {
  const LocalWallClock({
    required this.date,
    required this.hour,
    required this.minute,
  });

  final CivilDate date;
  final int hour;
  final int minute;

  int get minutesSinceMidnight => hour * 60 + minute;
}

@immutable
class ReminderPreferences {
  const ReminderPreferences({
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.activeWeekdays,
  });

  final bool enabled;
  final int hour;
  final int minute;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday.
  final Set<int> activeWeekdays;

  int get targetMinutes => hour * 60 + minute;
}

enum ReminderAction {
  disabled,
  permissionDenied,
  schedule,
}

@immutable
class ReminderScheduleDecision {
  const ReminderScheduleDecision({
    required this.action,
    required this.cancelTodayPending,
    required this.triggerDate,
    required this.hour,
    required this.minute,
  });

  final ReminderAction action;
  final bool cancelTodayPending;
  final CivilDate? triggerDate;
  final int? hour;
  final int? minute;
}

/// Pure local-timezone daily reminder scheduler (100% offline).
class ReminderScheduler {
  static ReminderScheduleDecision computeNext({
    required ReminderPreferences preferences,
    required LocalWallClock nowLocal,
    required bool completedToday,
    required bool permissionGranted,
    CivilDate? lastCompletedDate,
  }) {
    if (!preferences.enabled || preferences.activeWeekdays.isEmpty) {
      return const ReminderScheduleDecision(
        action: ReminderAction.disabled,
        cancelTodayPending: true,
        triggerDate: null,
        hour: null,
        minute: null,
      );
    }

    if (!permissionGranted) {
      return const ReminderScheduleDecision(
        action: ReminderAction.permissionDenied,
        cancelTodayPending: false,
        triggerDate: null,
        hour: null,
        minute: null,
      );
    }

    // Protect against device clock rolling backward past a day already completed.
    final clockRolledBack =
        lastCompletedDate != null && lastCompletedDate > nowLocal.date;
    final alreadyDone = completedToday ||
        clockRolledBack ||
        (lastCompletedDate != null && lastCompletedDate == nowLocal.date);

    final anchorDate = clockRolledBack ? lastCompletedDate : nowLocal.date;
    final targetPassedToday = !clockRolledBack &&
        nowLocal.minutesSinceMidnight >= preferences.targetMinutes;

    var candidate =
        (alreadyDone || targetPassedToday) ? anchorDate.addDays(1) : anchorDate;

    for (var step = 0; step < 7; step++) {
      if (preferences.activeWeekdays.contains(candidate.weekday)) {
        return ReminderScheduleDecision(
          action: ReminderAction.schedule,
          cancelTodayPending: alreadyDone,
          triggerDate: candidate,
          hour: preferences.hour,
          minute: preferences.minute,
        );
      }
      candidate = candidate.addDays(1);
    }

    return const ReminderScheduleDecision(
      action: ReminderAction.disabled,
      cancelTodayPending: true,
      triggerDate: null,
      hour: null,
      minute: null,
    );
  }

  /// Returns up to [count] upcoming eligible local civil dates starting at the
  /// first eligible day from [computeNext], so OS notifications keep firing
  /// across multiple days even if the user does not reopen the app.
  static List<CivilDate> computeUpcomingDates({
    required ReminderPreferences preferences,
    required LocalWallClock nowLocal,
    required bool completedToday,
    required bool permissionGranted,
    CivilDate? lastCompletedDate,
    int count = 7,
  }) {
    if (count <= 0) return const <CivilDate>[];
    final first = computeNext(
      preferences: preferences,
      nowLocal: nowLocal,
      completedToday: completedToday,
      permissionGranted: permissionGranted,
      lastCompletedDate: lastCompletedDate,
    );
    if (first.action != ReminderAction.schedule || first.triggerDate == null) {
      return const <CivilDate>[];
    }
    final dates = <CivilDate>[];
    var cursor = first.triggerDate!;
    // Bound search so an invalid activeWeekdays set can never loop indefinitely.
    for (var steps = 0; steps < count * 7 && dates.length < count; steps++) {
      if (preferences.activeWeekdays.contains(cursor.weekday)) {
        dates.add(cursor);
      }
      cursor = cursor.addDays(1);
    }
    return dates;
  }
}
