import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

GrammarLesson _lesson() => StudyContentCodec.parseGrammarLesson(jsonEncode(
      <String, Object?>{
        'schemaVersion': 2,
        'lesson': <String, Object?>{
          'id': 'ja:grammar:x',
          'language': 'ja',
          'kind': 'grammar',
          'level': 'pre-n5',
          'order': 1,
          'titles': _loc('X'),
          'steps': <Object?>[
            <String, Object?>{'body': _loc('One.')},
            <String, Object?>{'body': _loc('Two.')},
          ],
          'examples': <Object?>[
            <String, Object?>{
              'sentence': 'これ は ねこ です。',
              'audio': 'x_1',
              'tokens': <Object?>[
                <String, Object?>{'surface': 'これ', 'gloss': _loc('this')},
              ],
              'translations': _loc('This is a cat.'),
            },
          ],
          'exercises': <Object?>[
            for (final n in <int>[1, 2, 3])
              <String, Object?>{
                'type': 'choose',
                'srsItemId': 'ja:grammar:x:e$n',
                'prompt': _loc('Pick.'),
                'sentence': 'これ ＿ ねこ です。',
                'options': <String>['は', 'を'],
                'answer': 'は',
                'why': _loc('は marks the topic.'),
              },
          ],
        },
      },
    ));

void main() {
  test('an exercise can explain its answer', () {
    final e = _lesson().exercises.first;
    expect(e.whyFor('pt-BR'), 'は marks the topic.');
  });

  test('walks the steps, then the examples, then the exercises', () {
    final s = LessonSession(_lesson());
    expect(s.total, 2 + 1 + 3);
    expect((s.current as StepScreen).step.bodyFor('en'), 'One.');
    s.next();
    expect(s.current, isA<StepScreen>());
    s.next();
    expect((s.current as ExampleScreen).example.audio, 'x_1');
    s.next();
    expect((s.current as ExerciseScreen).exercise.srsItemId, 'ja:grammar:x:e1');
    expect(s.position, 3);
  });

  test('a wrong answer comes back at the end until it is right', () {
    final s = LessonSession(_lesson())
      ..next()
      ..next()
      ..next();
    expect(s.answer(correct: false), isFalse);
    s.next();
    expect(s.exerciseId, 'ja:grammar:x:e2');
    s
      ..answer(correct: true)
      ..next()
      ..answer(correct: true)
      ..next();
    expect(s.exerciseId, 'ja:grammar:x:e1');
    expect(s.isRetry, isTrue);
    expect(s.finished, isFalse);
    s
      ..answer(correct: true)
      ..next();
    expect(s.finished, isTrue);
    expect(s.firstTryRight, 2);
  });

  test('next cannot skip an unanswered exercise', () {
    final s = LessonSession(_lesson())
      ..next()
      ..next()
      ..next();
    expect(() => s.next(), throwsStateError);
  });

  test('previous walks back through explanations and examples, stopping at 0',
      () {
    final s = LessonSession(_lesson());
    expect(s.canGoBack, isFalse);
    expect(() => s.previous(), throwsStateError);

    s.next();
    expect(s.position, 1);
    expect(s.canGoBack, isTrue);
    s.next();
    expect(s.current, isA<ExampleScreen>());
    expect(s.canGoBack, isTrue);

    s.previous();
    expect(s.position, 1);
    expect((s.current as StepScreen).step.bodyFor('en'), 'Two.');
    s.previous();
    expect(s.position, 0);
    expect((s.current as StepScreen).step.bodyFor('en'), 'One.');
    expect(s.canGoBack, isFalse);
  });

  test('can go back from the first unanswered exercise to the last example',
      () {
    final s = LessonSession(_lesson())
      ..next()
      ..next()
      ..next();
    expect(s.current, isA<ExerciseScreen>());
    expect(s.canGoBack, isTrue);
    s.previous();
    expect(s.current, isA<ExampleScreen>());
  });

  test('cannot go back once an exercise is answered or into a prior exercise',
      () {
    final s = LessonSession(_lesson())
      ..next()
      ..next()
      ..next();
    s.answer(correct: true);
    expect(s.canGoBack, isFalse);
    expect(() => s.previous(), throwsStateError);

    s.next();
    expect(s.exerciseId, 'ja:grammar:x:e2');
    expect(s.canGoBack, isFalse);
    expect(() => s.previous(), throwsStateError);
  });
}
