import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import 'kana_coverage.dart';
import 'models.dart';

class GrammarLessonStatus {
  const GrammarLessonStatus({
    required this.lesson,
    required this.missingKana,
    required this.unlocked,
    required this.completed,
  });

  final GrammarLesson lesson;
  final List<String> missingKana;

  /// Every drill answered correctly at least once. Read from the synced review
  /// log, so a lesson finished on the PC also counts on the phone.
  final bool completed;

  final bool unlocked;
}

class GrammarProgress {
  /// Known kana only grow (learned items are never forgotten by the catalog),
  /// so a lesson that opened once stays open without storing anything.
  static List<GrammarLessonStatus> compute({
    required List<GrammarLesson> lessons,
    required KanaCoverage coverage,
    required Set<String> knownSymbols,
    required Iterable<ReviewEvent> reviews,
  }) {
    final answeredRight = rightAnswers(reviews);
    final ordered = List<GrammarLesson>.of(lessons)
      ..sort((a, b) => a.order.compareTo(b.order));
    var previousCompleted = false;
    final statuses = <GrammarLessonStatus>[];
    for (final lesson in ordered) {
      final missingKana = coverage.missing(_textOf(lesson), knownSymbols);
      final completed = isCompleted(lesson, answeredRight);
      statuses.add(GrammarLessonStatus(
          lesson: lesson,
          missingKana: missingKana,
          unlocked: missingKana.isEmpty || completed || previousCompleted,
          completed: completed,
        ));
      previousCompleted = completed;
    }
    return List<GrammarLessonStatus>.unmodifiable(statuses);
  }

  static Set<String> rightAnswers(Iterable<ReviewEvent> reviews) => <String>{
        for (final r in reviews)
          if (r.rating != FsrsRating.again) r.itemId,
      };

  /// In 0.3.1 every lesson had one drill, `<id>:drill_1`, and answering it
  /// finished the lesson. That drill keeps its id as the lesson's first
  /// exercise, so a lesson finished then stays finished after new exercises
  /// were added.
  static bool isCompleted(GrammarLesson lesson, Set<String> answeredRight) =>
      answeredRight.contains('${lesson.id}:drill_1') ||
      lesson.exercises.every((e) => answeredRight.contains(e.srsItemId));

  static String _textOf(GrammarLesson lesson) => <String>[
        for (final e in lesson.examples) e.sentence,
        for (final e in lesson.exercises)
          ...switch (e) {
            ChooseExercise() => <String>[e.sentence ?? '', ...e.options],
            MeaningExercise() => <String>[e.sentence],
            BuildExercise() => e.tiles,
          },
      ].join();
}
