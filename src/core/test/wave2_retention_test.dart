import 'dart:math';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

void main() {
  final catalog = JapaneseKanaCatalog.build();
  final content = loadTestContent();
  final today = CivilDate(2026, 12, 11);

  group('Decision #5: Same-day learning & lapse reviews stay pinned to D+1',
      () {
    final engine = FsrsEngine();

    test('Studio + BatchFixation on the same day never pushes dueDate past D+1',
        () {
      final first = engine.review(
        FsrsCard.initial('ja:hiragana:ku'),
        FsrsRating.good,
        reviewedOn: today,
      );
      expect(first.dueDate, equals(today.addDays(1)));

      final secondSameDay = engine.review(
        first,
        FsrsRating.good,
        reviewedOn: today,
      );
      expect(secondSameDay.dueDate, equals(today.addDays(1)));

      final thirdEasySameDay = engine.review(
        secondSameDay,
        FsrsRating.easy,
        reviewedOn: today,
      );
      expect(thirdEasySameDay.dueDate, equals(today.addDays(1)));
    });

    test('requeue Good right after an Again lapse on the same day stays on D+1',
        () {
      var card = engine.review(
        FsrsCard.initial('ja:hiragana:ki'),
        FsrsRating.good,
        reviewedOn: today.addDays(-5),
      );
      card =
          engine.review(card, FsrsRating.good, reviewedOn: today.addDays(-4));
      final lapsed = engine.review(card, FsrsRating.again, reviewedOn: today);
      expect(lapsed.dueDate, equals(today.addDays(1)));

      final requeueRight =
          engine.review(lapsed, FsrsRating.good, reviewedOn: today);
      expect(requeueRight.dueDate, equals(today.addDays(1)));
    });

    test('once reviewed on D+1, spacing grows normally beyond 1 day', () {
      var card = engine.review(
        FsrsCard.initial('ja:hiragana:ka'),
        FsrsRating.good,
        reviewedOn: today,
      );
      card = engine.review(card, FsrsRating.good, reviewedOn: today);
      expect(card.dueDate, equals(today.addDays(1)));

      final nextDay = engine.review(
        card,
        FsrsRating.good,
        reviewedOn: today.addDays(1),
      );
      expect(nextDay.dueDate.daysSince(today.addDays(1)), greaterThan(1));
    });
  });

  group('Decision #7: Two-level review (reading first -> writing) + FSRS', () {
    final items = catalog.items.take(6).toList();
    final words = content.words.take(2).toList();
    final lessons = content.lessons.take(1).toList();

    ReviewEvent ev(String id, CivilDate d, FsrsRating r, int min) =>
        ReviewEvent.create(
          itemId: id,
          rating: r,
          localDate: d,
          recordedAtUtc: DateTime.utc(d.year, d.month, d.day, 10, min),
          deviceId: 'test',
        );

    test(
        'same-day Studio + Fixation counts as 1 distinct day so D+1 uses reading-first FSRS recognition',
        () {
      final d0 = today.addDays(-1);
      final reviews = <ReviewEvent>[
        ev(items[0].id, d0, FsrsRating.good, 1),
        ev(items[0].id, d0, FsrsRating.good, 3),
        // Mature item: 3 distinct successful days -> writing only.
        ev(items[1].id, today.addDays(-10), FsrsRating.good, 1),
        ev(items[1].id, today.addDays(-8), FsrsRating.good, 1),
        ev(items[1].id, today.addDays(-4), FsrsRating.good, 1),
      ];
      final cards = SyncReducer.rebuildCards(reviews);
      // Force mature card due today for the test.
      final dueCards = <String, FsrsCard>{
        ...cards,
        items[1].id: FsrsCard(
          itemId: items[1].id,
          state: FsrsCardState.review,
          stability: 12.0,
          difficulty: 4.0,
          reps: 3,
          lapses: 0,
          lastReviewDate: today.addDays(-4),
          dueDate: today,
        ),
      };

      final plan = ReviewPlan.build(
        learnedItems: items,
        cards: dueCards,
        reviews: reviews,
        words: words,
        lessons: lessons,
        today: today,
        writingOnly: false,
        includeRecognition: true,
        distractorPool: items,
        random: Random(5),
      );

      final item0Tasks =
          plan.tasks.where((t) => t.itemId == items[0].id).toList();
      expect(item0Tasks, hasLength(1));
      expect(item0Tasks.single, isA<RecognitionTask>());
      final rec = item0Tasks.single as RecognitionTask;
      expect(rec.due, isTrue);
      expect(rec.recordToFsrs, isTrue);

      final item1Tasks =
          plan.tasks.where((t) => t.itemId == items[1].id).toList();
      expect(item1Tasks, hasLength(1));
      expect(item1Tasks.single, isA<WritingTask>());
    });

    test(
        'weakPoints uses FSRS recognition first for high-lapse/low-stability items',
        () {
      final cards = <String, FsrsCard>{
        items[0].id: FsrsCard(
          itemId: items[0].id,
          state: FsrsCardState.relearning,
          stability: 0.5,
          difficulty: 8.5,
          reps: 4,
          lapses: 3,
          lastReviewDate: today.addDays(-1),
          dueDate: today.addDays(5),
        ),
      };

      final weak = ReviewPlan.weakPoints(
        learnedItems: items,
        cards: cards,
        words: words,
        distractorPool: items,
        random: Random(3),
      );
      expect(weak.tasks.first, isA<RecognitionTask>());
      final rec = weak.tasks.first as RecognitionTask;
      expect(rec.itemId, equals(items[0].id));
      expect(rec.recordToFsrs, isTrue);
    });

    test('reading category filter returns recognition tasks for due kana', () {
      final d0 = today.addDays(-1);
      final reviews = <ReviewEvent>[ev(items[0].id, d0, FsrsRating.good, 1)];
      final cards = SyncReducer.rebuildCards(reviews);

      final plan = ReviewPlan.build(
        learnedItems: items,
        cards: cards,
        reviews: reviews,
        words: words,
        lessons: lessons,
        today: today,
        writingOnly: false,
        filter: ReviewCategoryFilter.reading,
        distractorPool: items,
        random: Random(2),
      );
      expect(plan.tasks, isNotEmpty);
      expect(plan.tasks.every((t) => t is RecognitionTask), isTrue);
    });
  });

  group('Decision #6: KanaSprintSession (fast reading drill)', () {
    final hiragana =
        catalog.items.where((i) => i.script == 'hiragana').take(10).toList();

    test(
        'builds visual-first alternating sprint from studied items and requeues mistakes',
        () {
      final sprint = KanaSprintSession.build(
        studiedItems: hiragana,
        distractorPool: hiragana,
        questionCount: 12,
        random: Random(11),
      );
      expect(sprint.isEmpty, isFalse);
      expect(sprint.totalCount, equals(12));
      expect(sprint.current!.audioPrompt, isFalse);
      expect(sprint.current!.choices.length, greaterThanOrEqualTo(4));

      final firstId = sprint.current!.item.id;
      final beforeRemaining = sprint.remainingCount;
      sprint.recordAnswer(correct: false, usedHint: true);
      expect(sprint.remainingCount, equals(beforeRemaining));
      expect(sprint.usedHintCount, equals(1));

      var sawRequeued = false;
      var safety = 0;
      while (!sprint.isComplete && safety < 40) {
        safety++;
        if (sprint.current!.item.id == firstId) sawRequeued = true;
        sprint.recordAnswer(correct: true);
      }
      expect(sawRequeued, isTrue);
      expect(sprint.isComplete, isTrue);
    });

    test('prefers studied kanas as distractors instead of unstudied yoon', () {
      final sprint = KanaSprintSession.build(
        studiedItems: hiragana,
        distractorPool: catalog.items,
        questionCount: 10,
        random: Random(4),
      );
      final studiedIds = hiragana.map((i) => i.id).toSet();
      while (!sprint.isComplete) {
        final q = sprint.current!;
        expect(
          q.choices.every((c) => studiedIds.contains(c.id)),
          isTrue,
          reason:
              'All distractors should come from studied kanas when >= 4 studied',
        );
        sprint.recordAnswer(correct: true);
      }
    });

    test('returns clean empty session when no kana studied yet', () {
      final sprint = KanaSprintSession.build(
        studiedItems: const <StudyItem>[],
        distractorPool: hiragana,
      );
      expect(sprint.isEmpty, isTrue);
      expect(sprint.isComplete, isTrue);
    });
  });

  group('Decision #9: Cumulative interleaving in BatchFixationSession', () {
    final rowA = catalog.batches
        .firstWhere((b) => b.id == 'ja:hiragana:row_a')
        .itemIds
        .map((id) => catalog.items.firstWhere((i) => i.id == id))
        .toList();
    final rowKa = catalog.batches
        .firstWhere((b) => b.id == 'ja:hiragana:row_ka')
        .itemIds
        .map((id) => catalog.items.firstWhere((i) => i.id == id))
        .toList();

    test('mixes up to 3 previously studied kanas into recognition and write',
        () {
      final session = BatchFixationSession.build(
        batchItems: rowKa,
        previousItems: rowA,
        distractorPool: <StudyItem>[...rowA, ...rowKa],
        knownSymbols: <String>{
          ...rowA.map((i) => i.symbol),
          ...rowKa.map((i) => i.symbol),
        },
        words: content.words,
        random: Random(7),
      );

      final recIds = <String>{};
      final writeIds = <String>{};
      while (!session.isComplete) {
        final step = session.currentStep!;
        if (step is RecognitionFixationStep) recIds.add(step.item.id);
        if (step is WriteFixationStep) writeIds.add(step.item.id);
        session.recordOutcome(correct: true);
      }
      final prevIds = rowA.map((i) => i.id).toSet();
      expect(recIds.intersection(prevIds).length, inInclusiveRange(1, 3));
      expect(writeIds.intersection(prevIds).length, inInclusiveRange(1, 3));
    });

    test('first batch with empty previousItems skips interleaving cleanly', () {
      final session = BatchFixationSession.build(
        batchItems: rowA,
        previousItems: const <StudyItem>[],
        distractorPool: rowA,
        knownSymbols: rowA.map((i) => i.symbol).toSet(),
        words: const <WordEntry>[],
        random: Random(7),
      );
      var count = 0;
      while (!session.isComplete) {
        count++;
        session.recordOutcome(correct: true);
      }
      expect(count, equals(rowA.length * 2));
    });
  });

  group('Decision #10: Filtered ConfusablePairsDrill by script & studied', () {
    test('filters to studied hiragana groups without leaking katakana', () {
      final questions = ConfusablePairsDrill.buildRound(
        catalog: catalog,
        scriptFilter: 'hiragana',
        studiedSymbols: const <String>{'あ', 'い', 'う', 'え', 'お'},
        seed: 1,
      );
      expect(questions, isNotEmpty);
      expect(questions.every((q) => q.target.script == 'hiragana'), isTrue);
      expect(
        questions
            .every((q) => q.target.symbol == 'あ' || q.target.symbol == 'お'),
        isTrue,
      );
    });

    test(
        'returns empty when no studied symbols match and includeUnstudied is false',
        () {
      final questions = ConfusablePairsDrill.buildRound(
        catalog: catalog,
        scriptFilter: 'hiragana',
        studiedSymbols: const <String>{'い', 'う'},
        includeUnstudied: false,
        seed: 1,
      );
      expect(questions, isEmpty);

      final allHiragana = ConfusablePairsDrill.buildRound(
        catalog: catalog,
        scriptFilter: 'hiragana',
        studiedSymbols: const <String>{'い', 'う'},
        includeUnstudied: true,
        seed: 1,
      );
      expect(allHiragana, isNotEmpty);
      expect(allHiragana.every((q) => q.target.script == 'hiragana'), isTrue);
    });
  });

  group(
      'Decision #1 & #8: Phased KanaStudioSession (visual cues -> check -> guided -> freehand)',
      () {
    final rowKa = catalog.batches
        .firstWhere((b) => b.id == 'ja:hiragana:row_ka')
        .itemIds
        .map((id) => catalog.items.firstWhere((i) => i.id == id))
        .toList();

    test(
        'progresses through all 5 visual cues, then cue check with requeue, then 5 guided, then shuffled 5 freehand',
        () {
      final session = KanaStudioSession.build(
        batchItems: rowKa,
        distractorPool:
            catalog.items.where((i) => i.script == 'hiragana').toList(),
        random: Random(9),
      );

      // Phase 1: all 5 visual cues in batch order.
      expect(session.phase, equals(KanaStudioPhase.visualCue));
      for (var i = 0; i < rowKa.length; i++) {
        expect(session.phase, equals(KanaStudioPhase.visualCue));
        expect(session.currentItem.id, equals(rowKa[i].id));
        session.advanceVisualCue();
      }

      // Phase 2: cue check (visual recognition before writing).
      expect(session.phase, equals(KanaStudioPhase.cueCheck));
      final missedId = session.currentItem.id;
      session.recordCueCheck(correct: false);
      var sawMissedAgain = false;
      var safety = 0;
      while (session.phase == KanaStudioPhase.cueCheck && safety < 20) {
        safety++;
        if (session.currentItem.id == missedId) sawMissedAgain = true;
        session.recordCueCheck(correct: true);
      }
      expect(sawMissedAgain, isTrue);

      // Phase 3: guided tracing for all 5 items.
      expect(session.phase, equals(KanaStudioPhase.guided));
      for (var i = 0; i < rowKa.length; i++) {
        expect(session.currentItem.id, equals(rowKa[i].id));
        session.advanceGuided();
      }

      // Phase 4: shuffled freehand (different order from guided).
      expect(session.phase, equals(KanaStudioPhase.freehand));
      final freehandOrder = <String>[];
      var fSafety = 0;
      while (!session.isComplete && fSafety < 20) {
        fSafety++;
        freehandOrder.add(session.currentItem.id);
        session.recordFreehand(again: false);
      }
      expect(session.isComplete, isTrue);
      expect(freehandOrder, hasLength(rowKa.length));
      expect(freehandOrder, isNot(equals(rowKa.map((i) => i.id).toList())));
    });
  });

  group('Teach-before-test for unseen words in Fixation and Quick Word Session',
      () {
    final rowA = catalog.batches
        .firstWhere((b) => b.id == 'ja:hiragana:row_a')
        .itemIds
        .map((id) => catalog.items.firstWhere((i) => i.id == id))
        .toList();

    test(
        'BatchFixationSession introduces unseen mini-words before quizzing them',
        () {
      final session = BatchFixationSession.build(
        batchItems: rowA,
        distractorPool: rowA,
        knownSymbols: rowA.map((i) => i.symbol).toSet(),
        words: content.words,
        knownWordIds: const <String>{},
        random: Random(7),
      );

      final introduced = <String>{};
      var sawQuiz = false;
      while (!session.isComplete) {
        final step = session.currentStep!;
        if (step is MiniWordIntroStep) {
          introduced.add(step.word.id);
        } else if (step is MiniWordFixationStep) {
          sawQuiz = true;
          expect(
            introduced.contains(step.word.id),
            isTrue,
            reason:
                'Word ${step.word.text} was quizzed before being introduced!',
          );
        }
        session.recordOutcome(correct: true);
      }
      expect(sawQuiz, isTrue);
    });

    test(
        'WordPracticeSession.quickSession introduces unseen words via WordExploreStep before drilling',
        () {
      final targets = content.words.take(4).toList();
      final session = WordPracticeSession.quickSession(
        targets,
        pool: content.words,
        knownWordIds: <String>{targets.first.id},
      );

      final explored = <String>{targets.first.id};
      while (!session.finished) {
        final step = session.current;
        if (step is WordExploreStep) {
          explored.add(step.word.id);
          session.next();
        } else if (step is WordDrillStep) {
          expect(
            explored.contains(step.word.id),
            isTrue,
            reason:
                'Unseen word ${step.word.text} was drilled before WordExploreStep!',
          );
          session.answer(correct: true);
          session.next();
        }
      }
      expect(explored, hasLength(4));
    });
  });
}
