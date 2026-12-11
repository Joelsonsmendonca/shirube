import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/exercise_view.dart';
import '../widgets/kanjivg_glyph_view.dart';
import '../widgets/mnemonic_visual_overlay.dart';
import '../widgets/word_drill_view.dart';
import 'confusable_pairs_screen.dart';

/// The day's FSRS-5 review: kana and kanji drawn from memory and self-rated,
/// mixed with quick recognition checks, due words, and lesson answers.
/// Mistakes are requeued within the session until answered right, and the most
/// recent rating can be undone with one tap.
class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({
    super.key,
    required this.controller,
    this.filter = ReviewCategoryFilter.all,
    this.includeRecognition = false,
    this.customTasks,
    this.isWeakPoints = false,
  });

  final AppController controller;
  final ReviewCategoryFilter filter;
  final bool includeRecognition;
  final List<ReviewTask>? customTasks;
  final bool isWeakPoints;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late ReviewSessionQueue _queue;
  late bool _hadInitialTasks;
  KanjiVgGlyph? _glyph;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _ghostHintVisible = false;
  bool _visualHintVisible = false;
  bool _usedVisualHint = false;
  FreehandComparison? _comparison;
  bool _isDrawing = false;
  WordDrill? _drill;
  bool? _answered;
  String? _lastAnswerReviewId;
  StudyItem? _selectedRecognition;
  bool _recognitionConfirmed = false;
  String? _requeueNote;
  int _taskGeneration = 0;

  ReviewTask? get _current => _queue.current;

  @override
  void initState() {
    super.initState();
    final tasks = widget.customTasks ??
        (widget.filter == ReviewCategoryFilter.all && !widget.includeRecognition
            ? widget.controller.reviewTasks
            : widget.controller.reviewTasksFor(
                filter: widget.filter,
                includeRecognition: widget.includeRecognition,
              ));
    _queue = ReviewSessionQueue(tasks);
    _hadInitialTasks = tasks.isNotEmpty;
    if (!_queue.isComplete) {
      _loadCurrent();
    }
  }

  Future<void> _loadCurrent() async {
    final c = widget.controller;
    setState(() {
      _taskGeneration += 1;
      _glyph = null;
      _strokes = <List<StrokePoint>>[];
      _ghostHintVisible = false;
      _visualHintVisible = false;
      _usedVisualHint = false;
      _comparison = null;
      _answered = null;
      _lastAnswerReviewId = null;
      _selectedRecognition = null;
      _recognitionConfirmed = false;
      _drill = null;
    });
    switch (_current) {
      case WritingTask(:final item):
        final loaded = await c.loadGlyphForItem(item);
        if (!mounted) return;
        setState(() => _glyph = loaded);
        await c.playItemAudio(item);
      case RecognitionTask(:final item, :final audioPrompt):
        final loaded = await c.loadGlyphForItem(item);
        if (!mounted) return;
        setState(() => _glyph = loaded);
        if (audioPrompt) {
          await c.playItemAudio(item);
        }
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

  Future<void> _advance({
    required bool requeue,
    String? reviewId,
  }) async {
    setState(() {
      _requeueNote = requeue ? widget.controller.t('review.requeued') : null;
      _queue.completeCurrent(requeue: requeue, reviewId: reviewId);
    });
    if (!_queue.isComplete) {
      await _loadCurrent();
    }
  }

  Future<void> _undoLastRating() async {
    if (!_queue.canUndo) return;
    unawaited(HapticFeedback.selectionClick());
    final undoneId = _queue.undo();
    if (undoneId != null) {
      await widget.controller.undoReview(undoneId);
    }
    if (!mounted) return;
    setState(() => _requeueNote = widget.controller.t('review.undone'));
    await _loadCurrent();
  }

  Future<void> _rate(FsrsRating rating) async {
    final task = _current;
    if (task is! WritingTask) return;
    unawaited(HapticFeedback.selectionClick());
    final reviewId = await widget.controller.recordReview(
      itemId: task.item.id,
      rating: rating,
    );
    if (!mounted) return;
    await _advance(
      requeue: rating == FsrsRating.again,
      reviewId: reviewId,
    );
  }

  void _selectRecognition(StudyItem option) {
    if (_recognitionConfirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selectedRecognition = option);
  }

  Future<void> _confirmRecognition() async {
    final task = _current;
    final option = _selectedRecognition;
    if (task is! RecognitionTask || option == null || _recognitionConfirmed) {
      return;
    }
    final correct = option.id == task.item.id;
    unawaited(
      correct ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
    );
    setState(() {
      _recognitionConfirmed = true;
      _answered = correct;
      if (!correct) _visualHintVisible = true;
    });
    unawaited(widget.controller.playItemAudio(task.item));
    if (task.recordToFsrs) {
      final rating = !correct
          ? FsrsRating.again
          : (_usedVisualHint ? FsrsRating.hard : FsrsRating.good);
      final reviewId = await widget.controller.recordReview(
        itemId: task.item.id,
        rating: rating,
      );
      if (mounted) _lastAnswerReviewId = reviewId;
    }
  }

  Future<void> _answer(bool correct) async {
    final c = widget.controller;
    if (correct) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
    setState(() => _answered = correct);
    String? reviewId;
    switch (_current) {
      case WordTask(:final word):
        reviewId = await c.recordReview(
          itemId: word.id,
          rating: correct ? FsrsRating.good : FsrsRating.again,
        );
      case ExerciseTask(:final exercise):
        reviewId = await c.recordReview(
          itemId: exercise.srsItemId,
          rating: correct ? FsrsRating.good : FsrsRating.again,
        );
      case WritingTask() || RecognitionTask() || null:
        break;
    }
    if (!mounted) return;
    _lastAnswerReviewId = reviewId;
  }

  Future<void> _continueAnswered() async {
    final wasWrong = _answered == false;
    await _advance(requeue: wasWrong, reviewId: _lastAnswerReviewId);
  }

  bool get _shouldConfirmExit =>
      !_queue.isComplete &&
      (_queue.completedCount > 0 ||
          _queue.canUndo ||
          _recognitionConfirmed ||
          _answered != null);

  Future<void> _requestExit() async {
    if (!_shouldConfirmExit) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final c = widget.controller;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.t('study.leave_session_title')),
        content: Text(c.t('study.leave_session_body')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(c.t('lesson.stay')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(c.t('study.leave_batch_confirm')),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _openWeakPoints() {
    final c = widget.controller;
    final tasks = c.weakPointReviewTasks();
    if (tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(c.t('review.weak_empty'))),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ReviewSessionScreen(
          controller: c,
          customTasks: tasks,
          isWeakPoints: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final screenSize = MediaQuery.sizeOf(context);
    final compactAppBar =
        screenSize.height < 520 && screenSize.width > screenSize.height;

    if (_queue.isComplete) {
      final sessionComplete = _hadInitialTasks;
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
          title: Text(
            widget.isWeakPoints
                ? c.t('review.weak_title')
                : c.t('review.title'),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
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
                      sessionComplete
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
                            builder: (_) =>
                                ConfusablePairsScreen(controller: c),
                          ),
                        );
                      },
                      icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                      label: Text(c.t('confusable.title')),
                    ),
                    if (!widget.isWeakPoints &&
                        c.learnedStudyItems.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _openWeakPoints,
                        icon: const Icon(Icons.track_changes_rounded, size: 18),
                        label: Text(c.t('review.weak_title')),
                      ),
                    ],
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
        ),
      );
    }

    final task = _current!;
    final total = _queue.totalCount;
    final done = _queue.completedCount;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (task is WritingTask &&
              _comparison == null &&
              _strokes.isNotEmpty) {
            _compare();
          } else if (_answered != null && task is! RecognitionTask) {
            unawaited(_continueAnswered());
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            _undoStroke,
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _undoStroke,
        const SingleActivator(LogicalKeyboardKey.keyR): () {
          switch (task) {
            case WritingTask(:final item):
              unawaited(c.playItemAudio(item));
            case RecognitionTask(:final item):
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
        child: PopScope(
          canPop: !_shouldConfirmExit,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_requestExit());
          },
          child: Scaffold(
            appBar: AppBar(
              toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _requestExit,
              ),
              title: Text(
                c.t('review.progress', <String, Object>{
                  'done': (done + 1).clamp(1, total),
                  'total': total,
                }),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(
                    end: total == 0 ? 1 : ((done + 1) / total).clamp(0.0, 1.0),
                  ),
                  builder: (_, value, __) => LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    color: palette.inkPrimary,
                    backgroundColor: palette.hairline,
                  ),
                ),
              ),
              actions: <Widget>[
                if (_queue.canUndo)
                  IconButton(
                    tooltip: c.t('review.undo'),
                    onPressed: _undoLastRating,
                    icon: const Icon(Icons.history_rounded, size: 20),
                  ),
                TextButton(
                  onPressed: () => c.setAudioSlow(!c.audioSlow),
                  child: Text(c.audioSlow ? '0.75x' : '1.0x'),
                ),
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
              RecognitionTask() => _recognition(c, palette, task),
              WordTask(:final word) => _exercise(
                  palette,
                  _drill == null
                      ? const SizedBox.shrink()
                      : WordDrillView(
                          key: ValueKey<int>(_taskGeneration),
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
                          onNext: _continueAnswered,
                        ),
                ),
              ExerciseTask(:final lesson, :final exercise) => _exercise(
                  palette,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        lesson.titleFor(c.uiLocale),
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ExerciseView(
                        key: ValueKey<int>(_taskGeneration),
                        controller: c,
                        exercise: exercise,
                        answered: _answered,
                        onAnswer: _answer,
                      ),
                    ],
                  ),
                  _answered == null
                      ? null
                      : ExerciseFeedback(
                          controller: c,
                          exercise: exercise,
                          answered: _answered!,
                          onNext: _continueAnswered,
                        ),
                ),
            },
          ),
        ),
      ),
    );
  }

  Widget _recognition(
    AppController c,
    ShirubePalette palette,
    RecognitionTask task,
  ) {
    final hasIllustration =
        MnemonicVisualOverlay.hasCustomIllustration(task.item.symbol);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_requeueNote != null) _requeuePill(palette),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: palette.sheetSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            task.audioPrompt
                                ? c.t('review.recognition_listen')
                                : c.t('review.recognition_read'),
                            style: TextStyle(
                              fontSize: 14,
                              color: palette.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (task.audioPrompt)
                            FilledButton.tonalIcon(
                              onPressed: () => c.playItemAudio(task.item),
                              icon: const Icon(Icons.volume_up_rounded),
                              label: Text(c.t('study.replay_audio')),
                            )
                          else
                            Stack(
                              alignment: Alignment.center,
                              children: <Widget>[
                                if (_visualHintVisible && hasIllustration)
                                  MnemonicVisualOverlay(
                                    symbol: task.item.symbol,
                                    size: 132,
                                  ),
                                if (_visualHintVisible && _glyph != null)
                                  KanjiVgGlyphView(
                                    glyph: _glyph,
                                    fallbackSymbol: task.item.symbol,
                                    size: 132,
                                  )
                                else
                                  Text(
                                    task.item.symbol,
                                    style: TextStyle(
                                      fontFamily: 'NotoSerifJP',
                                      fontSize: 68,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                              ],
                            ),
                          if (_visualHintVisible) ...<Widget>[
                            const SizedBox(height: 12),
                            if (task.audioPrompt && _glyph != null) ...<Widget>[
                              SizedBox(
                                width: 112,
                                height: 112,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: <Widget>[
                                    if (hasIllustration)
                                      MnemonicVisualOverlay(
                                        symbol: task.item.symbol,
                                        size: 108,
                                      ),
                                    KanjiVgGlyphView(
                                      glyph: _glyph,
                                      fallbackSymbol: task.item.symbol,
                                      size: 108,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              c.mnemonicForItem(task.item),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.42,
                                color: palette.inkPrimary,
                              ),
                            ),
                          ],
                          if (!_recognitionConfirmed) ...<Widget>[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () => setState(() {
                                _visualHintVisible = !_visualHintVisible;
                                if (_visualHintVisible) _usedVisualHint = true;
                              }),
                              icon: Icon(
                                _visualHintVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.lightbulb_outline_rounded,
                                size: 17,
                              ),
                              label: Text(
                                _visualHintVisible
                                    ? c.t('sprint.hide_hint')
                                    : c.t('sprint.hint_button'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.2,
                      children: task.choices.map((opt) {
                        final selected = _selectedRecognition?.id == opt.id;
                        final isTarget = opt.id == task.item.id;
                        Color? bg;
                        Color border = palette.hairline;
                        double width = 1.5;
                        if (_recognitionConfirmed) {
                          if (isTarget) {
                            bg = palette.strokeOverlayMatch
                                .withValues(alpha: 0.2);
                            border = palette.strokeOverlayMatch;
                            width = 2;
                          } else if (selected) {
                            bg = palette.hankoSeal.withValues(alpha: 0.2);
                            border = palette.hankoSeal;
                            width = 2;
                          }
                        } else if (selected) {
                          bg = palette.accentIndigo.withValues(alpha: 0.18);
                          border = palette.accentIndigo;
                          width = 2;
                        }
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _recognitionConfirmed
                              ? null
                              : () => _selectRecognition(opt),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: bg ?? palette.sheetSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: border, width: width),
                            ),
                            child: Text(
                              task.audioPrompt ? opt.symbol : opt.reading,
                              style: TextStyle(
                                fontFamily:
                                    task.audioPrompt ? 'NotoSerifJP' : null,
                                fontSize: task.audioPrompt ? 30 : 20,
                                fontWeight: FontWeight.w600,
                                color: palette.inkPrimary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: BoxDecoration(
                color: palette.sheetSurface,
                border: Border(top: BorderSide(color: palette.hairline)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_recognitionConfirmed) ...<Widget>[
                    Text(
                      _answered == true
                          ? '${c.t('review.recognition_right')} ${task.item.symbol} (${task.item.reading})'
                          : c.t('review.recognition_wrong', <String, Object>{
                              'answer':
                                  '${task.item.symbol} (${task.item.reading})',
                            }),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: _answered == true
                            ? palette.strokeOverlayMatch
                            : palette.hankoSeal,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: () => _advance(
                        requeue: _answered == false,
                        reviewId: _lastAnswerReviewId,
                      ),
                      child: Text(c.t('lesson.next')),
                    ),
                  ] else
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: _selectedRecognition == null
                          ? null
                          : _confirmRecognition,
                      child: Text(c.t('lesson.check')),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requeuePill(ShirubePalette palette) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.hankoSeal.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          _requeueNote!,
          style: TextStyle(fontSize: 12.5, color: palette.inkPrimary),
        ),
      );

  Widget _exercise(ShirubePalette palette, Widget body, Widget? feedback) =>
      Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_requeueNote != null) _requeuePill(palette),
                      body,
                    ],
                  ),
                ),
              ),
              if (feedback != null)
                SafeArea(
                  top: false,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                    decoration: BoxDecoration(
                      color: palette.sheetSurface,
                      border: Border(top: BorderSide(color: palette.hairline)),
                    ),
                    child: feedback,
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _writing(AppController c, ShirubePalette palette, StudyItem item) {
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    final controls = <Widget>[
      Expanded(
        child: OutlinedButton(
          onPressed: () =>
              setState(() => _ghostHintVisible = !_ghostHintVisible),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(c.t('study.ghost_hint')),
          ),
        ),
      ),
      const SizedBox(width: 6),
      IconButton.outlined(
        tooltip: c.t('review.visual_hint'),
        onPressed: () => setState(() {
          _visualHintVisible = !_visualHintVisible;
          if (_visualHintVisible) _usedVisualHint = true;
        }),
        icon: Icon(
          _visualHintVisible
              ? Icons.lightbulb_rounded
              : Icons.lightbulb_outline_rounded,
          size: 18,
        ),
      ),
      const SizedBox(width: 6),
      IconButton.outlined(
        tooltip: c.t('study.undo_stroke'),
        onPressed: _strokes.isEmpty ? null : _undoStroke,
        icon: const Icon(Icons.undo_rounded, size: 18),
      ),
      const SizedBox(width: 6),
      OutlinedButton(
        onPressed: () => setState(() => _strokes = <List<StrokePoint>>[]),
        child: Text(c.t('study.clear_canvas')),
      ),
    ];

    final promptRow = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Text(
            switch (item.meaningFor(c.uiLocale)) {
              final meaning? => c.t(
                    'review.prompt_draw_kanji', <String, Object>{
                  'meaning': meaning,
                  'reading': item.reading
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
    );

    final canvas = CalligraphyCanvas(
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
      onDrawingChanged: (drawing) => setState(() => _isDrawing = drawing),
    );

    final ratingButtons = Row(
      children: <Widget>[
        for (final (rating, key, filled) in <(FsrsRating, String, bool)>[
          (FsrsRating.again, 'rating.again', false),
          (FsrsRating.hard, 'rating.hard', false),
          (FsrsRating.good, 'rating.good', true),
          (FsrsRating.easy, 'rating.easy', false),
        ]) ...<Widget>[
          if (rating != FsrsRating.again) const SizedBox(width: 6),
          Expanded(
            child: filled
                ? FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 12),
                    ),
                    onPressed: () => _rate(rating),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(c.t(key), maxLines: 1),
                    ),
                  )
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 12),
                    ),
                    onPressed: () => _rate(rating),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(c.t(key), maxLines: 1),
                    ),
                  ),
          ),
        ],
      ],
    );

    final comparisonHeader = _comparison == null
        ? null
        : Row(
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
              Flexible(
                child: Text(
                  c.t('stroke.similarity', <String, Object>{
                    'percent': (_comparison!.overallSimilarity * 100).round(),
                  }),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.strokeOverlayMatch,
                  ),
                ),
              ),
            ],
          );

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isLandscapeCompact = constraints.maxHeight < 500 &&
              constraints.maxWidth > constraints.maxHeight;
          if (isLandscapeCompact) {
            final canvasSide = math
                .min(constraints.maxHeight - 16, constraints.maxWidth * 0.48)
                .clamp(160.0, 340.0);
            final canvasPane = SizedBox(
              width: canvasSide,
              height: canvasSide,
              child: canvas,
            );
            final controlPane = Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_requeueNote != null) _requeuePill(palette),
                  promptRow,
                  const SizedBox(height: 6),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _comparison != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                comparisonHeader!,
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
                                if (_usedVisualHint) ...<Widget>[
                                  const SizedBox(height: 6),
                                  Text(
                                    c.t('review.hint_used_note'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.streakGold,
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : (_visualHintVisible
                              ? Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: palette.sheetSurface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: palette.hairline),
                                  ),
                                  child: Text(
                                    c.mnemonicForItem(item),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink()),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_comparison != null)
                    ratingButtons
                  else ...<Widget>[
                    Row(
                      children:
                          c.leftHanded ? controls.reversed.toList() : controls,
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: _strokes.isEmpty ? null : _compare,
                      child: Text(c.t('study.check_drawing')),
                    ),
                  ],
                ],
              ),
            );
            final panes = c.leftHanded
                ? <Widget>[canvasPane, const SizedBox(width: 18), controlPane]
                : <Widget>[controlPane, const SizedBox(width: 18), canvasPane];
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: panes,
                  ),
                ),
              ),
            );
          }

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: SingleChildScrollView(
                      physics: _isDrawing
                          ? const NeverScrollableScrollPhysics()
                          : const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (_requeueNote != null) _requeuePill(palette),
                          promptRow,
                          const SizedBox(height: 10),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                  maxWidth: 340, maxHeight: 340),
                              child: canvas,
                            ),
                          ),
                          if (_comparison == null &&
                              _visualHintVisible) ...<Widget>[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: palette.sheetSurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Column(
                                children: <Widget>[
                                  if (MnemonicVisualOverlay
                                      .hasCustomIllustration(
                                          item.symbol)) ...<Widget>[
                                    SizedBox(
                                      width: 96,
                                      height: 96,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: <Widget>[
                                          MnemonicVisualOverlay(
                                            symbol: item.symbol,
                                            size: 92,
                                          ),
                                          KanjiVgGlyphView(
                                            glyph: _glyph,
                                            fallbackSymbol: item.symbol,
                                            size: 92,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  Text(
                                    c.mnemonicForItem(item),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_comparison != null) ...<Widget>[
                            const SizedBox(height: 12),
                            comparisonHeader!,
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
                            if (_usedVisualHint) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                c.t('review.hint_used_note'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.streakGold,
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: _comparison != null
                        ? ratingButtons
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: c.leftHanded
                                    ? controls.reversed.toList()
                                    : controls,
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
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
