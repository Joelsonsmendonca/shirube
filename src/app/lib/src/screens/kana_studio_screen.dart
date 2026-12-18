import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/kanjivg_glyph_view.dart';
import '../widgets/mnemonic_visual_overlay.dart';
import 'batch_fixation_screen.dart';

class KanaStudioScreen extends StatefulWidget {
  const KanaStudioScreen({
    super.key,
    required this.controller,
    required this.batch,
    this.initialPhase = KanaStudioPhase.visualCue,
  });

  final AppController controller;
  final StudyBatch batch;
  final KanaStudioPhase initialPhase;

  @override
  State<KanaStudioScreen> createState() => _KanaStudioScreenState();
}

class _KanaStudioScreenState extends State<KanaStudioScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late KanaStudioSession _session;
  String? _requeueBanner;

  KanjiVgGlyph? _glyph;
  List<List<StrokePoint>> _guidedStrokes = <List<StrokePoint>>[];
  List<List<StrokePoint>> _freehandStrokes = <List<StrokePoint>>[];
  String? _strokeFeedbackKey;
  bool _ghostHintVisible = false;
  bool _visualCueVisible = true;
  bool _freehandCueHintVisible = false;
  int _strokeReplayToken = 0;
  FreehandComparison? _freehandComparison;
  bool _isDrawing = false;

  // Cue-check mini-quiz state
  List<StudyItem> _cueCheckChoices = const <StudyItem>[];
  StudyItem? _cueCheckSelected;
  bool _cueCheckConfirmed = false;
  bool? _cueCheckWasRight;
  bool _cueCheckHintVisible = false;

  StudyItem get _currentItem => _session.currentItem;

  bool get _guidedComplete {
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    return refStrokes.isEmpty
        ? _guidedStrokes.isNotEmpty
        : _guidedStrokes.length >= refStrokes.length;
  }

  bool get _shouldConfirmExit => _session.hasStartedProgress;

  @override
  void initState() {
    super.initState();
    final batchItems = widget.controller.itemsForBatch(widget.batch);
    final pool = widget.controller.catalog.items
        .where((i) => i.script == widget.batch.script)
        .toList();
    _session = KanaStudioSession.build(
      batchItems: batchItems,
      distractorPool: pool,
      initialPhase: widget.initialPhase,
    );
    _prepareCurrentStep();
  }

  Future<void> _prepareCurrentStep() async {
    final item = _currentItem;
    final phase = _session.phase;
    setState(() {
      _guidedStrokes = <List<StrokePoint>>[];
      _freehandStrokes = <List<StrokePoint>>[];
      _strokeFeedbackKey = null;
      _ghostHintVisible = false;
      _freehandCueHintVisible = false;
      _freehandComparison = null;
      _visualCueVisible = true;
      _cueCheckSelected = null;
      _cueCheckConfirmed = false;
      _cueCheckWasRight = null;
      _cueCheckHintVisible = false;
      _cueCheckChoices = phase == KanaStudioPhase.cueCheck
          ? _session.cueCheckChoices()
          : const <StudyItem>[];
    });
    final loaded = await widget.controller.loadGlyphForItem(item);
    if (!mounted) return;
    setState(() => _glyph = loaded);
    if (phase != KanaStudioPhase.cueCheck) {
      await widget.controller.playItemAudio(item);
    }
  }

  void _handleGuidedStroke(List<StrokePoint> normalizedStroke) {
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    if (refStrokes.isEmpty) {
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _guidedStrokes = <List<StrokePoint>>[
          ..._guidedStrokes,
          normalizedStroke
        ];
      });
      return;
    }

    final expectedIndex = _guidedStrokes.length;
    if (expectedIndex >= refStrokes.length) {
      return;
    }

    final result = _validator.validateGuided(
      drawnPoints: normalizedStroke,
      reference: refStrokes[expectedIndex],
      canvasSize: KanjiVgGlyph.coordinateSize,
    );

    if (result.status == GuidedStrokeStatus.ignored) {
      return;
    }

    if (result.status == GuidedStrokeStatus.accepted) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.selectionClick());
    }

    setState(() {
      switch (result.status) {
        case GuidedStrokeStatus.accepted:
          _guidedStrokes = <List<StrokePoint>>[
            ..._guidedStrokes,
            normalizedStroke
          ];
          _strokeFeedbackKey = 'stroke.accepted';
        case GuidedStrokeStatus.wrongStart:
          _strokeFeedbackKey = 'stroke.wrong_start';
        case GuidedStrokeStatus.wrongDirection:
          _strokeFeedbackKey = 'stroke.wrong_direction';
        case GuidedStrokeStatus.offPath:
          _strokeFeedbackKey = 'stroke.off_path';
        case GuidedStrokeStatus.ignored:
          break;
      }
    });
  }

  void _handleFreehandStroke(List<StrokePoint> normalizedStroke) {
    setState(() {
      _freehandStrokes = <List<StrokePoint>>[
        ..._freehandStrokes,
        normalizedStroke
      ];
    });
  }

  void _undoFreehandStroke() {
    if (_session.phase != KanaStudioPhase.freehand ||
        _freehandComparison != null ||
        _freehandStrokes.isEmpty) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _freehandStrokes =
          _freehandStrokes.sublist(0, _freehandStrokes.length - 1);
    });
  }

  void _goPreviousStep() {
    if (!_session.canGoBack) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.goBack();
      _requeueBanner = null;
    });
    unawaited(_prepareCurrentStep());
  }

  void _advanceVisualCue() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.advanceVisualCue();
      _requeueBanner = null;
    });
    unawaited(_prepareCurrentStep());
  }

  void _selectCueCheck(StudyItem option) {
    if (_cueCheckConfirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _cueCheckSelected = option);
  }

  void _confirmCueCheck() {
    final option = _cueCheckSelected;
    if (option == null || _cueCheckConfirmed) return;
    final correct = option.id == _currentItem.id;
    unawaited(
      correct ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
    );
    setState(() {
      _cueCheckConfirmed = true;
      _cueCheckWasRight = correct;
      if (!correct) _cueCheckHintVisible = true;
    });
    unawaited(widget.controller.playItemAudio(_currentItem));
  }

  void _advanceCueCheck() {
    if (!_cueCheckConfirmed) return;
    final correct = _cueCheckWasRight == true;
    setState(() {
      _requeueBanner = correct ? null : widget.controller.t('review.requeued');
      _session.recordCueCheck(correct: correct);
    });
    unawaited(_prepareCurrentStep());
  }

  void _advanceGuided() {
    if (!_guidedComplete) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.advanceGuided();
      _requeueBanner = null;
    });
    unawaited(_prepareCurrentStep());
  }

  void _advanceShortcut() {
    switch (_session.phase) {
      case KanaStudioPhase.visualCue:
        _advanceVisualCue();
      case KanaStudioPhase.cueCheck:
        if (_cueCheckConfirmed) {
          _advanceCueCheck();
        } else if (_cueCheckSelected != null) {
          _confirmCueCheck();
        }
      case KanaStudioPhase.guided:
        if (_guidedComplete) _advanceGuided();
      case KanaStudioPhase.freehand:
        if (_freehandComparison == null && _freehandStrokes.isNotEmpty) {
          _compareFreehand();
        }
    }
  }

  void _compareFreehand() {
    unawaited(HapticFeedback.lightImpact());
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    final comparison = _validator.compareFreehand(
      drawnStrokes: _freehandStrokes,
      referenceStrokes: refStrokes,
      canvasSize: KanjiVgGlyph.coordinateSize,
    );
    setState(() {
      _freehandComparison = comparison;
    });
  }

  Future<void> _rateAndAdvance(FsrsRating rating) async {
    unawaited(HapticFeedback.selectionClick());
    await widget.controller.recordReview(
      itemId: _currentItem.id,
      rating: rating,
    );

    final again = rating == FsrsRating.again;
    setState(() {
      _requeueBanner = again ? widget.controller.t('review.requeued') : null;
      _session.recordFreehand(again: again);
    });

    if (!_session.isComplete) {
      await _prepareCurrentStep();
      return;
    }

    await widget.controller.markBatchCompleted(widget.batch);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BatchFixationScreen(
          controller: widget.controller,
          batch: widget.batch,
        ),
      ),
    );
  }

  Future<void> _requestExit() async {
    if (!_shouldConfirmExit) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final c = widget.controller;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.t('study.leave_batch_title')),
        content: Text(c.t('study.leave_batch_body')),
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

  Future<void> _editPersonalHint() async {
    final c = widget.controller;
    final ctrl = TextEditingController(text: c.mnemonicForItem(_currentItem));
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${c.t('mnemonic.edit_title')} (${_currentItem.symbol})'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: c.t('mnemonic.edit_hint'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(c.t('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(c.t('mnemonic.save')),
          ),
        ],
      ),
    );
    if (saved == true && ctrl.text.trim().isNotEmpty) {
      await c.saveCustomMnemonic(itemId: _currentItem.id, text: ctrl.text);
      if (mounted) setState(() {});
    }
    ctrl.dispose();
  }

  String _phaseTitle(AppController c) => switch (_session.phase) {
        KanaStudioPhase.visualCue => c.t('study.step_mnemonic'),
        KanaStudioPhase.cueCheck => c.t('study.step_cue_check'),
        KanaStudioPhase.guided => c.t('study.step_guided'),
        KanaStudioPhase.freehand => c.t('study.step_freehand'),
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
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    final guidedComplete = _guidedComplete;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final screenSize = MediaQuery.sizeOf(context);
    final compactAppBar =
        screenSize.height < 520 && screenSize.width > screenSize.height;
    final phase = _session.phase;
    final stepTitle = _phaseTitle(c);
    final isWritingPhase =
        phase == KanaStudioPhase.guided || phase == KanaStudioPhase.freehand;

    return PopScope(
      canPop: !_shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _goPreviousStep,
          const SingleActivator(LogicalKeyboardKey.arrowRight):
              _advanceShortcut,
          const SingleActivator(LogicalKeyboardKey.enter): _advanceShortcut,
          const SingleActivator(LogicalKeyboardKey.keyR): () =>
              unawaited(c.playItemAudio(_currentItem)),
          const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
              _undoFreehandStroke,
          const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
              _undoFreehandStroke,
          const SingleActivator(LogicalKeyboardKey.digit1): () {
            if (phase == KanaStudioPhase.freehand &&
                _freehandComparison != null) {
              unawaited(_rateAndAdvance(FsrsRating.again));
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit2): () {
            if (phase == KanaStudioPhase.freehand &&
                _freehandComparison != null) {
              unawaited(_rateAndAdvance(FsrsRating.hard));
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit3): () {
            if (phase == KanaStudioPhase.freehand &&
                _freehandComparison != null) {
              unawaited(_rateAndAdvance(FsrsRating.good));
            }
          },
          const SingleActivator(LogicalKeyboardKey.digit4): () {
            if (phase == KanaStudioPhase.freehand &&
                _freehandComparison != null) {
              unawaited(_rateAndAdvance(FsrsRating.easy));
            }
          },
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(
              toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
              leading: IconButton(
                tooltip: c.t('common.back'),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _requestExit,
              ),
              titleSpacing: 0,
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${c.t('study.step_of', <String, Object>{
                        'current': _session.phaseNumber,
                        'total': KanaStudioSession.phaseCount
                      })} · $stepTitle · ${_session.phaseCurrentIndex}/${_session.phaseTotal}',
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(end: _session.overallProgress),
                  builder: (_, value, __) => LinearProgressIndicator(
                    value: value.clamp(0.04, 1.0),
                    minHeight: 3,
                    color: palette.inkPrimary,
                    backgroundColor: palette.hairline,
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => c.setAudioSlow(!c.audioSlow),
                  child: Text(c.audioSlow ? '0.75x' : '1.0x'),
                ),
                if (isWritingPhase)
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
            body: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isLandscapeCompact = constraints.maxHeight < 500 &&
                      constraints.maxWidth > constraints.maxHeight;
                  return switch (phase) {
                    KanaStudioPhase.visualCue => _buildVisualCuePhase(
                        c: c,
                        palette: palette,
                        isLandscape: isLandscapeCompact,
                        constraints: constraints,
                      ),
                    KanaStudioPhase.cueCheck => _buildCueCheckPhase(
                        c: c,
                        palette: palette,
                      ),
                    KanaStudioPhase.guided ||
                    KanaStudioPhase.freehand =>
                      isLandscapeCompact
                          ? _buildLandscapeWritingBody(
                              c: c,
                              palette: palette,
                              refStrokes: refStrokes,
                              guidedComplete: guidedComplete,
                              disableAnim: disableAnim,
                              stepTitle: stepTitle,
                              constraints: constraints,
                            )
                          : _buildPortraitWritingBody(
                              c: c,
                              palette: palette,
                              refStrokes: refStrokes,
                              guidedComplete: guidedComplete,
                              disableAnim: disableAnim,
                              stepTitle: stepTitle,
                            ),
                  };
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Phase 1: Dedicated full-stage Visual Cue (Dica visual em tela cheia)
  // ---------------------------------------------------------------------------
  Widget _buildVisualCuePhase({
    required AppController c,
    required ShirubePalette palette,
    required bool isLandscape,
    required BoxConstraints constraints,
  }) {
    final item = _currentItem;
    final hasIllustration =
        MnemonicVisualOverlay.hasCustomIllustration(item.symbol);
    final stageSide = isLandscape
        ? math
            .min(constraints.maxHeight - 44, constraints.maxWidth * 0.44)
            .clamp(144.0, 244.0)
        : math.min(constraints.maxWidth - 48, 250.0).clamp(180.0, 250.0);

    final stageCard = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GestureDetector(
          onTap: hasIllustration
              ? () {
                  unawaited(HapticFeedback.selectionClick());
                  setState(() => _visualCueVisible = !_visualCueVisible);
                }
              : () => setState(() => _strokeReplayToken += 1),
          child: Container(
            width: stageSide,
            height: stageSide,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.sheetSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasIllustration && _visualCueVisible
                    ? palette.accentIndigo.withValues(alpha: 0.55)
                    : palette.hairline,
                width: hasIllustration && _visualCueVisible ? 1.5 : 1,
              ),
            ),
            child: Stack(
              children: <Widget>[
                if (KanaMoraLookup.hasPrintedVariantDifference(item.symbol))
                  Positioned(
                    top: 0,
                    right: 0,
                    child: _buildPrintedVariantBadge(c, palette),
                  ),
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      if (hasIllustration)
                        MnemonicVisualOverlay(
                          symbol: item.symbol,
                          size: stageSide * 0.78,
                          visible: _visualCueVisible,
                        ),
                      KanjiVgGlyphView(
                        glyph: _glyph,
                        fallbackSymbol: item.symbol,
                        size: stageSide * 0.78,
                        replayToken: _strokeReplayToken,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasIllustration) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            c.t('cues.tap_to_flip'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: palette.inkSecondary),
          ),
        ],
      ],
    );

    final meaning = item.meaningFor(c.uiLocale);
    final example = item.example;
    final kanjiDetails = meaning == null
        ? const <Widget>[]
        : <Widget>[
            Text(
              meaning,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: palette.inkPrimary,
              ),
            ),
            if (item.onReadings.isNotEmpty ||
                item.kunReadings.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  if (item.onReadings.isNotEmpty)
                    Text(
                      c.t('kanji.on_readings', <String, Object>{
                        'readings': item.onReadings.join('・'),
                      }),
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.inkSecondary,
                      ),
                    ),
                  if (item.kunReadings.isNotEmpty)
                    Text(
                      c.t('kanji.kun_readings', <String, Object>{
                        'readings': item.kunReadings.join('・'),
                      }),
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.inkSecondary,
                      ),
                    ),
                ],
              ),
            ],
            if (example != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                c.t('kanji.example', <String, Object>{
                  'written': example.written,
                  'kana': example.kana,
                  'meaning': example.meaningFor(c.uiLocale),
                }),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: palette.inkPrimary,
                ),
              ),
            ],
          ];

    final cueControlsRow = Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (meaning == null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: palette.accentIndigo.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              item.reading,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: palette.inkPrimary,
              ),
            ),
          ),
        if (hasIllustration)
          OutlinedButton.icon(
            onPressed: () {
              unawaited(HapticFeedback.selectionClick());
              setState(() => _visualCueVisible = !_visualCueVisible);
            },
            icon: Icon(
              _visualCueVisible
                  ? Icons.visibility_off_rounded
                  : Icons.brush_rounded,
              size: 16,
            ),
            label: Text(
              _visualCueVisible
                  ? c.t('study.cue_toggle_hide')
                  : c.t('study.cue_toggle_show'),
            ),
          ),
        IconButton.outlined(
          tooltip: c.t('study.replay_strokes'),
          onPressed: () => setState(() => _strokeReplayToken += 1),
          icon: const Icon(Icons.replay_rounded, size: 18),
        ),
      ],
    );

    final cueTextCard = Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              c.mnemonicForItem(item),
              style: TextStyle(
                fontSize: 15.5,
                height: 1.48,
                color: palette.inkPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: c.t('mnemonic.edit_title'),
            visualDensity: VisualDensity.compact,
            onPressed: _editPersonalHint,
            icon: Icon(
              Icons.edit_outlined,
              size: 18,
              color: palette.inkSecondary,
            ),
          ),
        ],
      ),
    );

    final footer = Row(
      children: <Widget>[
        if (_session.canGoBack) ...<Widget>[
          IconButton.outlined(
            tooltip: c.t('study.prev_step'),
            onPressed: _goPreviousStep,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => c.playItemAudio(item),
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(c.t('study.replay_audio')),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            onPressed: _advanceVisualCue,
            child: Text(c.t('study.next_step')),
          ),
        ),
      ],
    );

    if (isLandscape) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Row(
          children: <Widget>[
            Center(child: stageCard),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ...kanjiDetails,
                          if (kanjiDetails.isNotEmpty)
                            const SizedBox(height: 8),
                          cueControlsRow,
                          const SizedBox(height: 10),
                          cueTextCard,
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  footer,
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(child: stageCard),
                    const SizedBox(height: 14),
                    ...kanjiDetails,
                    if (kanjiDetails.isNotEmpty) const SizedBox(height: 10),
                    cueControlsRow,
                    const SizedBox(height: 14),
                    cueTextCard,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Phase 2: Quick sight check before tracing (Reconhecer no olho)
  // ---------------------------------------------------------------------------
  Widget _buildCueCheckPhase({
    required AppController c,
    required ShirubePalette palette,
  }) {
    final item = _currentItem;
    final showIllustration = _cueCheckHintVisible &&
        MnemonicVisualOverlay.hasCustomIllustration(item.symbol);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_requeueBanner != null) _buildRequeueBanner(palette),
                    Text(
                      c.t('study.cue_check_subtitle'),
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 13, color: palette.inkSecondary),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: palette.sheetSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            c.t('study.cue_check_prompt'),
                            style: TextStyle(
                              fontSize: 14.5,
                              color: palette.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Stack(
                            alignment: Alignment.center,
                            children: <Widget>[
                              if (showIllustration)
                                MnemonicVisualOverlay(
                                  symbol: item.symbol,
                                  size: 116,
                                ),
                              if (showIllustration && _glyph != null)
                                KanjiVgGlyphView(
                                  glyph: _glyph,
                                  fallbackSymbol: item.symbol,
                                  size: 116,
                                )
                              else
                                Text(
                                  item.symbol,
                                  style: TextStyle(
                                    fontFamily: 'NotoSerifJP',
                                    fontSize: 64,
                                    height: 1.05,
                                    color: palette.inkPrimary,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (_cueCheckHintVisible) ...<Widget>[
                            Text(
                              c.mnemonicForItem(item),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.42,
                                color: palette.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          if (!_cueCheckConfirmed)
                            TextButton.icon(
                              onPressed: () => setState(
                                () => _cueCheckHintVisible =
                                    !_cueCheckHintVisible,
                              ),
                              icon: Icon(
                                _cueCheckHintVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.lightbulb_outline_rounded,
                                size: 17,
                              ),
                              label: Text(
                                _cueCheckHintVisible
                                    ? c.t('sprint.hide_hint')
                                    : c.t('sprint.hint_button'),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.35,
                      children: _cueCheckChoices.map((opt) {
                        final isTarget = opt.id == item.id;
                        final isSelected = _cueCheckSelected?.id == opt.id;
                        Color border = palette.hairline;
                        Color? fill;
                        double width = 1;
                        if (_cueCheckConfirmed) {
                          if (isTarget) {
                            border = palette.strokeOverlayMatch;
                            fill = palette.strokeOverlayMatch
                                .withValues(alpha: 0.16);
                            width = 2;
                          } else if (isSelected) {
                            border = palette.hankoSeal;
                            fill = palette.hankoSeal.withValues(alpha: 0.16);
                            width = 2;
                          }
                        } else if (isSelected) {
                          border = palette.accentIndigo;
                          fill = palette.accentIndigo.withValues(alpha: 0.16);
                          width = 2;
                        }
                        return Material(
                          color: fill ?? palette.sheetSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: border, width: width),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: _cueCheckConfirmed
                                ? null
                                : () => _selectCueCheck(opt),
                            child: Center(
                              child: Text(
                                opt.reading,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  color: palette.inkPrimary,
                                ),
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
                  if (_cueCheckConfirmed) ...<Widget>[
                    Text(
                      _cueCheckWasRight == true
                          ? '${c.t('review.recognition_right')} ${item.symbol} (${item.reading})'
                          : c.t('review.recognition_wrong', <String, Object>{
                              'answer': '${item.symbol} (${item.reading})',
                            }),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: _cueCheckWasRight == true
                            ? palette.strokeOverlayMatch
                            : palette.hankoSeal,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: _advanceCueCheck,
                      child: Text(c.t('lesson.next')),
                    ),
                  ] else
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed:
                          _cueCheckSelected == null ? null : _confirmCueCheck,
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

  // ---------------------------------------------------------------------------
  // Phase 3 & 4: Guided Tracing and Shuffled Freehand Recall
  // ---------------------------------------------------------------------------
  Widget _buildRequeueBanner(ShirubePalette palette) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: palette.hankoSeal.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          _requeueBanner!,
          style: TextStyle(fontSize: 12.5, color: palette.inkPrimary),
        ),
      );

  Widget _buildStepHeader(
    AppController c,
    ShirubePalette palette,
    String stepTitle,
  ) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_session.canGoBack)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: c.t('study.prev_step'),
                    onPressed: _goPreviousStep,
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      size: 18,
                      color: palette.inkSecondary,
                    ),
                  ),
                Flexible(
                  child: Text(
                    stepTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: palette.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => c.playItemAudio(_currentItem),
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: Text(_currentItem.reading),
          ),
        ],
      );

  Widget _buildPrintedVariantBadge(AppController c, ShirubePalette palette) =>
      Tooltip(
        message: c.t('study.printed_differs_hint'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: palette.elevatedSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: palette.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                c.t('study.printed_form'),
                style: TextStyle(fontSize: 11, color: palette.inkSecondary),
              ),
              const SizedBox(width: 6),
              Text(
                _currentItem.symbol,
                style: TextStyle(
                  fontFamily: 'NotoSerifJP',
                  fontSize: 20,
                  height: 1.05,
                  color: palette.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildWritingCanvas(
    AppController c,
    List<StrokePolyline> refStrokes,
  ) =>
      _session.phase == KanaStudioPhase.guided
          ? CalligraphyCanvas(
              strokesNormalized: _guidedStrokes,
              onStrokeCompleted: _handleGuidedStroke,
              stylusOnly: c.stylusOnly,
              onStylusDetected: () => c.setStylusOnly(true),
              referenceStrokes: refStrokes,
              activeGuideStrokeIndex: _guidedStrokes.length < refStrokes.length
                  ? _guidedStrokes.length
                  : null,
              showAllGuides: true,
              onDrawingChanged: (drawing) =>
                  setState(() => _isDrawing = drawing),
            )
          : CalligraphyCanvas(
              strokesNormalized: _freehandStrokes,
              onStrokeCompleted: _handleFreehandStroke,
              stylusOnly: c.stylusOnly,
              onStylusDetected: () => c.setStylusOnly(true),
              referenceStrokes: refStrokes,
              showGhostHint: _ghostHintVisible,
              showOverlayComparison: _freehandComparison != null,
              onDrawingChanged: (drawing) =>
                  setState(() => _isDrawing = drawing),
            );

  Widget _buildStrokeProgressRow(
    AppController c,
    ShirubePalette palette,
    List<StrokePolyline> refStrokes,
  ) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            refStrokes.isEmpty
                ? ''
                : c.t('study.stroke_progress', <String, Object>{
                    'current':
                        _guidedStrokes.length.clamp(0, refStrokes.length),
                    'total': refStrokes.length,
                  }),
            style: TextStyle(fontSize: 13, color: palette.inkSecondary),
          ),
          if (_strokeFeedbackKey != null) ...<Widget>[
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                c.t(_strokeFeedbackKey!),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13,
                  color: _strokeFeedbackKey == 'stroke.accepted'
                      ? palette.strokeOverlayMatch
                      : palette.hankoSeal,
                ),
              ),
            ),
          ],
        ],
      );

  Widget _buildActionFooter(
    AppController c,
    ShirubePalette palette,
    List<StrokePolyline> refStrokes,
    bool guidedComplete, {
    required bool includeGuidedStatus,
  }) {
    if (_session.phase == KanaStudioPhase.guided) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (includeGuidedStatus) ...<Widget>[
            _buildStrokeProgressRow(c, palette, refStrokes),
            const SizedBox(height: 10),
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _guidedStrokes = <List<StrokePoint>>[];
                    _strokeFeedbackKey = null;
                  }),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('study.clear_canvas')),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: guidedComplete ? _advanceGuided : null,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('study.next_step')),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_freehandComparison != null) ...<Widget>[
          Text(
            c.t('stroke.similarity', <String, Object>{
              'percent': (_freehandComparison!.overallSimilarity * 100).round(),
            }),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: palette.strokeOverlayMatch,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                  onPressed: () => _rateAndAdvance(FsrsRating.again),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.again')),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                  onPressed: () => _rateAndAdvance(FsrsRating.hard),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.hard')),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                  onPressed: () => _rateAndAdvance(FsrsRating.good),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.good')),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                  onPressed: () => _rateAndAdvance(FsrsRating.easy),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.t('rating.easy')),
                  ),
                ),
              ),
            ],
          ),
        ] else ...<Widget>[
          if (_freehandCueHintVisible) ...<Widget>[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: palette.sheetSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: palette.hairline),
              ),
              child: Text(
                c.mnemonicForItem(_currentItem),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: palette.inkPrimary),
              ),
            ),
          ],
          Row(
            children: () {
              final ctrls = <Widget>[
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
                  onPressed: () => setState(
                    () => _freehandCueHintVisible = !_freehandCueHintVisible,
                  ),
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  tooltip: c.t('study.undo_stroke'),
                  onPressed:
                      _freehandStrokes.isEmpty ? null : _undoFreehandStroke,
                  icon: const Icon(Icons.undo_rounded, size: 18),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _freehandStrokes = <List<StrokePoint>>[];
                  }),
                  child: Text(c.t('study.clear_canvas')),
                ),
              ];
              return c.leftHanded ? ctrls.reversed.toList() : ctrls;
            }(),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            onPressed: _freehandStrokes.isEmpty ? null : _compareFreehand,
            child: Text(c.t('study.check_drawing')),
          ),
        ],
      ],
    );
  }

  Widget _buildLandscapeWritingBody({
    required AppController c,
    required ShirubePalette palette,
    required List<StrokePolyline> refStrokes,
    required bool guidedComplete,
    required bool disableAnim,
    required String stepTitle,
    required BoxConstraints constraints,
  }) {
    final canvasSide = math
        .min(constraints.maxHeight - 16, constraints.maxWidth * 0.48)
        .clamp(160.0, 340.0);

    final visualPane = SizedBox(
      width: canvasSide,
      height: canvasSide,
      child: AnimatedSwitcher(
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOutCubic,
        child: KeyedSubtree(
          key: ValueKey<String>(
              '${_currentItem.id}:${_session.phase.name}:land'),
          child: _buildWritingCanvas(c, refStrokes),
        ),
      ),
    );

    final controlPane = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_requeueBanner != null) _buildRequeueBanner(palette),
          _buildStepHeader(c, palette, stepTitle),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: _session.phase == KanaStudioPhase.guided
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _buildStrokeProgressRow(c, palette, refStrokes),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 8),
          _buildActionFooter(
            c,
            palette,
            refStrokes,
            guidedComplete,
            includeGuidedStatus: false,
          ),
        ],
      ),
    );

    final panes = c.leftHanded
        ? <Widget>[visualPane, const SizedBox(width: 16), controlPane]
        : <Widget>[controlPane, const SizedBox(width: 16), visualPane];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: panes,
      ),
    );
  }

  Widget _buildPortraitWritingBody({
    required AppController c,
    required ShirubePalette palette,
    required List<StrokePolyline> refStrokes,
    required bool guidedComplete,
    required bool disableAnim,
    required String stepTitle,
  }) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                physics:
                    _isDrawing ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_requeueBanner != null) _buildRequeueBanner(palette),
                    _buildStepHeader(c, palette, stepTitle),
                    const SizedBox(height: 12),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: AnimatedSwitcher(
                            duration: disableAnim
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            switchInCurve: Curves.easeOutCubic,
                            child: KeyedSubtree(
                              key: ValueKey<String>(
                                  '${_currentItem.id}:${_session.phase.name}'),
                              child: _buildWritingCanvas(c, refStrokes),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: _buildActionFooter(
                c,
                palette,
                refStrokes,
                guidedComplete,
                includeGuidedStatus: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
