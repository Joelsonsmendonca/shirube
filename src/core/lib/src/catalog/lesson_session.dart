import 'models.dart';

sealed class LessonScreen {
  const LessonScreen();
}

class StepScreen extends LessonScreen {
  const StepScreen(this.step);

  final LessonStep step;
}

class ExampleScreen extends LessonScreen {
  const ExampleScreen(this.example);

  final GrammarExample example;
}

/// A reading's whole text at once, so it reads as one story rather than
/// separate sentences.
class ReadingScreen extends LessonScreen {
  const ReadingScreen(this.examples);

  final List<GrammarExample> examples;
}

class ExerciseScreen extends LessonScreen {
  const ExerciseScreen(this.exercise, {this.retry = false});

  final LessonExercise exercise;
  final bool retry;
}

/// One pass through a lesson: its explanation screens, then its examples,
/// then its exercises. A missed exercise is asked again at the end, as many
/// times as needed, so the lesson always ends with every answer right and
/// never takes anything away for a mistake.
class LessonSession {
  LessonSession(this.lesson)
      : _queue = <LessonScreen>[
          for (final step in lesson.steps) StepScreen(step),
          if (lesson.kind == LessonKind.reading)
            ReadingScreen(lesson.examples)
          else
            for (final example in lesson.examples) ExampleScreen(example),
          for (final exercise in lesson.exercises) ExerciseScreen(exercise),
        ];

  final GrammarLesson lesson;
  final List<LessonScreen> _queue;
  int _position = 0;
  bool? _answered;
  int _firstTryRight = 0;

  int get position => _position;
  int get total => _queue.length;
  bool get finished => _position >= _queue.length;
  int get firstTryRight => _firstTryRight;

  LessonScreen get current {
    if (finished) throw StateError('The lesson is finished.');
    return _queue[_position];
  }

  String? get exerciseId => switch (current) {
        ExerciseScreen(:final exercise) => exercise.srsItemId,
        _ => null,
      };

  bool get isRetry => switch (current) {
        ExerciseScreen(:final retry) => retry,
        _ => false,
      };

  /// Null until the current exercise is answered.
  bool? get answered => _answered;

  /// True when the learner can step back to an explanation, example, or
  /// reading screen without undoing an already-answered exercise.
  bool get canGoBack =>
      !finished &&
      _position > 0 &&
      _answered == null &&
      _queue[_position - 1] is! ExerciseScreen;

  bool answer({required bool correct}) {
    final screen = current;
    if (screen is! ExerciseScreen) {
      throw StateError('Only an exercise takes an answer.');
    }
    if (_answered != null) throw StateError('Already answered.');
    _answered = correct;
    if (correct && !screen.retry) _firstTryRight++;
    if (!correct) _queue.add(ExerciseScreen(screen.exercise, retry: true));
    return correct;
  }

  void previous() {
    if (!canGoBack) {
      throw StateError('Cannot go back from this screen.');
    }
    _position--;
  }

  void next() {
    if (current is ExerciseScreen && _answered == null) {
      throw StateError('Answer the exercise first.');
    }
    _answered = null;
    _position++;
  }
}
