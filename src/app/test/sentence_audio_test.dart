import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

void main() {
  test('every sentence a lesson plays ships as an offline audio file', () {
    final content = testContent();
    final ids = <String>{
      for (final lesson in <GrammarLesson>[
        ...content.lessons,
        ...content.writingLessons,
        ...content.readings,
      ]) ...<String>[
        for (final e in lesson.examples) e.audio,
        for (final e in lesson.exercises)
          if (switch (e) {
            ChooseExercise() => e.audio,
            MeaningExercise() => e.audio,
            BuildExercise() => null,
          }
              case final String audio)
            audio,
      ],
      for (final word in content.words)
        if (word.example case final example?) example.audio,
    };
    final missing = <String>[
      for (final id in ids)
        if (!File('assets/audio/sentence_$id.mp3').existsSync()) id,
    ];
    expect(missing, isEmpty);
  });
}
