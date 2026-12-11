import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

const String _jp = 'NotoSerifJP';

/// One exercise, the same in a lesson, a review and word practice. Give it a
/// new key for each exercise so the picked option and built tiles reset.
class ExerciseView extends StatefulWidget {
  const ExerciseView({
    super.key,
    required this.controller,
    required this.exercise,
    required this.answered,
    required this.onAnswer,
    this.prompt,
    this.onListen,
    this.hideSentence = false,
    this.seed = 0,
  });

  final AppController controller;
  final LessonExercise exercise;

  /// Null until answered, then whether the answer was right.
  final bool? answered;
  final ValueChanged<bool> onAnswer;

  /// Replaces the exercise's own prompt, for exercises built in code.
  final String? prompt;

  /// Replaces playing the exercise's sentence audio.
  final VoidCallback? onListen;

  /// A listening question shows its sentence only once answered.
  final bool hideSentence;

  /// Changes the tile order, so a retry is not the same picture as before.
  final int seed;

  @override
  State<ExerciseView> createState() => _ExerciseViewState();
}

class _ExerciseViewState extends State<ExerciseView> {
  String? _picked;
  final List<int> _built = <int>[];
  late final List<String> _tiles = switch (widget.exercise) {
    BuildExercise(:final tiles, :final srsItemId) => List<String>.of(tiles)
      ..shuffle(math.Random(srsItemId.hashCode ^ widget.seed)),
    _ => const <String>[],
  };

  AppController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final e = widget.exercise;
    final answered = widget.answered;
    final (sentence, audio) = switch (e) {
      ChooseExercise(:final sentence, :final audio) => (sentence, audio),
      MeaningExercise(:final sentence, :final audio) => (sentence, audio),
      BuildExercise() => (null, null),
    };
    final listen = widget.onListen ??
        (audio == null ? null : () => c.playSentenceAudio(audio));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          widget.prompt ?? e.promptFor(c.uiLocale),
          style: TextStyle(fontSize: 17, color: palette.inkSecondary),
        ),
        const SizedBox(height: 20),
        if (sentence != null && (!widget.hideSentence || answered != null))
          Text(
            sentence,
            style: TextStyle(
                fontFamily: _jp, fontSize: 28, color: palette.inkPrimary),
          ),
        if (listen != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: listen,
              icon: const Icon(Icons.volume_up_rounded),
              label: Text(c.t('lesson.listen')),
            ),
          ),
        const SizedBox(height: 24),
        switch (e) {
          ChooseExercise() => _choose(palette, e, answered),
          MeaningExercise() => _meaning(palette, e, answered),
          BuildExercise() => _build(palette, e, answered),
        },
      ],
    );
  }

  void _answer(bool correct) => widget.onAnswer(correct);

  Widget _option(ShirubePalette palette,
      {required String label,
      required bool jp,
      required bool? picked,
      bool selected = false,
      required VoidCallback? onTap}) {
    final color = switch (picked) {
      true => palette.strokeOverlayMatch,
      false => palette.hankoSeal,
      null => selected ? palette.accentIndigo : palette.hairline,
    };
    final bg = switch (picked) {
      true => palette.strokeOverlayMatch.withValues(alpha: 0.14),
      false => palette.hankoSeal.withValues(alpha: 0.14),
      null => selected ? palette.accentIndigo.withValues(alpha: 0.14) : null,
    };
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        backgroundColor: bg,
        side: BorderSide(
            color: color, width: (picked != null || selected) ? 2 : 1),
        foregroundColor: palette.inkPrimary,
      ),
      child: Text(label,
          style: jp
              ? const TextStyle(fontFamily: _jp, fontSize: 22)
              : const TextStyle(fontSize: 16)),
    );
  }

  Widget _choose(ShirubePalette palette, ChooseExercise e, bool? answered) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              for (final option in e.options)
                _option(
                  palette,
                  label: option,
                  jp: true,
                  selected: answered == null && _picked == option,
                  picked: answered == null
                      ? null
                      : option == e.answer
                          ? true
                          : option == _picked
                              ? false
                              : null,
                  onTap: answered != null
                      ? null
                      : () {
                          unawaited(HapticFeedback.selectionClick());
                          setState(() => _picked = option);
                        },
                ),
            ],
          ),
          if (answered == null) ...<Widget>[
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _picked == null
                    ? null
                    : () => _answer(e.isCorrect(_picked!)),
                child: Text(c.t('lesson.check')),
              ),
            ),
          ],
        ],
      );

  Widget _meaning(ShirubePalette palette, MeaningExercise e, bool? answered) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < e.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _option(
                palette,
                label: e.optionFor(i, c.uiLocale),
                jp: false,
                selected: answered == null && _picked == '$i',
                picked: answered == null
                    ? null
                    : i == e.answer
                        ? true
                        : '$i' == _picked
                            ? false
                            : null,
                onTap: answered != null
                    ? null
                    : () {
                        unawaited(HapticFeedback.selectionClick());
                        setState(() => _picked = '$i');
                      },
              ),
            ),
          if (answered == null) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _picked == null
                    ? null
                    : () => _answer(e.isCorrect(int.parse(_picked!))),
                child: Text(c.t('lesson.check')),
              ),
            ),
          ],
        ],
      );

  Widget _build(ShirubePalette palette, BuildExercise e, bool? answered) {
    TextStyle jp(Color color) =>
        TextStyle(fontFamily: _jp, fontSize: 22, color: color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.guideLine))),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final i in _built)
                ActionChip(
                  label: Text(_tiles[i], style: jp(palette.inkPrimary)),
                  onPressed: answered != null
                      ? null
                      : () {
                          unawaited(HapticFeedback.selectionClick());
                          unawaited(c.playKanaSymbolAudio(_tiles[i]));
                          setState(() => _built.remove(i));
                        },
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (var i = 0; i < _tiles.length; i++)
              if (!_built.contains(i))
                ActionChip(
                  label: Text(_tiles[i], style: jp(palette.inkPrimary)),
                  onPressed: answered != null
                      ? null
                      : () {
                          unawaited(HapticFeedback.selectionClick());
                          unawaited(c.playKanaSymbolAudio(_tiles[i]));
                          setState(() => _built.add(i));
                        },
                ),
          ],
        ),
        if (answered == null) ...<Widget>[
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              TextButton(
                onPressed: _built.isEmpty ? null : () => setState(_built.clear),
                child: Text(c.t('lesson.clear')),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _built.length != e.blocks.length
                    ? null
                    : () => _answer(e.isCorrect(
                        <String>[for (final i in _built) _tiles[i]])),
                child: Text(c.t('lesson.check')),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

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
