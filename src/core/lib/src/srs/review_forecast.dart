import 'civil_date.dart';
import 'fsrs.dart';

class ReviewForecast {
  const ReviewForecast({
    required this.dueToday,
    required this.nextDate,
    required this.nextCount,
    required this.daysUntilNext,
  });

  /// [today] must be the user's local civil date: due dates are civil dates,
  /// so comparing against a UTC day would shift reviews across midnight.
  factory ReviewForecast.compute({
    required Iterable<FsrsCard> cards,
    required CivilDate today,
  }) {
    var dueToday = 0;
    CivilDate? nextDate;
    var nextCount = 0;
    for (final card in cards) {
      final due = card.dueDate;
      if (due <= today) {
        dueToday++;
      } else if (nextDate == null || due.compareTo(nextDate) < 0) {
        nextDate = due;
        nextCount = 1;
      } else if (due == nextDate) {
        nextCount++;
      }
    }
    if (dueToday > 0) {
      return ReviewForecast(
        dueToday: dueToday,
        nextDate: null,
        nextCount: 0,
        daysUntilNext: null,
      );
    }
    return ReviewForecast(
      dueToday: 0,
      nextDate: nextDate,
      nextCount: nextCount,
      daysUntilNext: nextDate?.daysSince(today),
    );
  }

  final int dueToday;
  final CivilDate? nextDate;
  final int nextCount;
  final int? daysUntilNext;
}
