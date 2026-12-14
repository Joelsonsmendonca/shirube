import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import 'exercise_feedback.dart';
import 'exercise_view.dart';
import 'word_visual_badge.dart';

/// A practice question about one word, in words practice and in review.
class WordDrillView extends StatelessWidget {
  const WordDrillView({
    super.key,
    required this.controller,
    required this.word,
    required this.drill,
    required this.answered,
    required this.onAnswer,
  });

  final AppController controller;
  final WordEntry word;
  final WordDrill drill;
  final bool? answered;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ExerciseView(
      controller: c,
      exercise: drill.exercise,
      answered: answered,
      onAnswer: onAnswer,
      prompt: switch (drill.kind) {
        WordDrillKind.listen => c.t('words.drill_listen'),
        WordDrillKind.read => c.t('words.drill_read'),
        WordDrillKind.build => c.t('words.drill_build', <String, Object>{
            'meaning': word.translationFor(c.uiLocale),
          }),
        WordDrillKind.context => c.t('words.drill_context'),
      },
      onListen: switch (drill.kind) {
        WordDrillKind.read => null,
        WordDrillKind.context => word.example == null
            ? null
            : () => c.playSentenceAudio(word.example!.audio),
        WordDrillKind.listen || WordDrillKind.build => () =>
            c.playWordAudio(word.id),
      },
      hideSentence: drill.kind == WordDrillKind.listen,
    );
  }
}

class WordDrillFeedback extends StatelessWidget {
  const WordDrillFeedback({
    super.key,
    required this.controller,
    required this.word,
    required this.drill,
    required this.answered,
    required this.onNext,
  });

  final AppController controller;
  final WordEntry word;
  final WordDrill drill;
  final bool answered;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 4, right: 12),
          child: WordVisualBadge(word: word, size: 42),
        ),
        Expanded(
          child: ExerciseFeedback(
            controller: c,
            exercise: drill.exercise,
            answered: answered,
            onNext: onNext,
            answerText: drill.kind == WordDrillKind.build ||
                    drill.kind == WordDrillKind.context
                ? word.text
                : null,
            why: c.t('lesson.word_reading', <String, Object>{
              'surface': word.text,
              'reading': word.reading,
              'meaning': word.translationFor(c.uiLocale),
            }),
          ),
        ),
      ],
    );
  }
}
