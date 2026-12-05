import 'package:meta/meta.dart';

import 'civil_date.dart';

@immutable
class StreakSummary {
  const StreakSummary({
    required this.currentDays,
    required this.longestDays,
    required this.completedToday,
    required this.lastActiveDate,
  });

  final int currentDays;
  final int longestDays;
  final bool completedToday;
  final CivilDate? lastActiveDate;
}

class StreakCalculator {
  static StreakSummary compute({
    required Iterable<CivilDate> reviewDates,
    required CivilDate today,
  }) {
    final uniqueDays = reviewDates.toSet().toList()..sort();
    if (uniqueDays.isEmpty) {
      return const StreakSummary(
        currentDays: 0,
        longestDays: 0,
        completedToday: false,
        lastActiveDate: null,
      );
    }

    var longest = 1;
    var run = 1;
    for (var i = 1; i < uniqueDays.length; i++) {
      if (uniqueDays[i].daysSince(uniqueDays[i - 1]) == 1) {
        run += 1;
        if (run > longest) {
          longest = run;
        }
      } else {
        run = 1;
      }
    }

    final latest = uniqueDays.last;
    // If the device clock rolled backward below the latest recorded study day,
    // anchor on the latest recorded day so streaks are never wiped.
    final effectiveToday = latest > today ? latest : today;
    final completedToday = uniqueDays.contains(effectiveToday);

    final gap = effectiveToday.daysSince(latest);
    var current = 0;
    if (gap <= 1) {
      current = 1;
      for (var i = uniqueDays.length - 1; i > 0; i--) {
        if (uniqueDays[i].daysSince(uniqueDays[i - 1]) == 1) {
          current += 1;
        } else {
          break;
        }
      }
    }

    return StreakSummary(
      currentDays: current,
      longestDays: longest,
      completedToday: completedToday,
      lastActiveDate: latest,
    );
  }
}
