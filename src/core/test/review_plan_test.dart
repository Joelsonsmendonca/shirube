import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

final _day = CivilDate(2026, 12, 5);

FsrsCard _card(String id, {CivilDate? due, int reps = 1}) => FsrsCard(
      itemId: id,
      state: FsrsCardState.review,
      stability: 3,
      difficulty: 5,
      reps: reps,
      lapses: 0,
      lastReviewDate: _day.addDays(-3),
      dueDate: due ?? _day,
    );

ReviewEvent _seen(String id, CivilDate on, [int minute = 0]) =>
    ReviewEvent.create(
      itemId: id,
      rating: FsrsRating.good,
      localDate: on,
      recordedAtUtc: DateTime.utc(on.year, on.month, on.day, 12, minute),
      deviceId: 'test',
    );

WordEntry _word(int i) => WordEntry(
      id: 'ja:word:w$i',
      language: 'ja',
      script: 'hiragana',
      text: 'あ',
      reading: 'a',
      translations: <String, String>{'en': 'w$i', 'pt-BR': 'w$i', 'es': 'w$i'},
    );

GrammarLesson _lesson(int exercises) => GrammarLesson(
      id: 'ja:grammar:x',
      language: 'ja',
      kind: LessonKind.grammar,
      level: 'N5',
      order: 1,
      titles: const <String, String>{'en': 'x'},
      steps: const <LessonStep>[
        LessonStep(body: <String, String>{'en': 'x'})
      ],
      examples: const <GrammarExample>[],
      exercises: <LessonExercise>[
        for (var i = 0; i < exercises; i++)
          ChooseExercise(
            srsItemId: 'ja:grammar:x:e$i',
            prompt: const <String, String>{'en': 'x'},
            sentence: 'あ',
            options: const <String>['あ', 'い'],
            answer: 'あ',
          ),
      ],
    );

void main() {
  final kana = JapaneseKanaCatalog.build().items;

  ReviewPlan plan({
    int writingDue = 0,
    int writingLearned = 0,
    int words = 0,
    int exercises = 0,
    CivilDate? firstSeen,
    CivilDate? today,
    bool writingOnly = false,
  }) {
    final seen = firstSeen ?? _day.addDays(-3);
    final learned = kana.take(writingDue + writingLearned).toList();
    final cards = <String, FsrsCard>{
      for (final (i, item) in learned.indexed)
        item.id: _card(item.id, due: i < writingDue ? _day : _day.addDays(5)),
      for (var i = 0; i < words; i++) 'ja:word:w$i': _card('ja:word:w$i'),
      for (var i = 0; i < exercises; i++)
        'ja:grammar:x:e$i': _card('ja:grammar:x:e$i'),
    };
    return ReviewPlan.build(
      learnedItems: learned,
      cards: cards,
      reviews: <ReviewEvent>[
        for (var i = 0; i < words; i++) _seen('ja:word:w$i', seen, i),
        for (var i = 0; i < exercises; i++) _seen('ja:grammar:x:e$i', seen, i),
      ],
      words: <WordEntry>[for (var i = 0; i < 30; i++) _word(i)],
      lessons: <GrammarLesson>[_lesson(30)],
      today: today ?? _day,
      writingOnly: writingOnly,
    );
  }

  int count<T extends ReviewTask>(ReviewPlan p) =>
      p.tasks.whereType<T>().length;

  test('at most 10 new words and 10 new grammar items enter review a day', () {
    final p = plan(writingDue: 40, words: 15, exercises: 12, firstSeen: _day);
    expect(count<WordTask>(p), 10);
    expect(count<ExerciseTask>(p), 10);
  });

  test('the ones left out enter on the next days', () {
    final p = plan(
        writingDue: 40, words: 15, exercises: 12, firstSeen: _day.addDays(-1));
    expect(count<WordTask>(p), 15);
    expect(count<ExerciseTask>(p), 12);
  });

  test('only words already practised are reviewed', () {
    final p = plan(writingDue: 40, words: 3);
    expect(p.tasks.whereType<WordTask>().map((t) => t.word.id).toSet(),
        <String>{'ja:word:w0', 'ja:word:w1', 'ja:word:w2'});
  });

  test('writing is never less than half, padded with learned kana', () {
    final p = plan(writingDue: 2, writingLearned: 3, words: 6);
    final writing = count<WritingTask>(p);
    final others = p.tasks.length - writing;
    expect(writing, 5);
    expect(others, 5);
    expect(p.tasks.first, isA<WritingTask>());
    expect(p.tasks[1], isA<WordTask>());
    expect(p.tasks.whereType<WritingTask>().where((t) => t.due), hasLength(2));
  });

  test('the goal counts what is due, not the padding', () {
    final p = plan(writingDue: 2, writingLearned: 3, words: 6);
    expect(p.dueCount, 2 + 6);
  });

  test('writing only leaves words and grammar out of the session and goal', () {
    final p =
        plan(writingDue: 2, writingLearned: 3, words: 6, writingOnly: true);
    expect(p.tasks.every((t) => t is WritingTask && t.due), isTrue);
    expect(p.tasks, hasLength(2));
    expect(p.dueCount, 2);
  });

  test('nothing due means an empty session', () {
    final p = plan(writingLearned: 5);
    expect(p.tasks, isEmpty);
    expect(p.dueCount, 0);
  });

  test('before the first kana, lesson answers wait for writing to pair with',
      () {
    final p = plan(exercises: 3);
    expect(p.tasks, isEmpty);
    expect(p.dueCount, 0);
  });
}
