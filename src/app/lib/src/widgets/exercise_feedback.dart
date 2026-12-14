import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

/// What follows an answer: right, or the right answer and why, then the
/// button to go on.
class ExerciseFeedback extends StatelessWidget {
  const ExerciseFeedback({
    super.key,
    required this.controller,
    required this.exercise,
    required this.answered,
    required this.onNext,
    this.answerText,
    this.why,
  });

  final AppController controller;
  final LessonExercise exercise;
  final bool answered;
  final VoidCallback onNext;

  /// Replaces the answer shown after a mistake.
  final String? answerText;

  /// Replaces the exercise's own explanation.
  final String? why;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final e = exercise;
    final answer = answerText ??
        switch (e) {
          ChooseExercise() => e.answer,
          MeaningExercise() => e.optionFor(e.answer, c.uiLocale),
          BuildExercise() => e.blocks.join(' '),
        };
    final explanation = why ?? e.whyFor(c.uiLocale);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (answered)
          Text(c.t('lesson.right'),
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.strokeOverlayMatch))
        else ...<Widget>[
          Text(
            c.t('lesson.wrong', <String, Object>{'answer': answer}),
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: palette.hankoSeal),
          ),
          if (explanation != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(explanation,
                style: TextStyle(
                    fontSize: 15, height: 1.5, color: palette.inkPrimary)),
          ],
        ],
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: onNext,
          child: Text(c.t('lesson.next')),
        ),
      ],
    );
  }
}
