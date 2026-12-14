import '../srs/civil_date.dart';
import '../srs/daily_goal.dart';
import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import '../srs/saved_words.dart';
import '../srs/streak_calculator.dart';
import 'grammar_progress.dart';
import 'kana_coverage.dart';
import 'mini_words.dart';
import 'models.dart';
import 'review_plan.dart';
import 'study_content.dart';
import 'study_path.dart';

/// Everything the learner has reached, derived from the review log and the
/// completed batches. The app and shirube-mcp both read progress through
/// this one class, so they never disagree on what was learned.
class LearnerProgress {
  LearnerProgress({
    required this.catalog,
    required this.content,
    required Set<String> completedBatchIds,
    required this.reviews,
    required this.cards,
    required this.today,
    required this.batchesPerDay,
    this.writingOnly = false,
    Set<String> masteredScripts = const <String>{},
    List<SavedWordEntry> savedWords = const <SavedWordEntry>[],
  })  : completedBatchIds = Set<String>.unmodifiable(completedBatchIds),
        masteredScripts = Set<String>.unmodifiable(masteredScripts),
        savedWords = List<SavedWordEntry>.unmodifiable(savedWords);

  factory LearnerProgress.fromReviews({
    required StudyCatalog catalog,
    required StudyContent content,
    required Set<String> completedBatchIds,
    required List<ReviewEvent> reviews,
    required CivilDate today,
    required int batchesPerDay,
    bool writingOnly = false,
    Set<String> masteredScripts = const <String>{},
    List<SavedWordEntry> savedWords = const <SavedWordEntry>[],
  }) {
    final merged = SyncReducer.mergeLogs(reviews, const <ReviewEvent>[]);
    return LearnerProgress(
      catalog: catalog,
      content: content,
      completedBatchIds: completedBatchIds,
      reviews: merged,
      cards: SyncReducer.rebuildCards(merged, engine: FsrsEngine()),
      today: today,
      batchesPerDay: batchesPerDay,
      writingOnly: writingOnly,
      masteredScripts: masteredScripts,
      savedWords: savedWords,
    );
  }

  static const int batchSize = 5;
  static const int wordsStageTarget = 30;

  final StudyCatalog catalog;
  final StudyContent content;
  final Set<String> completedBatchIds;
  final List<ReviewEvent> reviews;
  final Map<String, FsrsCard> cards;
  final CivilDate today;
  final int batchesPerDay;

  /// The learner chose to review by writing only, leaving words and lesson
  /// answers out of the review session.
  final bool writingOnly;

  /// Scripts the learner marked as already known (directly or via placement
  /// quiz), unlocking Kanji and words without blocking practice later.
  final Set<String> masteredScripts;
  final List<SavedWordEntry> savedWords;

  late final Map<String, StudyItem> _itemsById = <String, StudyItem>{
    for (final item in catalog.items) item.id: item,
  };

  /// A batch completed in the studio, an item reviewed at least once, or an
  /// item belonging to a script marked as mastered via placement.
  late final List<StudyItem> learnedItems = () {
    final ids = <String>{};
    for (final batch in catalog.batches) {
      if (completedBatchIds.contains(batch.id) ||
          masteredScripts.contains(batch.script)) {
        ids.addAll(batch.itemIds);
      }
    }
    for (final card in cards.values) {
      if (card.reps > 0) ids.add(card.itemId);
    }
    return List<StudyItem>.unmodifiable(
        ids.map((id) => _itemsById[id]).whereType<StudyItem>());
  }();

  late final Set<String> knownSymbols =
      Set<String>.unmodifiable(learnedItems.map((i) => i.symbol));

  late final List<StudyItem> dueItems = () {
    final due = cards.values
        .where((c) => c.dueDate <= today && _itemsById.containsKey(c.itemId))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return List<StudyItem>.unmodifiable(due.map((c) => _itemsById[c.itemId]!));
  }();

  int get reviewsToday => reviews.where((r) => r.localDate == today).length;

  /// Most forgotten first, then the hardest.
  late final List<String> weakItemIds = () {
    final sorted = cards.values.toList()
      ..sort((a, b) {
        final lapseCmp = b.lapses.compareTo(a.lapses);
        if (lapseCmp != 0) return lapseCmp;
        return b.difficulty.compareTo(a.difficulty);
      });
    return List<String>.unmodifiable(sorted.take(10).map((c) => c.itemId));
  }();

  /// Signs such as っ are no kana card of their own: a word may use them
  /// once the writing lesson that teaches them is finished, and not before.
  late final List<WordEntry> unlockedWords = () {
    final right = GrammarProgress.rightAnswers(reviews);
    final taught = <String>{};
    final notYet = <String>{};
    for (final lesson in content.writingLessons) {
      (GrammarProgress.isCompleted(lesson, right) ? taught : notYet)
          .addAll(lesson.teaches);
    }
    return List<WordEntry>.unmodifiable(MiniWordUnlocker.unlockableWords(
      words: content.words,
      knownSymbols: <String>{...knownSymbols, ...taught},
    ).where((w) => !notYet.any(w.text.contains)));
  }();

  late final Set<String> readWordIds = () {
    final right = <String>{
      for (final r in reviews)
        if (r.rating != FsrsRating.again) r.itemId,
    };
    return Set<String>.unmodifiable(<String>{
      for (final w in content.words)
        if (right.contains(w.id)) w.id,
    });
  }();

  late final List<GrammarLessonStatus> grammarStatuses =
      GrammarProgress.compute(
    lessons: content.lessons,
    coverage: KanaCoverage(catalog.items.map((i) => i.symbol)),
    knownSymbols: knownSymbols,
    reviews: reviews,
  );

  late final Map<String, TokenStudyHighlight> wordHighlights = () {
    final states = <String, TokenStudyHighlight>{};
    for (final review in reviews) {
      states[review.itemId] = review.rating == FsrsRating.again
          ? TokenStudyHighlight.missed
          : TokenStudyHighlight.studying;
    }
    for (final entry in savedWords) {
      if (entry.removed) {
        states.remove(entry.wordId);
      } else {
        states.putIfAbsent(entry.wordId, () => TokenStudyHighlight.studying);
      }
    }
    return Map<String, TokenStudyHighlight>.unmodifiable(states);
  }();

  WordExample? _sourceExample(SavedWordEntry entry) {
    for (final story in content.readings) {
      if (story.id != entry.sourceReadingId) continue;
      for (final line in story.examples) {
        if (line.tokens.any((t) => t.wordId == entry.wordId)) {
          return line.asWordExample();
        }
      }
    }
    return null;
  }

  late final List<WordEntry> reviewWords = {
    for (final word in [...content.allWords, ...savedVocabulary]) word.id: word,
  }.values.toList();

  late final List<WordEntry> savedVocabulary = [
    for (final entry in savedWords)
      if (!entry.removed &&
          content.readingVocab[entry.wordId]?.isSaveable == true)
        content.readingVocab[entry.wordId]!
            .toWordEntry(contextExample: _sourceExample(entry)),
  ];

  late final List<WordEntry> exportableWords = {
    for (final word in [...unlockedWords, ...savedVocabulary]) word.id: word,
  }.values.toList();

  late final ReviewPlan reviewPlan = ReviewPlan.build(
    learnedItems: learnedItems,
    cards: cards,
    reviews: reviews,
    words: reviewWords,
    savedWords: savedWords,
    lessons: <GrammarLesson>[...content.lessons, ...content.writingLessons],
    today: today,
    writingOnly: writingOnly,
  );

  /// A lesson whose last missing answer came today. Doing a finished lesson
  /// again does not count, so the goal asks for something new.
  late final bool lessonFinishedToday = () {
    final all = GrammarProgress.rightAnswers(reviews);
    final before =
        GrammarProgress.rightAnswers(reviews.where((r) => r.localDate < today));
    return <GrammarLesson>[...content.lessons, ...content.writingLessons].any(
        (l) =>
            GrammarProgress.isCompleted(l, all) &&
            !GrammarProgress.isCompleted(l, before));
  }();

  late final DailyGoal dailyGoal = DailyGoal.compute(
    reviews: reviews,
    studyItemIds: _itemsById.keys.toSet(),
    dueToday: reviewPlan.dueCount,
    lessonFinishedToday: lessonFinishedToday,
    today: today,
    batchesPerDay: batchesPerDay,
    batchSize: batchSize,
    remainingNewItems: _itemsById.length - learnedItems.length,
  );

  late final StudyPath studyPath = () {
    (int, int) scriptProgress(String script) => (
          learnedItems.where((i) => i.script == script).length,
          catalog.items.where((i) => i.script == script).length,
        );
    final wordsTotal = content.words.length;
    return StudyPath.compute(
      hiragana: scriptProgress('hiragana'),
      katakana: scriptProgress('katakana'),
      words: (
        readWordIds.length,
        wordsTotal < wordsStageTarget ? wordsTotal : wordsStageTarget,
      ),
      grammar: (
        grammarStatuses.where((g) => g.completed).length,
        grammarStatuses.length,
      ),
      kanji: scriptProgress('kanji'),
    );
  }();

  /// The first batch not yet completed, or null once every batch is done.
  late final StudyBatch? nextBatch = () {
    for (final batch in catalog.batches) {
      if (!completedBatchIds.contains(batch.id)) return batch;
    }
    return null;
  }();

  /// A writing lesson opens once the learner reaches the batch or lesson it
  /// comes before, and never closes again, so someone already past that
  /// point finds it open.
  late final List<WritingLessonStatus> writingStatuses = () {
    final batchIndex = <String, int>{
      for (final (i, b) in catalog.batches.indexed) b.id: i,
    };
    final reached =
        nextBatch == null ? catalog.batches.length : batchIndex[nextBatch!.id]!;
    final grammarOpen = <String, bool>{
      for (final s in grammarStatuses) s.lesson.id: s.unlocked,
    };
    final right = GrammarProgress.rightAnswers(reviews);
    return List<WritingLessonStatus>.unmodifiable(<WritingLessonStatus>[
      for (final lesson in content.writingLessons)
        WritingLessonStatus(
          lesson: lesson,
          unlocked: switch (batchIndex[lesson.before]) {
            final int i => i <= reached,
            null => grammarOpen[lesson.before] ?? false,
          },
          completed: GrammarProgress.isCompleted(lesson, right),
        ),
    ]);
  }();

  /// Shown on the home screen as the next thing to read; it never blocks a
  /// batch, so skipping it costs nothing.
  late final GrammarLesson? suggestedLesson = () {
    for (final s in writingStatuses) {
      if (s.unlocked && !s.completed) return s.lesson;
    }
    return null;
  }();

  late final List<ReadingStatus> readingStatuses = () {
    final right = GrammarProgress.rightAnswers(reviews);
    final done = <StudyStageKind>{
      for (final s in studyPath.stages)
        if (s.completed) s.kind,
    };
    return List<ReadingStatus>.unmodifiable(<ReadingStatus>[
      for (final lesson in content.readings)
        ReadingStatus(
          lesson: lesson,
          unlocked: true,
          stageReady: lesson.after != null && done.contains(lesson.after),
          completed: GrammarProgress.isCompleted(lesson, right),
        ),
    ]);
  }();

  late final GrammarLesson? suggestedReading = () {
    for (final s in readingStatuses) {
      if (s.stageReady && !s.completed) return s.lesson;
    }
    return null;
  }();

  bool get kanjiOpen => studyPath.stages
      .any((s) => s.kind == StudyStageKind.kanji && s.available);

  StreakSummary get streak => StreakCalculator.compute(
        reviewDates: reviews.map((r) => r.localDate),
        today: today,
      );
}

class WritingLessonStatus {
  const WritingLessonStatus({
    required this.lesson,
    required this.unlocked,
    required this.completed,
  });

  final GrammarLesson lesson;
  final bool unlocked;
  final bool completed;
}

class ReadingStatus {
  const ReadingStatus({
    required this.lesson,
    required this.unlocked,
    required this.completed,
    this.stageReady = false,
  });

  final GrammarLesson lesson;
  final bool unlocked;
  final bool completed;

  /// True when this reading closes a stage the learner has finished, so home
  /// can suggest it without locking library access.
  final bool stageReady;
}
