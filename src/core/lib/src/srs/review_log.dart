import 'package:meta/meta.dart';
import 'package:uuid/uuid.dart';

import 'civil_date.dart';
import 'fsrs.dart';

@immutable
class ReviewEvent {
  const ReviewEvent({
    required this.reviewId,
    required this.itemId,
    required this.rating,
    required this.localDate,
    required this.recordedAtUtc,
    required this.deviceId,
  });

  factory ReviewEvent.create({
    required String itemId,
    required FsrsRating rating,
    required CivilDate localDate,
    required DateTime recordedAtUtc,
    required String deviceId,
    Uuid? uuid,
  }) {
    return ReviewEvent(
      reviewId: (uuid ?? const Uuid()).v4(),
      itemId: itemId,
      rating: rating,
      localDate: localDate,
      recordedAtUtc: recordedAtUtc.toUtc(),
      deviceId: deviceId,
    );
  }

  final String reviewId;
  final String itemId;
  final FsrsRating rating;
  final CivilDate localDate;
  final DateTime recordedAtUtc;
  final String deviceId;

  Map<String, Object?> toJson() => <String, Object?>{
        'reviewId': reviewId,
        'itemId': itemId,
        'rating': rating.value,
        'localDate': localDate.toIsoDate(),
        'recordedAtUtc': recordedAtUtc.toUtc().toIso8601String(),
        'deviceId': deviceId,
      };
}

/// Idempotent append-only merger and deterministic FSRS state reducer.
class SyncReducer {
  static List<ReviewEvent> mergeLogs(
    Iterable<ReviewEvent> localLog,
    Iterable<ReviewEvent> remoteLog,
  ) {
    final byId = <String, ReviewEvent>{};
    for (final event in localLog) {
      byId.putIfAbsent(event.reviewId, () => event);
    }
    for (final event in remoteLog) {
      byId.putIfAbsent(event.reviewId, () => event);
    }

    final merged = byId.values.toList()
      ..sort((a, b) {
        final dateCmp = a.localDate.compareTo(b.localDate);
        if (dateCmp != 0) return dateCmp;
        final tsCmp = a.recordedAtUtc.compareTo(b.recordedAtUtc);
        if (tsCmp != 0) return tsCmp;
        return a.reviewId.compareTo(b.reviewId);
      });
    return List<ReviewEvent>.unmodifiable(merged);
  }

  static Map<String, FsrsCard> rebuildCards(
    Iterable<ReviewEvent> mergedEvents, {
    FsrsEngine? engine,
  }) {
    final fsrs = engine ?? FsrsEngine();
    final ordered = mergeLogs(mergedEvents, const <ReviewEvent>[]);
    final cards = <String, FsrsCard>{};

    for (final event in ordered) {
      final current = cards[event.itemId] ?? FsrsCard.initial(event.itemId);
      cards[event.itemId] = fsrs.review(
        current,
        event.rating,
        reviewedOn: event.localDate,
      );
    }
    return Map<String, FsrsCard>.unmodifiable(cards);
  }
}
