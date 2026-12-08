import 'dart:math';

import 'review_plan.dart';

class _CompletedReviewEntry {
  const _CompletedReviewEntry({
    required this.task,
    required this.reviewId,
    required this.requeueIndex,
  });

  final ReviewTask task;
  final String? reviewId;
  final int? requeueIndex;
}

/// Live review session queue with Anki-style intra-session requeue on mistakes
/// and single-step undo of the most recent rating.
class ReviewSessionQueue {
  ReviewSessionQueue(Iterable<ReviewTask> initialTasks)
      : _remaining = List<ReviewTask>.of(initialTasks);

  static const int _requeueOffset = 2;

  final List<ReviewTask> _remaining;
  final List<_CompletedReviewEntry> _history = <_CompletedReviewEntry>[];
  int _resolvedCount = 0;

  ReviewTask? get current => _remaining.isEmpty ? null : _remaining.first;

  bool get isComplete => _remaining.isEmpty;

  bool get canUndo => _history.isNotEmpty;

  int get completedCount => _resolvedCount;

  int get totalCount => _resolvedCount + _remaining.length;

  List<ReviewTask> get remainingTasks =>
      List<ReviewTask>.unmodifiable(_remaining);

  void completeCurrent({
    required bool requeue,
    String? reviewId,
  }) {
    if (_remaining.isEmpty) return;
    final task = _remaining.removeAt(0);
    int? insertedAt;
    if (requeue) {
      insertedAt = min(_requeueOffset, _remaining.length);
      _remaining.insert(insertedAt, task);
    } else {
      _resolvedCount += 1;
    }
    _history.add(_CompletedReviewEntry(
      task: task,
      reviewId: reviewId,
      requeueIndex: insertedAt,
    ));
  }

  /// Reverts the last completed answer, returning its persisted [reviewId] so
  /// the controller can remove that ReviewEvent and recompute FSRS + streak.
  String? undo() {
    if (_history.isEmpty) return null;
    final last = _history.removeLast();
    if (last.requeueIndex != null) {
      final idx = last.requeueIndex!;
      if (idx >= 0 &&
          idx < _remaining.length &&
          identical(_remaining[idx], last.task)) {
        _remaining.removeAt(idx);
      } else {
        final fallback = _remaining.indexWhere((t) => identical(t, last.task));
        if (fallback != -1) _remaining.removeAt(fallback);
      }
    } else if (_resolvedCount > 0) {
      _resolvedCount -= 1;
    }
    _remaining.insert(0, last.task);
    return last.reviewId;
  }
}
