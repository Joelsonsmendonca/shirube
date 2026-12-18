import 'dart:math';

import '../srs/civil_date.dart';
import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import '../srs/saved_words.dart';
import 'models.dart';

enum ReviewCategoryFilter { all, reading, writing, words, grammar }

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

/// Fast recognition check (sound <-> kana) interleaved for newly learned items
/// with fewer than 3 distinct successful review days so recall builds before
/// heavy writing. When [recordToFsrs] is true, answering updates FSRS directly.
final class RecognitionTask extends ReviewTask {
  const RecognitionTask(
    this.item, {
    required this.choices,
    required this.audioPrompt,
    required this.due,
    this.recordToFsrs = false,
  });

  final StudyItem item;
  final List<StudyItem> choices;
  final bool audioPrompt;
  final bool due;
  final bool recordToFsrs;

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
  /// One task per item: the first list's task wins, so a weak point and a
  /// recent mistake on the same item are practised once.
  static List<ReviewTask> mergeTasks(
    List<ReviewTask> first,
    List<ReviewTask> second,
  ) {
    final seen = <String>{};
    return <ReviewTask>[
      for (final task in <ReviewTask>[...first, ...second])
        if (seen.add(task.itemId)) task,
    ];
  }

  const ReviewPlan._(this.tasks, this.dueCount);

  /// Words and lesson answers each enter review at most this many a day;
  /// the rest wait their turn, so a day of many lessons does not flood the
  /// next days' reviews.
  static const int newPerDay = 10;

  /// Characters with fewer than this many reps receive quick recognition checks
  /// alongside writing when [includeRecognition] is enabled.
  static const int recognitionMaxReps = 3;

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
    List<SavedWordEntry> savedWords = const <SavedWordEntry>[],
    ReviewCategoryFilter filter = ReviewCategoryFilter.all,
    bool includeRecognition = false,
    List<StudyItem> distractorPool = const <StudyItem>[],
    Random? random,
  }) {
    bool isDue(FsrsCard? c) => c != null && c.dueDate <= today;
    int byDue(String a, String b) =>
        cards[a]!.dueDate.compareTo(cards[b]!.dueDate);

    final effectiveFilter = writingOnly ? ReviewCategoryFilter.writing : filter;

    final writingDue = <StudyItem>[
      for (final item in learnedItems)
        if (isDue(cards[item.id])) item,
    ]..sort((a, b) => byDue(a.id, b.id));
    final writing = <WritingTask>[
      for (final item in writingDue) WritingTask(item, due: true),
    ];

    if (effectiveFilter == ReviewCategoryFilter.writing) {
      return ReviewPlan._(
          List<ReviewTask>.unmodifiable(writing), writing.length);
    }

    final rng =
        random ?? Random(today.year * 10000 + today.month * 100 + today.day);
    final pool = distractorPool.isNotEmpty ? distractorPool : learnedItems;

    if (effectiveFilter == ReviewCategoryFilter.reading) {
      final readingTasks = <ReviewTask>[];
      var recIdx = 0;
      for (final item in writingDue) {
        final choices = _recognitionChoices(item, pool, rng);
        if (choices.length >= 2) {
          readingTasks.add(RecognitionTask(
            item,
            choices: choices,
            audioPrompt: recIdx.isOdd,
            due: true,
            recordToFsrs: true,
          ));
          recIdx += 1;
        }
      }
      return ReviewPlan._(
          List<ReviewTask>.unmodifiable(readingTasks), readingTasks.length);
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

    final activeSavedIds = <String>{
      for (final s in savedWords)
        if (!s.removed && wordsById.containsKey(s.wordId)) s.wordId,
    };
    final wordFirst = _wordFirstSeen(first, savedWords);
    final admittedWords = admittedWordIds(
      words: words,
      cards: cards,
      reviews: reviews,
      savedWords: savedWords,
      today: today,
    );
    final wordIds = admittedWords
        .where((id) => cards.containsKey(id)
            ? isDue(cards[id])
            : activeSavedIds.contains(id))
        .toList()
      ..sort((a, b) {
        final da = cards[a]?.dueDate ?? today;
        final db = cards[b]?.dueDate ?? today;
        final dueCmp = da.compareTo(db);
        if (dueCmp != 0) return dueCmp;
        final fa = wordFirst[a];
        final fb = wordFirst[b];
        if (fa != null && fb != null) {
          final dayCmp = fa.$1.compareTo(fb.$1);
          if (dayCmp != 0) return dayCmp;
          final timeCmp = fa.$2.compareTo(fb.$2);
          if (timeCmp != 0) return timeCmp;
        }
        return a.compareTo(b);
      });
    FsrsCard cardForWord(String id) =>
        cards[id] ?? FsrsCard.initial(id, availableOn: today);

    final exerciseIds =
        dueAdmitted(exercisesById.keys.where(cards.containsKey));

    if (effectiveFilter == ReviewCategoryFilter.words) {
      final wordTasks = <ReviewTask>[
        for (final id in wordIds) WordTask(wordsById[id]!, cardForWord(id)),
      ];
      return ReviewPlan._(
          List<ReviewTask>.unmodifiable(wordTasks), wordTasks.length);
    }

    if (effectiveFilter == ReviewCategoryFilter.grammar) {
      final grammarTasks = <ReviewTask>[
        for (final id in exerciseIds) exercisesById[id]!,
      ];
      return ReviewPlan._(
          List<ReviewTask>.unmodifiable(grammarTasks), grammarTasks.length);
    }

    final others = <ReviewTask>[];
    for (var i = 0; i < wordIds.length || i < exerciseIds.length; i++) {
      if (i < wordIds.length) {
        others.add(WordTask(wordsById[wordIds[i]]!, cardForWord(wordIds[i])));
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
    final goodDaysByItem = _distinctSuccessfulDays(reviews);
    var recIndex = 0;

    for (var i = 0; i < writing.length; i++) {
      final wTask = writing[i];
      final card = cards[wTask.item.id];
      final days = _effectiveProgressDays(wTask.item.id, card, goodDaysByItem);
      final needsReadingFirst = includeRecognition &&
          card != null &&
          pool.length >= 2 &&
          (days < 2 || (card.lapses > 0 && card.stability < 1.5));
      final needsReadingWarmup = includeRecognition &&
          card != null &&
          pool.length >= 2 &&
          !needsReadingFirst &&
          (days < recognitionMaxReps ||
              (card.lapses > 0 && card.stability < 3.0));

      if (needsReadingFirst) {
        final choices = _recognitionChoices(wTask.item, pool, rng);
        if (choices.length >= 2) {
          tasks.add(RecognitionTask(
            wTask.item,
            choices: choices,
            audioPrompt: recIndex.isOdd,
            due: wTask.due,
            recordToFsrs: true,
          ));
          recIndex += 1;
        } else {
          tasks.add(wTask);
        }
      } else {
        if (needsReadingWarmup) {
          final choices = _recognitionChoices(wTask.item, pool, rng);
          if (choices.length >= 2) {
            tasks.add(RecognitionTask(
              wTask.item,
              choices: choices,
              audioPrompt: recIndex.isOdd,
              due: false,
            ));
            recIndex += 1;
          }
        }
        tasks.add(wTask);
      }
      if (i < shown.length) tasks.add(shown[i]);
    }
    // A reader can save words before learning any writing items.
    tasks.addAll(others
        .skip(shown.length)
        .whereType<WordTask>()
        .where((task) => activeSavedIds.contains(task.itemId)));
    final pairable = learnedItems.isEmpty ? tasks.length : others.length;
    return ReviewPlan._(
        List<ReviewTask>.unmodifiable(tasks), writingDue.length + pairable);
  }

  /// Focused extra practice on the learner's hardest items (most lapses, then
  /// lowest stability / highest difficulty), even when nothing is due today.
  /// Weak kana with high lapses or low stability train reading first before
  /// blank-canvas writing. Marks every task as non-due so daily goals stay accurate.
  factory ReviewPlan.weakPoints({
    required List<StudyItem> learnedItems,
    required Map<String, FsrsCard> cards,
    required List<WordEntry> words,
    List<SavedWordEntry> savedWords = const <SavedWordEntry>[],
    List<StudyItem> distractorPool = const <StudyItem>[],
    bool includeRecognition = true,
    int limit = 8,
    Random? random,
  }) {
    final itemsById = <String, StudyItem>{
      for (final item in learnedItems) item.id: item,
    };
    final removedWordIds = <String>{
      for (final s in savedWords)
        if (s.removed) s.wordId,
    };
    final wordsById = <String, WordEntry>{
      for (final word in words)
        if (!removedWordIds.contains(word.id)) word.id: word,
    };

    final candidates = cards.values
        .where((c) =>
            itemsById.containsKey(c.itemId) || wordsById.containsKey(c.itemId))
        .toList()
      ..sort((a, b) {
        final lapseCmp = b.lapses.compareTo(a.lapses);
        if (lapseCmp != 0) return lapseCmp;
        final stabCmp = a.stability.compareTo(b.stability);
        if (stabCmp != 0) return stabCmp;
        return b.difficulty.compareTo(a.difficulty);
      });

    final rng = random ?? Random(42);
    final pool = distractorPool.isNotEmpty ? distractorPool : learnedItems;
    final tasks = <ReviewTask>[];
    var recIdx = 0;
    for (final card in candidates) {
      if (tasks.length >= limit) break;
      final item = itemsById[card.itemId];
      if (item != null) {
        final preferReading = includeRecognition &&
            pool.length >= 2 &&
            (card.lapses > 0 || card.stability < 3.0);
        if (preferReading) {
          final choices = _recognitionChoices(item, pool, rng);
          if (choices.length >= 2) {
            tasks.add(RecognitionTask(
              item,
              choices: choices,
              audioPrompt: recIdx.isOdd,
              due: false,
              recordToFsrs: true,
            ));
            recIdx += 1;
            continue;
          }
        }
        tasks.add(WritingTask(item, due: false));
        continue;
      }
      final word = wordsById[card.itemId];
      if (word != null) {
        tasks.add(WordTask(word, card));
      }
    }

    // If the learner has completed batches with no cards yet, include them too.
    if (tasks.isEmpty) {
      for (final item in learnedItems.take(limit)) {
        tasks.add(WritingTask(item, due: false));
      }
    }

    return ReviewPlan._(List<ReviewTask>.unmodifiable(tasks), 0);
  }

  static Map<String, int> _distinctSuccessfulDays(List<ReviewEvent> reviews) {
    final daysByItem = <String, Set<CivilDate>>{};
    for (final r in reviews) {
      if (r.rating == FsrsRating.again) continue;
      daysByItem.putIfAbsent(r.itemId, () => <CivilDate>{}).add(r.localDate);
    }
    return <String, int>{
      for (final entry in daysByItem.entries) entry.key: entry.value.length,
    };
  }

  static int _effectiveProgressDays(
    String itemId,
    FsrsCard? card,
    Map<String, int> goodDaysByItem,
  ) {
    final fromLog = goodDaysByItem[itemId];
    if (fromLog != null) return fromLog;
    return card?.reps ?? 0;
  }

  static List<StudyItem> _recognitionChoices(
    StudyItem target,
    List<StudyItem> pool,
    Random rng,
  ) {
    final sameScript = pool
        .where((i) => i.script == target.script && i.id != target.id)
        .toList()
      ..shuffle(rng);
    final chosen = <StudyItem>[target];
    final readings = <String>{target.reading};
    for (final item in sameScript) {
      if (chosen.length >= 4) break;
      if (readings.add(item.reading)) chosen.add(item);
    }
    chosen.shuffle(rng);
    return List<StudyItem>.unmodifiable(chosen);
  }

  /// Word IDs admitted into the daily review queue up to [today], sharing the
  /// [newPerDay] daily cap across trail words and active saved reading words.
  static Set<String> admittedWordIds({
    required List<WordEntry> words,
    required Map<String, FsrsCard> cards,
    required List<ReviewEvent> reviews,
    required List<SavedWordEntry> savedWords,
    required CivilDate today,
  }) {
    final wordsById = <String, WordEntry>{for (final w in words) w.id: w};
    final removed = <String>{
      for (final s in savedWords)
        if (s.removed) s.wordId,
    };
    final activeSaved = <String>{
      for (final s in savedWords)
        if (!s.removed && wordsById.containsKey(s.wordId)) s.wordId,
    };
    final candidates = <String>{
      ...wordsById.keys.where(cards.containsKey),
      ...activeSaved,
    }..removeAll(removed);
    final wordFirst = _wordFirstSeen(_firstSeen(reviews), savedWords);
    return Set<String>.unmodifiable(
      _admitted(candidates.where(wordFirst.containsKey), wordFirst, today),
    );
  }

  static Map<String, (CivilDate, DateTime)> _wordFirstSeen(
    Map<String, (CivilDate, DateTime)> reviewFirst,
    List<SavedWordEntry> savedWords,
  ) {
    final merged = Map<String, (CivilDate, DateTime)>.of(reviewFirst);
    for (final s in savedWords) {
      if (s.removed) continue;
      final existing = merged[s.wordId];
      if (existing == null ||
          s.savedLocalDate < existing.$1 ||
          (s.savedLocalDate == existing.$1 &&
              s.updatedAtUtc.isBefore(existing.$2))) {
        merged[s.wordId] = (s.savedLocalDate, s.updatedAtUtc);
      }
    }
    return merged;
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
