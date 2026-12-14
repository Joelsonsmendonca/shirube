import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/kana_mora_bar.dart';
import '../widgets/kanjivg_glyph_view.dart';
import '../widgets/mnemonic_visual_overlay.dart';
import '../widgets/word_visual_badge.dart';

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
  bool _confirmed = false;
  bool? _wasRight;
  bool _hintVisible = false;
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
      _confirmed = false;
      _wasRight = null;
      _hintVisible = false;
    });
    final step = _session.currentStep;
    switch (step) {
      case RecognitionFixationStep(:final item, :final audioPrompt):
        final loaded = await widget.controller.loadGlyphForItem(item);
        if (!mounted) return;
        setState(() => _glyph = loaded);
        if (audioPrompt) {
          await widget.controller.playItemAudio(item);
        }
      case MiniWordIntroStep(:final word):
        await widget.controller.playWordAudio(word.id);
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

  void _selectChoice(String pickedKey) {
    if (_confirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selectedAnswer = pickedKey);
  }

  void _confirmChoice() {
    final step = _session.currentStep;
    final picked = _selectedAnswer;
    if (picked == null || _confirmed) return;
    bool isCorrect = false;
    switch (step) {
      case RecognitionFixationStep(:final item):
        isCorrect = picked == item.id;
        unawaited(widget.controller.playItemAudio(item));
      case MiniWordFixationStep(:final word):
        isCorrect =
            picked == step.correctMeaningFor(widget.controller.uiLocale);
        unawaited(widget.controller.playWordAudio(word.id));
      case MiniWordIntroStep() || WriteFixationStep() || null:
        return;
    }
    unawaited(
      isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
    );
    setState(() {
      _confirmed = true;
      _wasRight = isCorrect;
      if (!isCorrect) _hintVisible = true;
      _requeueNote =
          isCorrect ? null : widget.controller.t('fixation.requeued');
    });
  }

  Future<void> _continueChoiceStep() async {
    if (!_confirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.recordOutcome(correct: _wasRight == true);
    });
    await _prepareCurrentStep();
  }

  Future<void> _advanceIntroStep() async {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _requeueNote = null;
      _session.recordOutcome(correct: true);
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

  bool get _shouldConfirmExit =>
      !_session.isComplete && (_session.hasStartedProgress || _confirmed);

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

    return PopScope(
      canPop: !_shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
          leading: IconButton(
            tooltip: c.t('common.back'),
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _requestExit,
          ),
          title:
              Text('${c.t('fixation.title')} · ${_phaseLabel(c, step.phase)}'),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                if (_requeueNote != null) _requeuePill(palette),
                                switch (step) {
                                  RecognitionFixationStep() =>
                                    _buildRecognition(c, palette, step),
                                  MiniWordIntroStep() =>
                                    _buildMiniWordIntro(c, palette, step),
                                  MiniWordFixationStep() =>
                                    _buildMiniWord(c, palette, step),
                                  WriteFixationStep() =>
                                    const SizedBox.shrink(),
                                },
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                          decoration: BoxDecoration(
                            color: palette.sheetSurface,
                            border: Border(
                                top: BorderSide(color: palette.hairline)),
                          ),
                          child: _buildChoiceFooter(c, palette, step),
                        ),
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

  Widget _buildChoiceFooter(
    AppController c,
    ShirubePalette palette,
    FixationStep step,
  ) {
    if (step is MiniWordIntroStep) {
      return FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
        onPressed: _advanceIntroStep,
        child: Text(c.t('lesson.next')),
      );
    }
    if (_confirmed) {
      final answerText = switch (step) {
        RecognitionFixationStep(:final item) =>
          '${item.symbol} (${item.reading})',
        MiniWordFixationStep(:final word) =>
          '${word.text} — ${step.correctMeaningFor(c.uiLocale)}',
        _ => '',
      };
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            _wasRight == true
                ? '${c.t('review.recognition_right')} $answerText'
                : c.t('review.recognition_wrong',
                    <String, Object>{'answer': answerText}),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: _wasRight == true
                  ? palette.strokeOverlayMatch
                  : palette.hankoSeal,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            onPressed: _continueChoiceStep,
            child: Text(c.t('lesson.next')),
          ),
        ],
      );
    }
    return FilledButton(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
      onPressed: _selectedAnswer == null ? null : _confirmChoice,
      child: Text(c.t('lesson.check')),
    );
  }

  Widget _buildRecognition(
    AppController c,
    ShirubePalette palette,
    RecognitionFixationStep step,
  ) {
    final hasIllustration =
        MnemonicVisualOverlay.hasCustomIllustration(step.item.symbol);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(20),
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
              const SizedBox(height: 14),
              if (step.audioPrompt)
                FilledButton.tonalIcon(
                  onPressed: () => c.playItemAudio(step.item),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(c.t('study.replay_audio')),
                )
              else
                Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    if (_hintVisible && hasIllustration)
                      MnemonicVisualOverlay(
                        symbol: step.item.symbol,
                        size: 120,
                      ),
                    if (_hintVisible && _glyph != null)
                      KanjiVgGlyphView(
                        glyph: _glyph,
                        fallbackSymbol: step.item.symbol,
                        size: 120,
                      )
                    else
                      Text(
                        step.item.symbol,
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 66,
                          color: palette.inkPrimary,
                        ),
                      ),
                  ],
                ),
              if (_hintVisible) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  c.mnemonicForItem(step.item),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: palette.inkPrimary,
                  ),
                ),
              ],
              if (!_confirmed) ...<Widget>[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => setState(() => _hintVisible = !_hintVisible),
                  icon: Icon(
                    _hintVisible
                        ? Icons.visibility_off_outlined
                        : Icons.lightbulb_outline_rounded,
                    size: 17,
                  ),
                  label: Text(
                    _hintVisible
                        ? c.t('sprint.hide_hint')
                        : c.t('sprint.hint_button'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.3,
          children: step.choices.map((choice) {
            final selected = _selectedAnswer == choice.id;
            final isTarget = choice.id == step.item.id;
            Color? bg;
            Color border = palette.hairline;
            double width = 1.5;
            if (_confirmed) {
              if (isTarget) {
                bg = palette.strokeOverlayMatch.withValues(alpha: 0.2);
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
              onTap: _confirmed ? null : () => _selectChoice(choice.id),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg ?? palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: width),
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

  Widget _buildMiniWordIntro(
    AppController c,
    ShirubePalette palette,
    MiniWordIntroStep step,
  ) {
    final word = step.word;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        children: <Widget>[
          Text(
            c.t('fixation.word_intro_prompt'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: palette.inkSecondary),
          ),
          const SizedBox(height: 16),
          WordVisualBadge(word: word, size: 74),
          const SizedBox(height: 16),
          KanaMoraBar(
            controller: c,
            wordText: word.text,
            fontSize: 36,
            showReadingSublabel: true,
            alignment: WrapAlignment.center,
          ),
          const SizedBox(height: 10),
          Text(
            c.t('words.tap_kana_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: palette.inkSecondary),
          ),
          const SizedBox(height: 14),
          Text(
            word.translationFor(c.uiLocale),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: palette.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            word.reading,
            style: TextStyle(fontSize: 14, color: palette.inkSecondary),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => c.playWordAudio(word.id),
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: Text(c.t('study.replay_audio')),
          ),
        ],
      ),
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
          padding: const EdgeInsets.all(20),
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
              if (_hintVisible || _confirmed) ...<Widget>[
                WordVisualBadge(word: step.word, size: 54),
                const SizedBox(height: 10),
              ],
              Text(
                step.word.text,
                style: TextStyle(
                  fontFamily: 'NotoSerifJP',
                  fontSize: 44,
                  color: palette.inkPrimary,
                ),
              ),
              if (_hintVisible || _confirmed) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  step.word.reading,
                  style: TextStyle(fontSize: 14, color: palette.inkSecondary),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  TextButton.icon(
                    onPressed: () => c.playWordAudio(step.word.id),
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    label: Text(c.t('study.replay_audio')),
                  ),
                  if (!_confirmed)
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _hintVisible = !_hintVisible),
                      icon: Icon(
                        _hintVisible
                            ? Icons.visibility_off_outlined
                            : Icons.lightbulb_outline_rounded,
                        size: 17,
                      ),
                      label: Text(
                        _hintVisible
                            ? c.t('sprint.hide_hint')
                            : c.t('sprint.hint_button'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final opt in options) ...<Widget>[
          Builder(builder: (context) {
            final selected = _selectedAnswer == opt;
            final isTarget = opt == correct;
            Color? bg;
            Color border = palette.hairline;
            double width = 1.5;
            if (_confirmed) {
              if (isTarget) {
                bg = palette.strokeOverlayMatch.withValues(alpha: 0.2);
                border = palette.strokeOverlayMatch;
                width = 2;
              } else if (selected && _wasRight == false) {
                bg = palette.hankoSeal.withValues(alpha: 0.2);
                border = palette.hankoSeal;
                width = 2;
              }
            } else if (selected) {
              bg = palette.accentIndigo.withValues(alpha: 0.18);
              border = palette.accentIndigo;
              width = 2;
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _confirmed ? null : () => _selectChoice(opt),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: bg ?? palette.sheetSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border, width: width),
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
