import '../errors/domain_error.dart';
import 'civil_date.dart';
import 'fsrs.dart';
import 'review_log.dart';

class RecentMistakes {
  /// Items whose latest review inside the window was "again", newest first.
  /// An item that was missed and later remembered is not listed: it no longer
  /// needs the extra practice, and listing it would make the list feel stale.
  static List<String> itemIds({
    required List<ReviewEvent> reviews,
    required CivilDate today,
    int days = 7,
    int limit = 10,
  }) {
    if (days < 1 || limit < 1) {
      throw DomainError('INVALID_MISTAKES_WINDOW', <String, Object?>{
        'days': days,
        'limit': limit,
      });
    }
    final start = today.addDays(-(days - 1));
    // The same order the FSRS state is rebuilt in, so a tie on the clock
    // resolves to whichever review the scheduler also treats as later.
    final inWindow = SyncReducer.mergeLogs(reviews, const <ReviewEvent>[])
        .where((r) => r.localDate >= start && r.localDate <= today);

    final latest = <String, ReviewEvent>{};
    for (final review in inWindow) {
      latest[review.itemId] = review;
    }
    final missed =
        latest.values.where((r) => r.rating == FsrsRating.again).toList()
          ..sort((a, b) {
            final byDate = b.localDate.compareTo(a.localDate);
            return byDate != 0
                ? byDate
                : b.recordedAtUtc.compareTo(a.recordedAtUtc);
          });
    return <String>[for (final r in missed.take(limit)) r.itemId];
  }
}
