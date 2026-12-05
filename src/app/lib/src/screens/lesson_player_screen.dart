import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/exercise_view.dart';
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
  bool _translated = false;

  AppController get c => widget.controller;

  Future<void> _answer(bool correct) async {
    final screen = _session.current as ExerciseScreen;
    setState(() => _session.answer(correct: correct));
    await c.recordLessonAnswer(screen.exercise, correct: correct);
  }

  void _next() => setState(() {
        _session.next();
        _token = null;
        _translated = false;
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
                            ReadingScreen(:final examples) =>
                              _reading(palette, examples),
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

  Widget _tokens(ShirubePalette palette, List<GrammarToken> tokens,
          {required double size}) =>
      Wrap(
        spacing: 4,
        runSpacing: 8,
        children: <Widget>[
          for (final t in tokens)
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _token = t),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: identical(t, _token)
                      ? palette.elevatedSurface
                      : Colors.transparent,
                  border: Border(bottom: BorderSide(color: palette.guideLine)),
                ),
                child: Text(
                  t.surface,
                  style: TextStyle(
                      fontFamily: _jp,
                      fontSize: size,
                      color: palette.inkPrimary),
                ),
              ),
            ),
        ],
      );

  // A fixed-height line, so nothing around it moves when a word is tapped.
  Widget _tokenLine(ShirubePalette palette) {
    final token = _token;
    return SizedBox(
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
    );
  }

  Widget _example(ShirubePalette palette, GrammarExample example) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 24),
          _tokens(palette, example.tokens, size: 30),
          const SizedBox(height: 16),
          _tokenLine(palette),
          Text(
            example.translationFor(c.uiLocale),
            style: TextStyle(fontSize: 17, color: palette.inkSecondary),
          ),
          const SizedBox(height: 8),
          _listen(palette, example.audio),
        ],
      );

  /// The translation stays hidden until asked for, so the learner reads the
  /// Japanese first; the tapped word shows in the footer, always in reach
  /// however far the text is scrolled.
  Widget _reading(ShirubePalette palette, List<GrammarExample> examples) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(c.t('lesson.reading_hint'),
              style: TextStyle(fontSize: 17, color: palette.inkSecondary)),
          const SizedBox(height: 20),
          for (final e in examples)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _tokens(palette, e.tokens, size: 24),
                        if (_translated) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(e.translationFor(c.uiLocale),
                              style: TextStyle(
                                  fontSize: 15, color: palette.inkSecondary)),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: c.t('lesson.listen'),
                    onPressed: () => c.playSentenceAudio(e.audio),
                    icon: Icon(Icons.volume_up_rounded,
                        color: palette.inkSecondary),
                  ),
                ],
              ),
            ),
          TextButton(
            onPressed: () => setState(() => _translated = !_translated),
            child: Text(c.t(_translated
                ? 'lesson.hide_translation'
                : 'lesson.show_translation')),
          ),
        ],
      );

  Widget _exercise(
      ShirubePalette palette, LessonExercise exercise, bool retry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (retry)
          Text(c.t('lesson.retry'),
              style: TextStyle(fontSize: 13, color: palette.inkSecondary)),
        const SizedBox(height: 12),
        ExerciseView(
          key: ValueKey<int>(_session.position),
          controller: c,
          exercise: exercise,
          answered: _session.answered,
          onAnswer: _answer,
          seed: _session.position,
        ),
      ],
    );
  }

  Widget _footer(ShirubePalette palette) {
    final screen = _session.current;
    final answered = _session.answered;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
      decoration: BoxDecoration(
        color: answered == null ? null : palette.sheetSurface,
        border: Border(top: BorderSide(color: palette.hairline)),
      ),
      child: switch ((screen, answered)) {
        (ExerciseScreen(:final exercise), final bool right) => ExerciseFeedback(
            controller: c,
            exercise: exercise,
            answered: right,
            onNext: _next,
          ),
        (ExerciseScreen(), null) => const SizedBox.shrink(),
        (ReadingScreen(), _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _tokenLine(palette),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                onPressed: _next,
                child: Text(c.t('lesson.next')),
              ),
            ],
          ),
        _ => FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _next,
            child: Text(c.t('lesson.next')),
          ),
      },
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
