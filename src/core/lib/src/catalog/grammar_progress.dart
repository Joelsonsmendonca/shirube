import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import 'kana_coverage.dart';
import 'models.dart';

class GrammarLessonStatus {
  const GrammarLessonStatus({
    required this.lesson,
    required this.missingKana,
    required this.completed,
  });

  final GrammarLesson lesson;
  final List<String> missingKana;

  /// Every drill answered correctly at least once. Read from the synced review
  /// log, so a lesson finished on the PC also counts on the phone.
  final bool completed;

  bool get unlocked => missingKana.isEmpty;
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
    final answeredRight = <String>{
      for (final r in reviews)
        if (r.rating != FsrsRating.again) r.itemId,
    };
    return <GrammarLessonStatus>[
      for (final lesson in lessons)
        GrammarLessonStatus(
          lesson: lesson,
          missingKana: coverage.missing(_textOf(lesson), knownSymbols),
          completed: lesson.drills.isNotEmpty &&
              lesson.drills.every((d) => answeredRight.contains(d.srsItemId)),
        ),
    ];
  }

  static String _textOf(GrammarLesson lesson) => <String>[
        for (final e in lesson.examples) e.sentence,
        for (final d in lesson.drills) ...d.options,
      ].join();
}
