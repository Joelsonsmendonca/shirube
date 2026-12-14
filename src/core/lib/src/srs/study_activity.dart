import '../errors/domain_error.dart';
import 'civil_date.dart';
import 'fsrs.dart';
import 'review_log.dart';

class DayActivity {
  const DayActivity({required this.date, required this.reviews});

  final CivilDate date;
  final int reviews;
}

/// Reading of the review log over the last [days]. It only looks at the
/// civil `localDate` stored on each review, so a timezone change or a clock
/// rollback never moves a review to another day.
class StudyActivity {
  const StudyActivity({
    required this.days,
    required this.totalReviews,
    required this.windowReviews,
    required this.activeDays,
    required this.accuracy,
  });

  final List<DayActivity> days;
  final int totalReviews;
  final int windowReviews;
  final int activeDays;

  /// Share of window reviews that were not "again"; null with no reviews.
  final double? accuracy;

  static StudyActivity compute({
    required List<ReviewEvent> reviews,
    required CivilDate today,
    int windowDays = 28,
  }) {
    if (windowDays < 1) {
      throw DomainError('INVALID_ACTIVITY_WINDOW', <String, Object?>{
        'windowDays': windowDays,
      });
    }
    final unique = <String, ReviewEvent>{
      for (final review in reviews) review.reviewId: review,
    };
    final start = today.addDays(-(windowDays - 1));
    final perDay = <CivilDate, int>{};
    var remembered = 0;
    var windowReviews = 0;
    for (final review in unique.values) {
      if (review.localDate < start || review.localDate > today) continue;
      windowReviews++;
      perDay.update(review.localDate, (n) => n + 1, ifAbsent: () => 1);
      if (review.rating != FsrsRating.again) remembered++;
    }
    return StudyActivity(
      days: <DayActivity>[
        for (var i = 0; i < windowDays; i++)
          DayActivity(
            date: start.addDays(i),
            reviews: perDay[start.addDays(i)] ?? 0,
          ),
      ],
      totalReviews: unique.length,
      windowReviews: windowReviews,
      activeDays: perDay.length,
      accuracy: windowReviews == 0 ? null : remembered / windowReviews,
    );
  }
}
