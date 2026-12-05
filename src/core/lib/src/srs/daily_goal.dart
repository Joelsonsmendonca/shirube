import 'civil_date.dart';
import 'review_log.dart';

class DailyGoal {
  const DailyGoal({
    required this.dueToday,
    required this.newLearnedToday,
    required this.newTarget,
    this.lessonFinishedToday = false,
  });

  /// [today] is the local civil date. An item counts as learned today only when
  /// its first review falls on today, so a clock moved back never counts
  /// reviews dated in the "future" and midnight starts a fresh goal.
  factory DailyGoal.compute({
    required Iterable<ReviewEvent> reviews,
    required Set<String> studyItemIds,
    required int dueToday,
    bool lessonFinishedToday = false,
    required CivilDate today,
    required int batchesPerDay,
    required int batchSize,
    required int remainingNewItems,
  }) {
    final firstReview = <String, CivilDate>{};
    for (final r in reviews) {
      if (!studyItemIds.contains(r.itemId)) continue;
      final seen = firstReview[r.itemId];
      if (seen == null || r.localDate.compareTo(seen) < 0) {
        firstReview[r.itemId] = r.localDate;
      }
    }
    final learnedToday = firstReview.values.where((d) => d == today).length;
    final wanted = batchesPerDay * batchSize;
    final reachable = learnedToday + remainingNewItems;
    return DailyGoal(
      dueToday: dueToday,
      newLearnedToday: learnedToday,
      newTarget: wanted < reachable ? wanted : reachable,
      lessonFinishedToday: lessonFinishedToday,
    );
  }

  final int dueToday;
  final int newLearnedToday;
  final int newTarget;

  /// One lesson finished today stands in for a new batch.
  final bool lessonFinishedToday;

  bool get reviewsCleared => dueToday == 0;
  bool get newDone => newLearnedToday >= newTarget || lessonFinishedToday;
  bool get met => reviewsCleared && newDone;
}
