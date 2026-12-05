import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'ai_tutor_dialog.dart';

const String _jp = 'NotoSerifJP';

class LessonPlayerScreen extends StatefulWidget {
  const LessonPlayerScreen({
    super.key,
    required this.controller,
    required this.lesson,
  });

  final AppController controller;
  final GrammarLesson lesson;

  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  late final LessonSession _session = LessonSession(widget.lesson);
  GrammarToken? _token;
  final List<int> _built = <int>[];

  AppController get c => widget.controller;

  Future<void> _answer(bool correct) async {
    final screen = _session.current as ExerciseScreen;
    setState(() => _session.answer(correct: correct));
    await c.recordLessonAnswer(screen.exercise, correct: correct);
  }

  void _next() => setState(() {
        _session.next();
        _token = null;
        _picked = null;
        _built.clear();
      });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.canvasBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _session.finished
                ? _finished(palette)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _header(palette),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                          child: switch (_session.current) {
                            StepScreen(:final step) => _step(palette, step),
                            ExampleScreen(:final example) =>
                              _example(palette, example),
                            ExerciseScreen(:final exercise, :final retry) =>
                              _exercise(palette, exercise, retry),
                          },
                        ),
                      ),
                      _footer(palette),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _header(ShirubePalette palette) {
    final done = _session.position;
    final total = _session.total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: c.t('lesson.exit'),
            icon: Icon(Icons.close_rounded, color: palette.inkSecondary),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Semantics(
              label: c.t('lesson.progress', <String, Object>{
                'n': done + 1,
                'total': total,
              }),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: (done + 1) / total,
                  minHeight: 3,
                  color: palette.inkPrimary,
                  backgroundColor: palette.hairline,
                ),
              ),
            ),
          ),
          if (c.aiConfig.isEnabled)
            IconButton(
              tooltip: c.t('ai.ask_tutor'),
              icon: Icon(Icons.auto_awesome_rounded,
                  size: 20, color: palette.inkSecondary),
              onPressed: () => showAiTutorDialog(context, c, widget.lesson.id),
            ),
        ],
      ),
    );
  }

  Widget _step(ShirubePalette palette, LessonStep step) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 24),
          if (step.pattern case final pattern?) ...<Widget>[
            Text(
              pattern,
              style: TextStyle(
                fontFamily: _jp,
                fontSize: 34,
                height: 1.3,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 28),
          ],
          Text(
            step.bodyFor(c.uiLocale),
            style:
                TextStyle(fontSize: 19, height: 1.6, color: palette.inkPrimary),
          ),
        ],
      );

  Widget _listen(ShirubePalette palette, String audio) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => c.playSentenceAudio(audio),
          icon: const Icon(Icons.volume_up_rounded),
          label: Text(c.t('lesson.listen')),
        ),
      );

  Widget _example(ShirubePalette palette, GrammarExample example) {
    final token = _token;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 24),
        Wrap(
          spacing: 4,
          runSpacing: 8,
          children: <Widget>[
            for (final t in example.tokens)
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => _token = t),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: identical(t, token)
                        ? palette.elevatedSurface
                        : Colors.transparent,
                    border:
                        Border(bottom: BorderSide(color: palette.guideLine)),
                  ),
                  child: Text(
                    t.surface,
                    style: TextStyle(
                        fontFamily: _jp,
                        fontSize: 30,
                        color: palette.inkPrimary),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        // A fixed line under the sentence, so the sentence never moves when
        // a word is tapped.
        SizedBox(
          height: 52,
          child: Text(
            token == null
                ? c.t('lesson.tap_word')
                : token.reading == null
                    ? c.t('lesson.word_meaning', <String, Object>{
                        'surface': token.surface,
                        'meaning': token.glossFor(c.uiLocale),
                      })
                    : c.t('lesson.word_reading', <String, Object>{
                        'surface': token.surface,
                        'reading': token.reading!,
                        'meaning': token.glossFor(c.uiLocale),
                      }),
            style: TextStyle(
              fontSize: token == null ? 14 : 17,
              color: token == null ? palette.inkSecondary : palette.inkPrimary,
            ),
          ),
        ),
        Text(
          example.translationFor(c.uiLocale),
          style: TextStyle(fontSize: 17, color: palette.inkSecondary),
        ),
        const SizedBox(height: 8),
        _listen(palette, example.audio),
      ],
    );
  }

  Widget _exercise(
      ShirubePalette palette, LessonExercise exercise, bool retry) {
    final answered = _session.answered;
    final sentence = switch (exercise) {
      ChooseExercise(:final sentence) => sentence,
      MeaningExercise(:final sentence) => sentence,
      BuildExercise() => null,
    };
    final audio = switch (exercise) {
      ChooseExercise(:final audio) => audio,
      MeaningExercise(:final audio) => audio,
      BuildExercise() => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (retry)
          Text(c.t('lesson.retry'),
              style: TextStyle(fontSize: 13, color: palette.inkSecondary)),
        const SizedBox(height: 12),
        Text(
          exercise.promptFor(c.uiLocale),
          style: TextStyle(fontSize: 17, color: palette.inkSecondary),
        ),
        const SizedBox(height: 20),
        if (sentence != null)
          Text(
            sentence,
            style: TextStyle(
                fontFamily: _jp, fontSize: 28, color: palette.inkPrimary),
          ),
        if (audio != null) _listen(palette, audio),
        const SizedBox(height: 24),
        switch (exercise) {
          ChooseExercise() => _choose(palette, exercise, answered),
          MeaningExercise() => _meaning(palette, exercise, answered),
          BuildExercise() => _build(palette, exercise, answered),
        },
      ],
    );
  }

  Widget _option(ShirubePalette palette,
      {required String label,
      required bool jp,
      required bool? picked,
      required VoidCallback? onTap}) {
    final color = switch (picked) {
      true => palette.strokeOverlayMatch,
      false => palette.hankoSeal,
      null => palette.hairline,
    };
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        side: BorderSide(color: color, width: picked == null ? 1 : 2),
        foregroundColor: palette.inkPrimary,
      ),
      child: Text(label,
          style: jp
              ? const TextStyle(fontFamily: _jp, fontSize: 22)
              : const TextStyle(fontSize: 16)),
    );
  }

  String? _picked;

  Widget _choose(ShirubePalette palette, ChooseExercise e, bool? answered) =>
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: <Widget>[
          for (final option in e.options)
            _option(
              palette,
              label: option,
              jp: true,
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
                      _picked = option;
                      _answer(e.isCorrect(option));
                    },
            ),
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
                        _picked = '$i';
                        _answer(e.isCorrect(i));
                      },
              ),
            ),
        ],
      );

  Widget _build(ShirubePalette palette, BuildExercise e, bool? answered) {
    final tiles = _tilesFor(e);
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
                  label: Text(tiles[i], style: jp(palette.inkPrimary)),
                  onPressed: answered != null
                      ? null
                      : () => setState(() => _built.remove(i)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (var i = 0; i < tiles.length; i++)
              if (!_built.contains(i))
                ActionChip(
                  label: Text(tiles[i], style: jp(palette.inkPrimary)),
                  onPressed: answered != null
                      ? null
                      : () => setState(() => _built.add(i)),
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
                    : () => _answer(e
                        .isCorrect(<String>[for (final i in _built) tiles[i]])),
                child: Text(c.t('lesson.check')),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Shuffled once per screen and stable across rebuilds, seeded by the
  /// exercise so a retry shows a different order than the first try.
  List<String> _tilesFor(BuildExercise e) {
    final seed = e.srsItemId.hashCode ^ _session.position;
    return _shuffled[seed] ??=
        (List<String>.of(e.tiles)..shuffle(math.Random(seed)));
  }

  final Map<int, List<String>> _shuffled = <int, List<String>>{};

  Widget _footer(ShirubePalette palette) {
    final screen = _session.current;
    final answered = _session.answered;
    final isExercise = screen is ExerciseScreen;
    final String? answerText = switch (screen) {
      ExerciseScreen(exercise: final ChooseExercise e) => e.answer,
      ExerciseScreen(exercise: final MeaningExercise e) =>
        e.optionFor(e.answer, c.uiLocale),
      ExerciseScreen(exercise: final BuildExercise e) => e.blocks.join(' '),
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
      decoration: BoxDecoration(
        color: answered == null ? null : palette.sheetSurface,
        border: Border(top: BorderSide(color: palette.hairline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (answered == true)
            Text(c.t('lesson.right'),
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: palette.strokeOverlayMatch)),
          if (answered == false && isExercise) ...<Widget>[
            Text(
              c.t('lesson.wrong', <String, Object>{'answer': answerText ?? ''}),
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.hankoSeal),
            ),
            if (screen.exercise.whyFor(c.uiLocale) case final why?) ...<Widget>[
              const SizedBox(height: 6),
              Text(why,
                  style: TextStyle(
                      fontSize: 15, height: 1.5, color: palette.inkPrimary)),
            ],
          ],
          if (answered != null) const SizedBox(height: 12),
          if (!isExercise || answered != null)
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              onPressed: _next,
              child: Text(c.t('lesson.next')),
            ),
        ],
      ),
    );
  }

  Widget _finished(ShirubePalette palette) {
    final total = widget.lesson.exercises.length;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            c.t('lesson.finished'),
            style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            widget.lesson.titleFor(c.uiLocale),
            style: TextStyle(fontSize: 17, color: palette.inkSecondary),
          ),
          const SizedBox(height: 20),
          Text(
            c.t('lesson.finished_score', <String, Object>{
              'right': _session.firstTryRight,
              'total': total,
            }),
            style: TextStyle(fontSize: 17, color: palette.inkPrimary),
          ),
          const SizedBox(height: 32),
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(c.t('lesson.finish')),
          ),
        ],
      ),
    );
  }
}
