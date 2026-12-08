import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';

/// Closing 60-90s shuffled lock-in round at the end of a Kana Studio batch:
/// 1. Shuffled sound <-> kana recognition,
/// 2. Up to 4 real mini-words using characters from this batch,
/// 3. Shuffled freehand write from memory.
/// Every mistake is requeued inside the same phase until answered right.
class BatchFixationScreen extends StatefulWidget {
  const BatchFixationScreen({
    super.key,
    required this.controller,
    required this.batch,
  });

  final AppController controller;
  final StudyBatch batch;

  @override
  State<BatchFixationScreen> createState() => _BatchFixationScreenState();
}

class _BatchFixationScreenState extends State<BatchFixationScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late BatchFixationSession _session;
  KanjiVgGlyph? _glyph;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _ghostHintVisible = false;
  FreehandComparison? _comparison;
  bool _isDrawing = false;

  String? _selectedAnswer;
  bool? _wasRight;
  String? _requeueNote;

  @override
  void initState() {
    super.initState();
    _session = widget.controller.createBatchFixationSession(widget.batch);
    _prepareCurrentStep();
  }

  Future<void> _prepareCurrentStep() async {
    setState(() {
      _glyph = null;
      _strokes = <List<StrokePoint>>[];
      _ghostHintVisible = false;
      _comparison = null;
      _selectedAnswer = null;
      _wasRight = null;
    });
    final step = _session.currentStep;
    switch (step) {
      case RecognitionFixationStep(:final item, :final audioPrompt):
        if (audioPrompt) {
          await widget.controller.playItemAudio(item);
        }
      case MiniWordFixationStep(:final word):
        await widget.controller.playWordAudio(word.id);
      case WriteFixationStep(:final item):
        final loaded = await widget.controller.loadGlyphForItem(item);
        if (!mounted) return;
        setState(() => _glyph = loaded);
        await widget.controller.playItemAudio(item);
      case null:
        break;
    }
  }

  Future<void> _pickChoice({
    required String pickedKey,
    required bool isCorrect,
  }) async {
    if (_selectedAnswer != null) return;
    unawaited(
      isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
    );
    setState(() {
      _selectedAnswer = pickedKey;
      _wasRight = isCorrect;
      _requeueNote =
          isCorrect ? null : widget.controller.t('fixation.requeued');
    });
    await Future<void>.delayed(Duration(milliseconds: isCorrect ? 420 : 850));
    if (!mounted) return;
    setState(() {
      _session.recordOutcome(correct: isCorrect);
    });
    await _prepareCurrentStep();
  }

  void _compareWrite() {
    unawaited(HapticFeedback.lightImpact());
    final ref = _glyph?.strokes ?? const <StrokePolyline>[];
    final cmp = _validator.compareFreehand(
      drawnStrokes: _strokes,
      referenceStrokes: ref,
      canvasSize: KanjiVgGlyph.coordinateSize,
    );
    setState(() => _comparison = cmp);
  }

  Future<void> _rateWrite(FsrsRating rating) async {
    final step = _session.currentStep;
    if (step is! WriteFixationStep) return;
    unawaited(HapticFeedback.selectionClick());
    final missed = rating == FsrsRating.again;
    await widget.controller.recordReview(
      itemId: step.item.id,
      rating: rating,
    );
    if (!mounted) return;
    setState(() {
      _requeueNote = missed ? widget.controller.t('fixation.requeued') : null;
      _session.recordOutcome(correct: !missed);
    });
    await _prepareCurrentStep();
  }

  void _restart() {
    setState(() {
      _session = widget.controller.createBatchFixationSession(widget.batch);
      _requeueNote = null;
    });
    unawaited(_prepareCurrentStep());
  }

  String _phaseLabel(AppController c, FixationPhase phase) => switch (phase) {
        FixationPhase.recognition => c.t('fixation.phase_recognition'),
        FixationPhase.miniWords => c.t('fixation.phase_words'),
        FixationPhase.shuffledWrite => c.t('fixation.phase_write'),
      };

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

    if (_session.isComplete) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
          title: Text(c.t('fixation.title')),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(
                      Icons.verified_rounded,
                      size: 54,
                      color: palette.strokeOverlayMatch,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      c.t('fixation.done_title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      c.t('fixation.done_body'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(c.t('fixation.finish')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _restart,
                      child: Text(c.t('fixation.repeat')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final step = _session.currentStep!;
    final progress = _session.totalSteps == 0
        ? 1.0
        : _session.completedCount / _session.totalSteps;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
        title: Text('${c.t('fixation.title')} · ${_phaseLabel(c, step.phase)}'),
        actions: <Widget>[
          TextButton(
            onPressed: () => c.setAudioSlow(!c.audioSlow),
            child: Text(c.audioSlow ? '0.75x' : '1.0x'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: progress.clamp(0.05, 1.0),
            minHeight: 3,
            color: palette.accentIndigo,
            backgroundColor: palette.hairline,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: step is WriteFixationStep
            ? _buildWriteBody(c, palette, step)
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (_requeueNote != null) _requeuePill(palette),
                        switch (step) {
                          RecognitionFixationStep() =>
                            _buildRecognition(c, palette, step),
                          MiniWordFixationStep() =>
                            _buildMiniWord(c, palette, step),
                          WriteFixationStep() => const SizedBox.shrink(),
                        },
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _requeuePill(ShirubePalette palette) => Container(
        margin: const EdgeInsets.only(bottom: 10),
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

  Widget _buildRecognition(
    AppController c,
    ShirubePalette palette,
    RecognitionFixationStep step,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            children: <Widget>[
              Text(
                step.audioPrompt
                    ? c.t('fixation.listen_pick')
                    : c.t('fixation.read_pick'),
                style: TextStyle(fontSize: 14, color: palette.inkSecondary),
              ),
              const SizedBox(height: 16),
              if (step.audioPrompt)
                FilledButton.tonalIcon(
                  onPressed: () => c.playItemAudio(step.item),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(c.t('study.replay_audio')),
                )
              else
                Text(
                  step.item.symbol,
                  style: TextStyle(
                    fontFamily: 'NotoSerifJP',
                    fontSize: 68,
                    color: palette.inkPrimary,
                  ),
                ),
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
          children: step.choices.map((choice) {
            final selected = _selectedAnswer == choice.id;
            final isTarget = choice.id == step.item.id;
            Color? bg;
            Color border = palette.hairline;
            if (_selectedAnswer != null) {
              if (isTarget) {
                bg = palette.strokeOverlayMatch.withValues(alpha: 0.2);
                border = palette.strokeOverlayMatch;
              } else if (selected) {
                bg = palette.hankoSeal.withValues(alpha: 0.2);
                border = palette.hankoSeal;
              }
            }
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _selectedAnswer == null
                  ? () => _pickChoice(
                        pickedKey: choice.id,
                        isCorrect: isTarget,
                      )
                  : null,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg ?? palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 1.5),
                ),
                child: Text(
                  step.audioPrompt ? choice.symbol : choice.reading,
                  style: TextStyle(
                    fontFamily: step.audioPrompt ? 'NotoSerifJP' : null,
                    fontSize: step.audioPrompt ? 30 : 20,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMiniWord(
    AppController c,
    ShirubePalette palette,
    MiniWordFixationStep step,
  ) {
    final correct = step.correctMeaningFor(c.uiLocale);
    final options = step.optionsFor(c.uiLocale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            children: <Widget>[
              Text(
                c.t('fixation.word_prompt'),
                style: TextStyle(fontSize: 14, color: palette.inkSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                step.word.text,
                style: TextStyle(
                  fontFamily: 'NotoSerifJP',
                  fontSize: 44,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => c.playWordAudio(step.word.id),
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: Text(c.t('study.replay_audio')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final opt in options) ...<Widget>[
          Builder(builder: (context) {
            final selected = _selectedAnswer == opt;
            final isTarget = opt == correct;
            Color? bg;
            Color border = palette.hairline;
            if (_selectedAnswer != null) {
              if (isTarget) {
                bg = palette.strokeOverlayMatch.withValues(alpha: 0.2);
                border = palette.strokeOverlayMatch;
              } else if (selected && _wasRight == false) {
                bg = palette.hankoSeal.withValues(alpha: 0.2);
                border = palette.hankoSeal;
              }
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _selectedAnswer == null
                    ? () => _pickChoice(
                          pickedKey: opt,
                          isCorrect: isTarget,
                        )
                    : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: bg ?? palette.sheetSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border, width: 1.5),
                  ),
                  child: Text(
                    opt,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildWriteBody(
    AppController c,
    ShirubePalette palette,
    WriteFixationStep step,
  ) {
    final item = step.item;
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
      const SizedBox(width: 8),
      IconButton.outlined(
        tooltip: c.t('study.undo_stroke'),
        onPressed: _strokes.isEmpty
            ? null
            : () => setState(
                () => _strokes = _strokes.sublist(0, _strokes.length - 1)),
        icon: const Icon(Icons.undo_rounded, size: 18),
      ),
      const SizedBox(width: 8),
      OutlinedButton(
        onPressed: () => setState(() => _strokes = <List<StrokePoint>>[]),
        child: Text(c.t('study.clear_canvas')),
      ),
    ];

    final promptRow = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                c.t('fixation.write_prompt'),
                style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                c.t('review.prompt_draw',
                    <String, Object>{'reading': item.reading}),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
            ],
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
        setState(() => _strokes = <List<StrokePoint>>[..._strokes, stroke]);
      },
      stylusOnly: c.stylusOnly,
      onStylusDetected: () => c.setStylusOnly(true),
      referenceStrokes: refStrokes,
      showGhostHint: _ghostHintVisible,
      showOverlayComparison: _comparison != null,
      onDrawingChanged: (drawing) => setState(() => _isDrawing = drawing),
    );

    final comparisonRow = _comparison == null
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
              const SizedBox(width: 12),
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

    final actionFooter = _comparison != null
        ? Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _rateWrite(FsrsRating.again),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.again')),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _rateWrite(FsrsRating.hard),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.hard')),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () => _rateWrite(FsrsRating.good),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.good')),
                  ),
                ),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: c.leftHanded ? controls.reversed.toList() : controls,
              ),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44)),
                onPressed: _strokes.isEmpty ? null : _compareWrite,
                child: Text(c.t('study.check_drawing')),
              ),
            ],
          );

    return LayoutBuilder(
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
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    child: comparisonRow ?? const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 8),
                actionFooter,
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
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    physics: _isDrawing
                        ? const NeverScrollableScrollPhysics()
                        : const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (_requeueNote != null) _requeuePill(palette),
                        promptRow,
                        const SizedBox(height: 12),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                maxWidth: 340, maxHeight: 340),
                            child: canvas,
                          ),
                        ),
                        if (comparisonRow != null) ...<Widget>[
                          const SizedBox(height: 12),
                          comparisonRow,
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: actionFooter,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
