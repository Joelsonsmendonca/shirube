import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/exercise_feedback.dart';
import '../widgets/exercise_view.dart';
import '../widgets/story_reader.dart';
import '../widgets/word_detail_sheet.dart';
import 'ai_tutor_dialog.dart';

const String _jp = 'NotoSerifJP';

class LessonPlayerScreen extends StatefulWidget {
  const LessonPlayerScreen({
    super.key,
    required this.controller,
    required this.lesson,
    this.withoutHints = false,
  });

  final AppController controller;
  final GrammarLesson lesson;
  final bool withoutHints;

  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  late final LessonSession _session = LessonSession(widget.lesson);
  GrammarToken? _token;
  final _reader = GlobalKey<StoryReaderState>();
  int _direction = 1;
  String? _playingAudioId;
  int _audioToken = 0;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeAutoPlayCurrent();
    });
  }

  void _maybeAutoPlayCurrent() {
    if (_session.finished) return;
    final screen = _session.current;
    if (screen is ExampleScreen) {
      unawaited(_playSentence(screen.example.audio));
    }
  }

  Future<void> _playSentence(String audioId) async {
    final token = ++_audioToken;
    if (mounted) setState(() => _playingAudioId = audioId);
    await c.playSentenceAudio(audioId);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted && _audioToken == token) {
      setState(() => _playingAudioId = null);
    }
  }

  Future<void> _answer(bool correct) async {
    final screen = _session.current as ExerciseScreen;
    if (correct) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
    setState(() => _session.answer(correct: correct));
    await c.recordLessonAnswer(screen.exercise, correct: correct);
  }

  void _next() {
    if (_session.finished) return;
    if (_session.current is ExerciseScreen && _session.answered == null) return;
    unawaited(HapticFeedback.selectionClick());
    _reader.currentState?.stop();
    setState(() {
      _direction = 1;
      _session.next();
      _token = null;
    });
    if (_session.finished && widget.lesson.kind == LessonKind.reading) {
      unawaited(_clearScene());
    }
    _maybeAutoPlayCurrent();
  }

  Future<void> _clearScene() async {
    try {
      await c.rememberScene(widget.lesson, 0);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.t('reader.error'))));
      }
    }
  }

  void _previous() {
    if (!_session.canGoBack) return;
    unawaited(HapticFeedback.selectionClick());
    _reader.currentState?.stop();
    setState(() {
      _direction = -1;
      _session.previous();
      _token = null;
    });
    _maybeAutoPlayCurrent();
  }

  bool get _shouldConfirmExit => _session.position > 0 && !_session.finished;

  Future<void> _requestExit() async {
    if (!_shouldConfirmExit) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.t('lesson.leave_title')),
        content: Text(c.t('lesson.leave_body')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(c.t('lesson.stay')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(c.t('lesson.exit')),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openExplanationSheet() async {
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.sheetSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.35,
          maxChildSize: 0.88,
          builder: (_, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.lesson.titleFor(c.uiLocale),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: c.t('common.cancel'),
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon:
                        Icon(Icons.close_rounded, color: palette.inkSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final step in widget.lesson.steps) ...<Widget>[
                if (step.pattern case final pattern?) ...<Widget>[
                  Text(
                    pattern,
                    style: TextStyle(
                      fontFamily: _jp,
                      fontSize: 26,
                      height: 1.3,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  step.bodyFor(c.uiLocale),
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.55,
                    color: palette.inkPrimary,
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _replayActiveAudio() {
    if (_session.finished) return;
    switch (_session.current) {
      case ExampleScreen(:final example):
        unawaited(_playSentence(example.audio));
      case ExerciseScreen(:final exercise):
        final audio = switch (exercise) {
          ChooseExercise(:final audio) => audio,
          MeaningExercise(:final audio) => audio,
          BuildExercise() => null,
        };
        if (audio != null) unawaited(_playSentence(audio));
      case StepScreen() || ReadingScreen():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: !_shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _previous,
          const SingleActivator(LogicalKeyboardKey.arrowRight): _next,
          const SingleActivator(LogicalKeyboardKey.enter): _next,
          const SingleActivator(LogicalKeyboardKey.space): _next,
          const SingleActivator(LogicalKeyboardKey.keyR): _replayActiveAudio,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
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
                              child: NotificationListener<
                                      ScrollEndNotification>(
                                  onNotification: (event) {
                                    if (event.depth == 0 &&
                                        !_session.finished &&
                                        _session.current is ReadingScreen) {
                                      _reader.currentState
                                          ?.rememberVisibleScene(event.metrics);
                                    }
                                    return false;
                                  },
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 16, 24, 24),
                                    child: AnimatedSwitcher(
                                      duration: disableAnim
                                          ? Duration.zero
                                          : const Duration(milliseconds: 180),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      transitionBuilder: (child, anim) {
                                        final slide = Tween<Offset>(
                                          begin: Offset(0.03 * _direction, 0),
                                          end: Offset.zero,
                                        ).animate(anim);
                                        return FadeTransition(
                                          opacity: anim,
                                          child: SlideTransition(
                                            position: slide,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: KeyedSubtree(
                                        key: ValueKey<int>(_session.position),
                                        child: switch (_session.current) {
                                          StepScreen(:final step) =>
                                            _step(palette, step),
                                          ExampleScreen(:final example) =>
                                            _example(palette, example),
                                          ReadingScreen(:final examples) =>
                                            _reading(palette, examples),
                                          ExerciseScreen(
                                            :final exercise,
                                            :final retry,
                                          ) =>
                                            _exercise(palette, exercise, retry),
                                        },
                                      ),
                                    ),
                                  )),
                            ),
                            _footer(palette),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ShirubePalette palette) {
    final done = _session.position;
    final total = _session.total;
    final targetProgress = (done + 1) / total;
    final showReviewNotes =
        _session.current is ExerciseScreen && widget.lesson.steps.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: c.t('lesson.exit'),
            icon: Icon(Icons.close_rounded, color: palette.inkSecondary),
            onPressed: _requestExit,
          ),
          Expanded(
            child: Semantics(
              label: c.t('lesson.progress', <String, Object>{
                'n': done + 1,
                'total': total,
              }),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(end: targetProgress),
                  builder: (_, value, __) => LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    color: palette.inkPrimary,
                    backgroundColor: palette.hairline,
                  ),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              unawaited(c.setAudioSlow(!c.audioSlow));
            }),
            child: Text(c.audioSlow ? '0.75x' : '1.0x'),
          ),
          if (showReviewNotes)
            IconButton(
              tooltip: c.t('lesson.review_notes'),
              icon: Icon(Icons.menu_book_outlined,
                  size: 20, color: palette.inkSecondary),
              onPressed: _openExplanationSheet,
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

  Widget _listen(ShirubePalette palette, String audio) {
    final active = _playingAudioId == audio;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => _playSentence(audio),
        icon: Icon(
          active ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
          color: active ? palette.accentIndigo : null,
        ),
        label: Text(
          c.t('lesson.listen'),
          style: active ? TextStyle(color: palette.accentIndigo) : null,
        ),
      ),
    );
  }

  Widget _tokens(ShirubePalette palette, List<GrammarToken> tokens,
          {required double size}) =>
      Wrap(
        spacing: 4,
        runSpacing: 8,
        children: <Widget>[
          for (final t in tokens)
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                unawaited(HapticFeedback.selectionClick());
                setState(() => _token = t);
              },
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

  Widget _tokenLine(ShirubePalette palette) {
    final token = _token;
    final kana = token?.kana;
    final reading = widget.lesson.kind != LessonKind.reading
        ? token?.reading
        : kana != null && c.readerRomaji && token?.reading != null
            ? kana == token!.surface
                ? token.reading
                : c.t('reader.both', {'kana': kana, 'romaji': token.reading!})
            : kana;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Text(
        token == null
            ? c.t('lesson.tap_word')
            : reading == null || reading == token.surface
                ? c.t('lesson.word_meaning', <String, Object>{
                    'surface': token.surface,
                    'meaning': token.glossFor(c.uiLocale),
                  })
                : c.t('lesson.word_reading', <String, Object>{
                    'surface': token.surface,
                    'reading': reading,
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

  Widget _reading(ShirubePalette palette, List<GrammarExample> examples) =>
      StoryReader(
          key: _reader,
          lesson: widget.lesson,
          controller: c,
          lines: examples,
          selected: _token,
          onNextStory: (lesson) => Navigator.of(context)
              .pushReplacement<void, void>(MaterialPageRoute<void>(
                  builder: (_) =>
                      LessonPlayerScreen(controller: c, lesson: lesson))),
          onSelect: (t, {line, attachParticle = true}) {
            setState(() => _token = t);
            unawaited(
              _showWordDetails(t, line: line, attachParticle: attachParticle),
            );
          },
          withoutHints: widget.withoutHints);

  Future<void> _showWordDetails(
    GrammarToken token, {
    GrammarExample? line,
    bool attachParticle = true,
  }) async {
    final id = token.wordId;
    final vocab = id == null ? null : c.content.readingVocab[id];
    final word =
        vocab?.toWordEntry() ?? (id == null ? null : c.content.wordById(id));
    final contextLine = line ??
        widget.lesson.examples
            .where((e) => e.tokens.contains(token))
            .firstOrNull;
    final detail = WordDetailResolver.resolve(
      content: c.content,
      token: token,
      locale: c.uiLocale,
      contextLine: contextLine,
      attachFollowingParticle: attachParticle,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.sheetSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => WordDetailSheet(
        controller: c,
        token: token,
        detail: detail,
        word: word,
        readingId: widget.lesson.id,
      ),
    );
  }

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

  Widget _navButtons(ShirubePalette palette) {
    final nextBtn = FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: _next,
      child: Text(c.t('lesson.next')),
    );
    if (!_session.canGoBack) return nextBtn;
    return Row(
      children: <Widget>[
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: _previous,
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: Text(c.t('lesson.back')),
        ),
        const SizedBox(width: 12),
        Expanded(child: nextBtn),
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
        (ExerciseScreen(), null) => _session.canGoBack
            ? Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _previous,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(c.t('lesson.back')),
                ),
              )
            : const SizedBox.shrink(),
        (ReadingScreen(), _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[_navButtons(palette)],
          ),
        _ => _navButtons(palette),
      },
    );
  }

  Widget _finished(ShirubePalette palette) {
    final total = widget.lesson.exercises.length;
    final stories = c.content.readings;
    final index = stories.indexWhere((story) => story.id == widget.lesson.id);
    final next =
        index >= 0 && index + 1 < stories.length ? stories[index + 1] : null;
    return SingleChildScrollView(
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
          if (next != null)
            TextButton(
                onPressed: () => Navigator.of(context)
                    .pushReplacement<void, void>(MaterialPageRoute<void>(
                        builder: (_) =>
                            LessonPlayerScreen(controller: c, lesson: next))),
                child: Text(
                    c.t('library.next', {'title': next.titleFor(c.uiLocale)}))),
          if (widget.lesson.kind == LessonKind.reading)
            TextButton(
                onPressed: () => Navigator.of(context)
                    .pushReplacement<void, void>(MaterialPageRoute<void>(
                        builder: (_) => LessonPlayerScreen(
                            controller: c,
                            lesson: widget.lesson,
                            withoutHints: true))),
                child: Text(c.t('reader.reread'))),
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
