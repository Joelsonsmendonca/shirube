import 'dart:math';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

void main() {
  final catalog = JapaneseKanaCatalog.build();
  final content = loadTestContent();
  final today = CivilDate(2026, 12, 8);

  group('Decision #3: Guaranteed D+1 first review in FSRS-5', () {
    final engine = FsrsEngine();

    test(
        'schedules first review for D+1 across ratings while keeping stability ordering',
        () {
      final card = FsrsCard.initial('ja:hiragana:i');

      final again = engine.review(card, FsrsRating.again, reviewedOn: today);
      final hard = engine.review(card, FsrsRating.hard, reviewedOn: today);
      final good = engine.review(card, FsrsRating.good, reviewedOn: today);
      final easy = engine.review(card, FsrsRating.easy, reviewedOn: today);

      expect(again.dueDate, equals(today.addDays(1)));
      expect(hard.dueDate, equals(today.addDays(1)));
      expect(good.dueDate, equals(today.addDays(1)));
      expect(easy.dueDate, equals(today.addDays(1)));
      expect(again.stability, lessThan(hard.stability));
      expect(hard.stability, lessThan(good.stability));
      expect(good.stability, lessThan(easy.stability));
    });

    test('spaces out normally on the second review at D+1', () {
      final first = engine.review(
        FsrsCard.initial('ja:hiragana:u'),
        FsrsRating.good,
        reviewedOn: today,
      );
      expect(first.dueDate, equals(today.addDays(1)));

      final second = engine.review(
        first,
        FsrsRating.good,
        reviewedOn: first.dueDate,
      );
      expect(second.dueDate.daysSince(first.dueDate), greaterThan(1));
    });
  });

  group(
      'Decision #1 & #2: BatchFixationSession (shuffled recognition, mini-words, shuffled write)',
      () {
    final vowelBatch =
        catalog.batches.firstWhere((b) => b.id == 'ja:hiragana:row_a');
    final vowelItems = vowelBatch.itemIds
        .map((id) => catalog.items.firstWhere((i) => i.id == id))
        .toList();

    test(
        'runs recognition -> mini-words -> shuffled write and requeues mistakes',
        () {
      final session = BatchFixationSession.build(
        batchItems: vowelItems,
        distractorPool:
            catalog.items.where((i) => i.script == 'hiragana').toList(),
        knownSymbols: vowelItems.map((i) => i.symbol).toSet(),
        words: content.words,
        random: Random(7),
      );

      expect(session.phase, equals(FixationPhase.recognition));
      expect(session.totalSteps, greaterThan(vowelItems.length * 2));

      // Answer the first recognition prompt incorrectly -> it must be requeued.
      final firstStep = session.currentStep as RecognitionFixationStep;
      expect(firstStep.choices.length, greaterThanOrEqualTo(4));
      expect(firstStep.choices.any((c) => c.id == firstStep.item.id), isTrue);

      final beforeRemaining = session.remainingCount;
      session.recordOutcome(correct: false);
      expect(session.remainingCount, equals(beforeRemaining));

      var sawMiniWord = false;
      var sawShuffledWrite = false;
      var firstItemAppearedAgain = false;
      var safety = 0;

      while (!session.isComplete && safety < 50) {
        safety++;
        final step = session.currentStep!;
        if (step is RecognitionFixationStep &&
            step.item.id == firstStep.item.id) {
          firstItemAppearedAgain = true;
        }
        if (step is MiniWordFixationStep) {
          sawMiniWord = true;
          expect(step.options.length, greaterThanOrEqualTo(2));
          expect(
              step.options.contains(step.correctMeaningFor('pt-BR')), isTrue);
        }
        if (step is WriteFixationStep) {
          sawShuffledWrite = true;
        }
        session.recordOutcome(correct: true);
      }

      expect(session.isComplete, isTrue);
      expect(firstItemAppearedAgain, isTrue);
      expect(sawMiniWord, isTrue);
      expect(sawShuffledWrite, isTrue);
    });

    test('skips mini-words phase cleanly when no words match the batch symbols',
        () {
      final session = BatchFixationSession.build(
        batchItems: vowelItems,
        distractorPool: vowelItems,
        knownSymbols: vowelItems.map((i) => i.symbol).toSet(),
        words: const <WordEntry>[],
        random: Random(3),
      );

      var sawMiniWord = false;
      var sawWrite = false;
      while (!session.isComplete) {
        final step = session.currentStep!;
        if (step is MiniWordFixationStep) sawMiniWord = true;
        if (step is WriteFixationStep) sawWrite = true;
        session.recordOutcome(correct: true);
      }

      expect(sawMiniWord, isFalse);
      expect(sawWrite, isTrue);
    });
  });

  group('Decision #1 & #12: ReviewSessionQueue requeue and undo', () {
    final items = catalog.items.take(5).toList();
    final tasks = items.map((i) => WritingTask(i, due: true)).toList();

    test('requeues missed item 2-3 cards ahead until answered right', () {
      final queue = ReviewSessionQueue(tasks);
      final first = queue.current!;
      queue.completeCurrent(requeue: true, reviewId: 'rev-1');

      expect(queue.current!.itemId, isNot(equals(first.itemId)));
      expect(queue.remainingTasks.any((t) => t.itemId == first.itemId), isTrue);

      var seenAgain = false;
      var steps = 0;
      while (!queue.isComplete && steps < 20) {
        steps++;
        if (queue.current!.itemId == first.itemId) seenAgain = true;
        queue.completeCurrent(requeue: false, reviewId: 'rev-$steps');
      }
      expect(seenAgain, isTrue);
      expect(queue.isComplete, isTrue);
    });

    test(
        'undo reverts last answer, returns reviewId, and removes its requeue copy',
        () {
      final queue = ReviewSessionQueue(tasks);
      expect(queue.canUndo, isFalse);
      expect(queue.undo(), isNull);

      final first = queue.current!;
      queue.completeCurrent(requeue: true, reviewId: 'rev-again');
      expect(queue.canUndo, isTrue);

      final undone = queue.undo();
      expect(undone, equals('rev-again'));
      expect(queue.current!.itemId, equals(first.itemId));
      expect(
        queue.remainingTasks.where((t) => t.itemId == first.itemId),
        hasLength(1),
      );
    });
  });

  group(
      'Decision #11 & #13: Recognition in review, category filters, and weak points',
      () {
    final items = catalog.items.take(6).toList();
    final words = content.words.take(3).toList();
    final lessons = content.lessons.take(1).toList();
    final cards = <String, FsrsCard>{
      items[0].id: FsrsCard(
        itemId: items[0].id,
        state: FsrsCardState.learning,
        stability: 0.4,
        difficulty: 8.5,
        reps: 1,
        lapses: 3,
        lastReviewDate: today.addDays(-1),
        dueDate: today,
      ),
      items[1].id: FsrsCard(
        itemId: items[1].id,
        state: FsrsCardState.review,
        stability: 12.0,
        difficulty: 4.0,
        reps: 4,
        lapses: 0,
        lastReviewDate: today.addDays(-5),
        dueDate: today,
      ),
      words[0].id: FsrsCard(
        itemId: words[0].id,
        state: FsrsCardState.review,
        stability: 2.0,
        difficulty: 5.0,
        reps: 1,
        lapses: 0,
        lastReviewDate: today.addDays(-2),
        dueDate: today,
      ),
    };
    final reviews = <ReviewEvent>[
      ReviewEvent.create(
        itemId: words[0].id,
        rating: FsrsRating.good,
        localDate: today.addDays(-2),
        recordedAtUtc: DateTime.utc(2026, 12, 6, 10),
        deviceId: 'test',
      ),
    ];

    test(
        'includes RecognitionTask for low-rep kana when includeRecognition is true',
        () {
      final plan = ReviewPlan.build(
        learnedItems: items,
        cards: cards,
        reviews: reviews,
        words: words,
        lessons: lessons,
        today: today,
        writingOnly: false,
        includeRecognition: true,
        distractorPool: items,
        random: Random(1),
      );

      final rec = plan.tasks.whereType<RecognitionTask>().toList();
      expect(rec.any((t) => t.item.id == items[0].id), isTrue);
      // High-rep kana (reps >= 3) stays writing-only.
      expect(rec.any((t) => t.item.id == items[1].id), isFalse);
    });

    test('supports quick category filters (writing, words, grammar)', () {
      final onlyWords = ReviewPlan.build(
        learnedItems: items,
        cards: cards,
        reviews: reviews,
        words: words,
        lessons: lessons,
        today: today,
        writingOnly: false,
        filter: ReviewCategoryFilter.words,
      );
      expect(onlyWords.tasks.every((t) => t is WordTask), isTrue);
      expect(onlyWords.tasks, hasLength(1));

      final onlyWriting = ReviewPlan.build(
        learnedItems: items,
        cards: cards,
        reviews: reviews,
        words: words,
        lessons: lessons,
        today: today,
        writingOnly: false,
        filter: ReviewCategoryFilter.writing,
      );
      expect(onlyWriting.tasks.every((t) => t is WritingTask), isTrue);
    });

    test('builds weak-points practice session even when nothing is due today',
        () {
      final futureCards = <String, FsrsCard>{
        for (final entry in cards.entries)
          entry.key: FsrsCard(
            itemId: entry.value.itemId,
            state: entry.value.state,
            stability: entry.value.stability,
            difficulty: entry.value.difficulty,
            reps: entry.value.reps,
            lapses: entry.value.lapses,
            lastReviewDate: entry.value.lastReviewDate,
            dueDate: today.addDays(10),
          ),
      };

      final weak = ReviewPlan.weakPoints(
        learnedItems: items,
        cards: futureCards,
        words: words,
        limit: 5,
      );
      expect(weak.tasks, isNotEmpty);
      expect(weak.dueCount, equals(0));
      expect(weak.tasks.first.itemId, equals(items[0].id));
    });
  });

  group('Decision #5: PlacementQuiz and masteredScripts unlock', () {
    test(
        'builds 10 balanced questions for hiragana and grades >= 80% as passed',
        () {
      final quiz = PlacementQuiz.build(
        catalog: catalog,
        script: 'hiragana',
        random: Random(42),
      );

      expect(quiz.questions, hasLength(10));
      expect(quiz.questions.where((q) => q.audioPrompt), hasLength(5));
      expect(quiz.questions.where((q) => !q.audioPrompt), hasLength(5));
      for (final q in quiz.questions) {
        expect(q.options, hasLength(4));
        expect(q.options.toSet(), hasLength(4));
        expect(q.options.any((o) => o.id == q.target.id), isTrue);
      }

      expect(PlacementQuiz.passed(correct: 8, total: 10), isTrue);
      expect(PlacementQuiz.passed(correct: 7, total: 10), isFalse);
    });

    test(
        'masteredScripts unlocks kanji and is cleanly reversible without losing reviews',
        () {
      final withSkip = LearnerProgress(
        catalog: catalog,
        content: content,
        completedBatchIds: const <String>{},
        reviews: const <ReviewEvent>[],
        cards: const <String, FsrsCard>{},
        today: today,
        batchesPerDay: 1,
        masteredScripts: const <String>{'hiragana', 'katakana'},
      );
      expect(withSkip.kanjiOpen, isTrue);
      expect(withSkip.knownSymbols.contains('あ'), isTrue);
      expect(withSkip.knownSymbols.contains('ア'), isTrue);

      final reverted = LearnerProgress(
        catalog: catalog,
        content: content,
        completedBatchIds: const <String>{},
        reviews: const <ReviewEvent>[],
        cards: const <String, FsrsCard>{},
        today: today,
        batchesPerDay: 1,
        masteredScripts: const <String>{},
      );
      expect(reverted.kanjiOpen, isFalse);
    });
  });

  group('Decision #16: StrokePoint pressure clamping', () {
    test('defaults pressure to 0.5 and clamps out-of-range or NaN values', () {
      const pDefault = StrokePoint(10, 20);
      expect(pDefault.pressure, equals(0.5));
      expect(StrokePoint.withPressure(10, 20, 0.85).pressure, equals(0.85));
      expect(StrokePoint.withPressure(10, 20, -1.0).pressure, equals(0.0));
      expect(StrokePoint.withPressure(10, 20, 5.0).pressure, equals(1.0));
      expect(
          StrokePoint.withPressure(10, 20, double.nan).pressure, equals(0.5));
    });
  });
}
