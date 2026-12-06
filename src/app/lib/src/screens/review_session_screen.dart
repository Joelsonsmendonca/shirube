import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/exercise_view.dart';
import '../widgets/word_drill_view.dart';
import 'confusable_pairs_screen.dart';

/// The day's FSRS-5 review: kana and kanji drawn from memory and self-rated,
/// mixed with due words and lesson answers. Every answer is saved at once,
/// so leaving mid-session loses nothing.
class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late final List<ReviewTask> _queue =
      List<ReviewTask>.of(widget.controller.reviewTasks);
  int _index = 0;
  KanjiVgGlyph? _glyph;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _ghostHintVisible = false;
  FreehandComparison? _comparison;
  bool _isDrawing = false;
  bool _sessionComplete = false;
  WordDrill? _drill;
  bool? _answered;

  ReviewTask? get _current =>
      (_index >= 0 && _index < _queue.length) ? _queue[_index] : null;

  @override
  void initState() {
    super.initState();
    if (_queue.isNotEmpty) {
      _loadCurrent();
    }
  }

  Future<void> _loadCurrent() async {
    final c = widget.controller;
    setState(() {
      _glyph = null;
      _strokes = <List<StrokePoint>>[];
      _ghostHintVisible = false;
      _comparison = null;
      _answered = null;
      _drill = null;
    });
    switch (_current) {
      case WritingTask(:final item):
        final loaded = await c.loadGlyphForItem(item);
        if (!mounted) return;
        setState(() => _glyph = loaded);
        await c.playItemAudio(item);
      case WordTask(:final word):
        final drill = c.wordDrill(word);
        setState(() => _drill = drill);
        if (drill.kind == WordDrillKind.listen) await c.playWordAudio(word.id);
      case ExerciseTask() || null:
        break;
    }
  }

  void _undoStroke() {
    if (_comparison != null || _strokes.isEmpty) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _strokes = _strokes.sublist(0, _strokes.length - 1);
    });
  }

  void _compare() {
    unawaited(HapticFeedback.lightImpact());
    final ref = _glyph?.strokes ?? const <StrokePolyline>[];
    final cmp = _validator.compareFreehand(
      drawnStrokes: _strokes,
      referenceStrokes: ref,
      canvasSize: KanjiVgGlyph.coordinateSize,
    );
    setState(() => _comparison = cmp);
  }

  Future<void> _advance() async {
    if (_index + 1 < _queue.length) {
      setState(() => _index += 1);
      await _loadCurrent();
      return;
    }
    setState(() => _sessionComplete = true);
  }

  Future<void> _rate(FsrsRating rating) async {
    final task = _current;
    if (task is! WritingTask) return;
    unawaited(HapticFeedback.selectionClick());
    await widget.controller.recordReview(itemId: task.item.id, rating: rating);
    if (!mounted) return;
    await _advance();
  }

  Future<void> _answer(bool correct) async {
    final c = widget.controller;
    if (correct) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
    setState(() => _answered = correct);
    switch (_current) {
      case WordTask(:final word):
        await c.recordWordAnswer(word, correct: correct);
      case ExerciseTask(:final exercise):
        await c.recordLessonAnswer(exercise, correct: correct);
      case WritingTask() || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;

    if (_queue.isEmpty || _sessionComplete) {
      return Scaffold(
        appBar: AppBar(title: Text(c.t('review.title'))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 56,
                    color: palette.strokeOverlayMatch,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _sessionComplete
                        ? c.t('review.completed')
                        : c.t('review.all_caught_up'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.t('review.all_caught_up_hint'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => ConfusablePairsScreen(controller: c),
                        ),
                      );
                    },
                    icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                    label: Text(c.t('confusable.title')),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(c.t('nav.home')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final task = _current!;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (task is WritingTask &&
              _comparison == null &&
              _strokes.isNotEmpty) {
            _compare();
          } else if (_answered != null) {
            unawaited(_advance());
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoStroke,
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _undoStroke,
        const SingleActivator(LogicalKeyboardKey.keyR): () {
          switch (task) {
            case WritingTask(:final item):
              unawaited(c.playItemAudio(item));
            case WordTask(:final word):
              unawaited(c.playWordAudio(word.id));
            case ExerciseTask():
              break;
          }
        },
        const SingleActivator(LogicalKeyboardKey.digit1): () {
          if (task is WritingTask && _comparison != null) {
            unawaited(_rate(FsrsRating.again));
          }
        },
        const SingleActivator(LogicalKeyboardKey.digit2): () {
          if (task is WritingTask && _comparison != null) {
            unawaited(_rate(FsrsRating.hard));
          }
        },
        const SingleActivator(LogicalKeyboardKey.digit3): () {
          if (task is WritingTask && _comparison != null) {
            unawaited(_rate(FsrsRating.good));
          }
        },
        const SingleActivator(LogicalKeyboardKey.digit4): () {
          if (task is WritingTask && _comparison != null) {
            unawaited(_rate(FsrsRating.easy));
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              c.t('review.progress', <String, Object>{
                'done': _index + 1,
                'total': _queue.length,
              }),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(3),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(end: (_index + 1) / _queue.length),
                builder: (_, value, __) => LinearProgressIndicator(
                  value: value,
                  minHeight: 3,
                  color: palette.inkPrimary,
                  backgroundColor: palette.hairline,
                ),
              ),
            ),
            actions: <Widget>[
              if (task is WritingTask)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: OutlinedButton.icon(
                    onPressed: () => c.setStylusOnly(!c.stylusOnly),
                    icon: Icon(
                      c.stylusOnly
                          ? Icons.edit_rounded
                          : Icons.touch_app_rounded,
                      size: 16,
                    ),
                    label: Text(
                      c.stylusOnly
                          ? c.t('study.stylus_only')
                          : c.t('study.finger_mode'),
                    ),
                  ),
                ),
            ],
          ),
          body: switch (task) {
            WritingTask(:final item) => _writing(c, palette, item),
            WordTask(:final word) => _exercise(
                palette,
                _drill == null
                    ? const SizedBox.shrink()
                    : WordDrillView(
                        key: ValueKey<int>(_index),
                        controller: c,
                        word: word,
                        drill: _drill!,
                        answered: _answered,
                        onAnswer: _answer,
                      ),
                _drill == null || _answered == null
                    ? null
                    : WordDrillFeedback(
                        controller: c,
                        word: word,
                        drill: _drill!,
                        answered: _answered!,
                        onNext: _advance,
                      ),
              ),
            ExerciseTask(:final lesson, :final exercise) => _exercise(
                palette,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(lesson.titleFor(c.uiLocale),
                        style: TextStyle(
                            fontSize: 13, color: palette.inkSecondary)),
                    const SizedBox(height: 8),
                    ExerciseView(
                      key: ValueKey<int>(_index),
                      controller: c,
                      exercise: exercise,
                      answered: _answered,
                      onAnswer: _answer,
                      seed: _index,
                    ),
                  ],
                ),
                _answered == null
                    ? null
                    : ExerciseFeedback(
                        controller: c,
                        exercise: exercise,
                        answered: _answered!,
                        onNext: _advance,
                      ),
              ),
          },
        ),
      ),
    );
  }

  Widget _exercise(ShirubePalette palette, Widget body, Widget? footer) =>
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: body,
                ),
              ),
              if (footer != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
                  decoration: BoxDecoration(
                    color: palette.sheetSurface,
                    border: Border(top: BorderSide(color: palette.hairline)),
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      );

  Widget _writing(AppController c, ShirubePalette palette, StudyItem item) {
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          physics: _isDrawing
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      switch (item.meaningFor(c.uiLocale)) {
                        final meaning? =>
                          c.t('review.prompt_draw_kanji', <String, Object>{
                            'meaning': meaning,
                            'reading': item.reading,
                          }),
                        null => c.t('review.prompt_draw',
                            <String, Object>{'reading': item.reading}),
                      },
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => c.playItemAudio(item),
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    label: Text(item.reading),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: 340, maxHeight: 340),
                  child: CalligraphyCanvas(
                    strokesNormalized: _strokes,
                    onStrokeCompleted: (stroke) {
                      setState(() {
                        _strokes = <List<StrokePoint>>[..._strokes, stroke];
                      });
                    },
                    stylusOnly: c.stylusOnly,
                    onStylusDetected: () => c.setStylusOnly(true),
                    referenceStrokes: refStrokes,
                    showGhostHint: _ghostHintVisible,
                    showOverlayComparison: _comparison != null,
                    onDrawingChanged: (drawing) =>
                        setState(() => _isDrawing = drawing),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_comparison != null) ...<Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      item.symbol,
                      style: TextStyle(
                        fontFamily: 'NotoSerifJP',
                        fontSize: 32,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      c.t('stroke.similarity', <String, Object>{
                        'percent':
                            (_comparison!.overallSimilarity * 100).round(),
                      }),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.strokeOverlayMatch,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  c.mnemonicForItem(item),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: palette.inkSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _rate(FsrsRating.again),
                        child: Text(c.t('rating.again')),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _rate(FsrsRating.hard),
                        child: Text(c.t('rating.hard')),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _rate(FsrsRating.good),
                        child: Text(c.t('rating.good')),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _rate(FsrsRating.easy),
                        child: Text(c.t('rating.easy')),
                      ),
                    ),
                  ],
                ),
              ] else ...<Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(
                            () => _ghostHintVisible = !_ghostHintVisible),
                        child: Text(c.t('study.ghost_hint')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: c.t('study.undo_stroke'),
                      onPressed: _strokes.isEmpty ? null : _undoStroke,
                      icon: const Icon(Icons.undo_rounded, size: 18),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () =>
                          setState(() => _strokes = <List<StrokePoint>>[]),
                      child: Text(c.t('study.clear_canvas')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _strokes.isEmpty ? null : _compare,
                  child: Text(c.t('study.check_drawing')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
