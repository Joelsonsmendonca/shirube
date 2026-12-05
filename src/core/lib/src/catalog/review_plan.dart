import '../srs/civil_date.dart';
import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import 'models.dart';

sealed class ReviewTask {
  const ReviewTask();

  String get itemId;
}

/// Draw a kana or kanji from memory. [due] is false for extra practice that
/// keeps writing at half of the session.
final class WritingTask extends ReviewTask {
  const WritingTask(this.item, {required this.due});

  final StudyItem item;
  final bool due;

  @override
  String get itemId => item.id;
}

final class WordTask extends ReviewTask {
  const WordTask(this.word, this.card);

  final WordEntry word;
  final FsrsCard card;

  @override
  String get itemId => word.id;
}

final class ExerciseTask extends ReviewTask {
  const ExerciseTask(this.lesson, this.exercise);

  final GrammarLesson lesson;
  final LessonExercise exercise;

  @override
  String get itemId => exercise.srsItemId;
}

/// Today's review session: due writing, plus the words and lesson answers
/// that came due, interleaved so writing is never less than half.
class ReviewPlan {
  const ReviewPlan._(this.tasks, this.dueCount);

  /// Words and lesson answers each enter review at most this many a day;
  /// the rest wait their turn, so a day of many lessons does not flood the
  /// next days' reviews.
  static const int newPerDay = 10;

  final List<ReviewTask> tasks;

  /// What is genuinely due, for the daily goal; extra writing practice is
  /// not counted.
  final int dueCount;

  factory ReviewPlan.build({
    required List<StudyItem> learnedItems,
    required Map<String, FsrsCard> cards,
    required List<ReviewEvent> reviews,
    required List<WordEntry> words,
    required List<GrammarLesson> lessons,
    required CivilDate today,
    required bool writingOnly,
  }) {
    bool isDue(FsrsCard? c) => c != null && c.dueDate <= today;
    int byDue(String a, String b) =>
        cards[a]!.dueDate.compareTo(cards[b]!.dueDate);

    final writingDue = <StudyItem>[
      for (final item in learnedItems)
        if (isDue(cards[item.id])) item,
    ]..sort((a, b) => byDue(a.id, b.id));
    final writing = <WritingTask>[
      for (final item in writingDue) WritingTask(item, due: true),
    ];
    if (writingOnly) {
      return ReviewPlan._(List.unmodifiable(writing), writing.length);
    }

    final first = _firstSeen(reviews);
    final wordsById = <String, WordEntry>{for (final w in words) w.id: w};
    final exercisesById = <String, ExerciseTask>{
      for (final lesson in lessons)
        for (final e in lesson.exercises) e.srsItemId: ExerciseTask(lesson, e),
    };
    List<String> dueAdmitted(Iterable<String> ids) {
      final admitted = _admitted(ids.where(first.containsKey), first, today);
      return admitted.where((id) => isDue(cards[id])).toList()..sort(byDue);
    }

    final wordIds = dueAdmitted(wordsById.keys.where(cards.containsKey));
    final exerciseIds =
        dueAdmitted(exercisesById.keys.where(cards.containsKey));
    final others = <ReviewTask>[];
    for (var i = 0; i < wordIds.length || i < exerciseIds.length; i++) {
      if (i < wordIds.length) {
        others.add(WordTask(wordsById[wordIds[i]]!, cards[wordIds[i]]!));
      }
      if (i < exerciseIds.length) others.add(exercisesById[exerciseIds[i]]!);
    }

    // Pad with learned writing that is closest to coming due, so the early
    // review moves its schedule the least.
    final spare = learnedItems.where((i) => !isDue(cards[i.id])).toList()
      ..sort((a, b) {
        final ca = cards[a.id], cb = cards[b.id];
        if (ca == null || cb == null) return ca == null ? -1 : 1;
        return ca.dueDate.compareTo(cb.dueDate);
      });
    for (final item in spare) {
      if (writing.length >= others.length) break;
      writing.add(WritingTask(item, due: false));
    }
    final shown = others.take(writing.length).toList();

    final tasks = <ReviewTask>[];
    for (var i = 0; i < writing.length; i++) {
      tasks.add(writing[i]);
      if (i < shown.length) tasks.add(shown[i]);
    }
    final pairable = learnedItems.isEmpty ? 0 : others.length;
    return ReviewPlan._(List.unmodifiable(tasks), writingDue.length + pairable);
  }

  static Map<String, (CivilDate, DateTime)> _firstSeen(
      List<ReviewEvent> reviews) {
    final first = <String, (CivilDate, DateTime)>{};
    for (final r in reviews) {
      final seen = first[r.itemId];
      if (seen == null ||
          r.localDate < seen.$1 ||
          (r.localDate == seen.$1 && r.recordedAtUtc.isBefore(seen.$2))) {
        first[r.itemId] = (r.localDate, r.recordedAtUtc);
      }
    }
    return first;
  }

  /// Walks the days from the first card seen up to [today], letting in
  /// [newPerDay] cards a day in the order they were first answered. Cards
  /// dated after today, after a clock moved back, wait until that day.
  static Set<String> _admitted(Iterable<String> ids,
      Map<String, (CivilDate, DateTime)> first, CivilDate today) {
    final queue = ids.toList()
      ..sort((a, b) {
        final (da, ta) = first[a]!;
        final (db, tb) = first[b]!;
        final byDay = da.compareTo(db);
        if (byDay != 0) return byDay;
        final byTime = ta.compareTo(tb);
        return byTime != 0 ? byTime : a.compareTo(b);
      });
    final admitted = <String>{};
    if (queue.isEmpty) return admitted;
    var day = first[queue.first]!.$1;
    var i = 0;
    while (day <= today && i < queue.length) {
      var room = newPerDay;
      while (room > 0 && i < queue.length && first[queue[i]]!.$1 <= day) {
        admitted.add(queue[i++]);
        room--;
      }
      day = day.addDays(1);
      if (i < queue.length && first[queue[i]]!.$1 > day) {
        day = first[queue[i]]!.$1;
      }
    }
    return admitted;
  }
}
