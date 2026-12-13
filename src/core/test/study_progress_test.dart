import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

ReviewEvent _review(String itemId, CivilDate day,
        [FsrsRating rating = FsrsRating.good]) =>
    ReviewEvent.create(
      itemId: itemId,
      rating: rating,
      localDate: day,
      recordedAtUtc: DateTime.utc(day.year, day.month, day.day, 12),
      deviceId: 'test',
    );

void main() {
  final today = CivilDate(2026, 12, 5);
  final yesterday = CivilDate(2026, 12, 4);

  group('KanaCoverage', () {
    final coverage = KanaCoverage(<String>['わ', 'た', 'し', 'き', 'きゃ', 'は']);

    test('lists the taught kana a text still needs', () {
      expect(coverage.missing('わたしは', <String>{'わ', 'た'}), <String>['し', 'は']);
      expect(coverage.missing('わたしは', <String>{'わ', 'た', 'し', 'は'}), isEmpty);
    });

    test('ignores punctuation and glyphs the app does not teach', () {
      expect(coverage.missing('わたし。ー？ 日', <String>{'わ', 'た', 'し'}), isEmpty);
    });

    test('a small kana is covered once its combined syllable is known', () {
      expect(coverage.missing('きゃ', <String>{'き'}), <String>['ゃ']);
      expect(coverage.missing('きゃ', <String>{'き', 'きゃ'}), isEmpty);
    });
  });

  group('DailyGoal', () {
    final studyItems = <String>{'a', 'i', 'u', 'e', 'o', 'ka', 'ki'};

    test('needs the reviews cleared and one new batch learned today', () {
      final reviews = <ReviewEvent>[
        _review('a', yesterday),
        _review('a', today),
        for (final id in <String>['i', 'u', 'e', 'o']) _review(id, today),
      ];
      final goal = DailyGoal.compute(
        reviews: reviews,
        studyItemIds: studyItems,
        dueToday: 0,
        today: today,
        batchesPerDay: 1,
        batchSize: 5,
        remainingNewItems: 2,
      );
      expect(goal.newLearnedToday, 4);
      expect(goal.newTarget, 5);
      expect(goal.met, isFalse);
    });

    test('is met when nothing is due and the batch is done', () {
      final goal = DailyGoal.compute(
        reviews: <ReviewEvent>[
          for (final id in <String>['a', 'i', 'u', 'e', 'o'])
            _review(id, today),
        ],
        studyItemIds: studyItems,
        dueToday: 0,
        today: today,
        batchesPerDay: 1,
        batchSize: 5,
        remainingNewItems: 2,
      );
      expect(goal.met, isTrue);
      expect(
          DailyGoal.compute(
            reviews: const <ReviewEvent>[],
            studyItemIds: studyItems,
            dueToday: 3,
            today: today,
            batchesPerDay: 1,
            batchSize: 5,
            remainingNewItems: 0,
          ).met,
          isFalse);
    });

    test('with no new kana left the goal is only the reviews', () {
      final goal = DailyGoal.compute(
        reviews: const <ReviewEvent>[],
        studyItemIds: studyItems,
        dueToday: 0,
        today: today,
        batchesPerDay: 2,
        batchSize: 5,
        remainingNewItems: 0,
      );
      expect(goal.newTarget, 0);
      expect(goal.met, isTrue);
    });

    test('grammar and word reviews never count as new kana', () {
      final goal = DailyGoal.compute(
        reviews: <ReviewEvent>[_review('ja:grammar:x:drill_1', today)],
        studyItemIds: studyItems,
        dueToday: 0,
        today: today,
        batchesPerDay: 1,
        batchSize: 5,
        remainingNewItems: 7,
      );
      expect(goal.newLearnedToday, 0);
    });

    test('a clock moved back does not count future reviews as today', () {
      final goal = DailyGoal.compute(
        reviews: <ReviewEvent>[
          for (final id in <String>['a', 'i', 'u', 'e', 'o'])
            _review(id, CivilDate(2026, 12, 9)),
        ],
        studyItemIds: studyItems,
        dueToday: 0,
        today: today,
        batchesPerDay: 1,
        batchSize: 5,
        remainingNewItems: 2,
      );
      expect(goal.newLearnedToday, 0);
    });
  });

  group('StudyPath', () {
    StudyPath path({
      int hira = 0,
      int kata = 0,
      int words = 0,
      int grammar = 0,
      int kanji = 0,
      int kanjiTotal = 0,
    }) =>
        StudyPath.compute(
          hiragana: (hira, 104),
          katakana: (kata, 104),
          words: (words, 30),
          grammar: (grammar, 20),
          kanji: (kanji, kanjiTotal),
        );

    test('starts at hiragana', () {
      final p = path(hira: 5);
      expect(p.current.kind, StudyStageKind.hiragana);
      expect(p.currentIndex, 0);
      expect(p.current.done, 5);
      expect(p.current.total, 104);
    });

    test('moves to the first stage that is not finished', () {
      expect(path(hira: 104).current.kind, StudyStageKind.katakana);
      expect(path(hira: 104, kata: 104, words: 30).current.kind,
          StudyStageKind.grammar);
    });

    test('kanji open only after both kana scripts', () {
      expect(path(hira: 104, kanjiTotal: 80).stages.last.available, isFalse);
      expect(path(hira: 104, kata: 104, kanjiTotal: 80).stages.last.available,
          isTrue);
    });

    test('a stage with no content yet is shown as coming soon', () {
      final p = path(hira: 104, kata: 104, words: 30, grammar: 20);
      expect(p.current.kind, StudyStageKind.kanji);
      expect(p.current.comingSoon, isTrue);
    });
  });

  group('GrammarProgress', () {
    test('locks lessons until their kana are known and tracks completion', () {
      final lessons = loadTestContent().lessons;
      final coverage =
          KanaCoverage(JapaneseKanaCatalog.build().items.map((i) => i.symbol));
      final none = GrammarProgress.compute(
        lessons: lessons,
        coverage: coverage,
        knownSymbols: const <String>{},
        reviews: const <ReviewEvent>[],
      );
      expect(none.every((s) => !s.unlocked), isTrue);
      expect(none.first.missingKana, isNotEmpty);

      final first = lessons.first;
      final allKana =
          JapaneseKanaCatalog.build().items.map((i) => i.symbol).toSet();
      final done = GrammarProgress.compute(
        lessons: lessons,
        coverage: coverage,
        knownSymbols: allKana,
        reviews: <ReviewEvent>[
          for (final e in first.exercises) ...<ReviewEvent>[
            _review(e.srsItemId, today, FsrsRating.again),
            _review(e.srsItemId, today),
          ],
        ],
      );
      expect(done.every((s) => s.unlocked), isTrue);
      expect(done.first.completed, isTrue);
      expect(done[1].completed, isFalse);
    });

    test(
        'a completed grammar lesson unlocks the next lesson without kana gating',
        () {
      final lessons = loadTestContent().lessons;
      final first = lessons.first;
      final coverage =
          KanaCoverage(JapaneseKanaCatalog.build().items.map((i) => i.symbol));
      final statuses = GrammarProgress.compute(
        lessons: lessons,
        coverage: coverage,
        knownSymbols: const <String>{},
        reviews: <ReviewEvent>[
          for (final exercise in first.exercises)
            _review(exercise.srsItemId, today),
        ],
      );

      expect(statuses.first.completed, isTrue);
      expect(statuses[1].missingKana, isNotEmpty);
      expect(statuses[1].unlocked, isTrue);
      expect(statuses[2].unlocked, isFalse);
    });
  });
}
