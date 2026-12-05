import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/mnemonic_visual_overlay.dart';

enum _StudioStep {
  mnemonic,
  guided,
  freehand,
}

class KanaStudioScreen extends StatefulWidget {
  const KanaStudioScreen({
    super.key,
    required this.controller,
    required this.batch,
  });

  final AppController controller;
  final StudyBatch batch;

  @override
  State<KanaStudioScreen> createState() => _KanaStudioScreenState();
}

class _KanaStudioScreenState extends State<KanaStudioScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late final List<StudyItem> _items;
  int _itemIndex = 0;
  _StudioStep _step = _StudioStep.mnemonic;

  KanjiVgGlyph? _glyph;
  List<List<StrokePoint>> _guidedStrokes = <List<StrokePoint>>[];
  List<List<StrokePoint>> _freehandStrokes = <List<StrokePoint>>[];
  String? _strokeFeedbackKey;
  bool _ghostHintVisible = false;
  bool _visualCueVisible = true;
  FreehandComparison? _freehandComparison;
  bool _isDrawing = false;

  StudyItem get _currentItem => _items[_itemIndex];

  @override
  void initState() {
    super.initState();
    _items = widget.controller.itemsForBatch(widget.batch);
    _loadCurrentGlyph();
  }

  Future<void> _loadCurrentGlyph() async {
    final loaded = await widget.controller.loadGlyphForItem(_currentItem);
    if (!mounted) return;
    setState(() {
      _glyph = loaded;
      _guidedStrokes = <List<StrokePoint>>[];
      _freehandStrokes = <List<StrokePoint>>[];
      _strokeFeedbackKey = null;
      _ghostHintVisible = false;
      _freehandComparison = null;
    });
    await widget.controller.playItemAudio(_currentItem);
  }

  void _handleGuidedStroke(List<StrokePoint> normalizedStroke) {
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    if (refStrokes.isEmpty) {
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

  void _compareFreehand() {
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
    await widget.controller.recordReview(
      itemId: _currentItem.id,
      rating: rating,
    );

    if (_itemIndex + 1 < _items.length) {
      setState(() {
        _itemIndex += 1;
        _step = _StudioStep.mnemonic;
      });
      await _loadCurrentGlyph();
      return;
    }

    await widget.controller.markBatchCompleted(widget.batch);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _editPersonalMnemonic() async {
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
            child: const Text('Cancel'),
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

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];
    final guidedComplete = refStrokes.isEmpty
        ? _guidedStrokes.isNotEmpty
        : _guidedStrokes.length >= refStrokes.length;

    final stepTitle = switch (_step) {
      _StudioStep.mnemonic => c.t('study.step_mnemonic'),
      _StudioStep.guided => c.t('study.step_guided'),
      _StudioStep.freehand => c.t('study.step_freehand'),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          c.t('study.batch_progress', <String, Object>{
            'done': _itemIndex + 1,
            'total': _items.length,
          }),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton.icon(
              onPressed: () => c.setStylusOnly(!c.stylusOnly),
              icon: Icon(
                c.stylusOnly ? Icons.edit_rounded : Icons.touch_app_rounded,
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
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            // Lock parent scrolling while drawing so vertical strokes never drag the page.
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
                    Text(
                      stepTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: palette.inkSecondary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => c.playItemAudio(_currentItem),
                      icon: const Icon(Icons.volume_up_rounded, size: 18),
                      label: Text(_currentItem.reading),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // One anchored 1:1 spatial frame shared across all 3 steps, sized to fit one screen.
                Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: 340, maxHeight: 340),
                    child: _step == _StudioStep.mnemonic
                        ? AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: palette.sheetSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Stack(
                                    alignment: Alignment.center,
                                    children: <Widget>[
                                      if (_visualCueVisible)
                                        MnemonicVisualOverlay(
                                          symbol: _currentItem.symbol,
                                          size: 138,
                                        ),
                                      Text(
                                        _currentItem.symbol,
                                        style: TextStyle(
                                          fontFamily: 'NotoSerifJP',
                                          fontSize: 102,
                                          height: 1.05,
                                          color: palette.inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        _currentItem.reading,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          color: palette.accentIndigo,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (MnemonicVisualOverlay
                                          .hasCustomIllustration(
                                              _currentItem.symbol))
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          tooltip: c.t('mnemonic.visual_cue'),
                                          onPressed: () => setState(
                                            () => _visualCueVisible =
                                                !_visualCueVisible,
                                          ),
                                          icon: Icon(
                                            _visualCueVisible
                                                ? Icons.visibility_rounded
                                                : Icons.visibility_off_outlined,
                                            size: 18,
                                            color: palette.inkSecondary,
                                          ),
                                        ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: c.t('mnemonic.edit_title'),
                                        onPressed: _editPersonalMnemonic,
                                        icon: Icon(
                                          Icons.edit_note_rounded,
                                          size: 20,
                                          color: palette.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_currentItem.meaningFor(c.uiLocale)
                                      case final meaning?) ...<Widget>[
                                    Text(
                                      meaning,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _kanjiReadings(c, _currentItem),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: palette.inkSecondary,
                                      ),
                                    ),
                                    if (_currentItem.example
                                        case final example?) ...<Widget>[
                                      const SizedBox(height: 2),
                                      Text(
                                        c.t('kanji.example', <String, Object>{
                                          'written': example.written,
                                          'kana': example.kana,
                                          'meaning':
                                              example.meaningFor(c.uiLocale),
                                        }),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: palette.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    c.mnemonicForItem(_currentItem),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: palette.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _step == _StudioStep.guided
                            ? CalligraphyCanvas(
                                strokesNormalized: _guidedStrokes,
                                onStrokeCompleted: _handleGuidedStroke,
                                stylusOnly: c.stylusOnly,
                                onStylusDetected: () => c.setStylusOnly(true),
                                referenceStrokes: refStrokes,
                                activeGuideStrokeIndex:
                                    _guidedStrokes.length < refStrokes.length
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
                                showOverlayComparison:
                                    _freehandComparison != null,
                                onDrawingChanged: (drawing) =>
                                    setState(() => _isDrawing = drawing),
                              ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_step == _StudioStep.mnemonic)
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => c.playItemAudio(_currentItem),
                          icon: const Icon(Icons.volume_up_rounded, size: 18),
                          label: Text(c.t('study.replay_audio')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              setState(() => _step = _StudioStep.guided),
                          child: Text(c.t('study.next_step')),
                        ),
                      ),
                    ],
                  )
                else if (_step == _StudioStep.guided)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            refStrokes.isEmpty
                                ? ''
                                : c.t('study.stroke_progress', <String, Object>{
                                    'current': _guidedStrokes.length
                                        .clamp(0, refStrokes.length),
                                    'total': refStrokes.length,
                                  }),
                            style: TextStyle(
                                fontSize: 13, color: palette.inkSecondary),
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
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() {
                                _guidedStrokes = <List<StrokePoint>>[];
                                _strokeFeedbackKey = null;
                              }),
                              child: Text(c.t('study.clear_canvas')),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: guidedComplete
                                  ? () => setState(() {
                                        _step = _StudioStep.freehand;
                                        _strokeFeedbackKey = null;
                                      })
                                  : null,
                              child: Text(c.t('study.next_step')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_freehandComparison != null) ...<Widget>[
                        Text(
                          c.t('stroke.similarity', <String, Object>{
                            'percent':
                                (_freehandComparison!.overallSimilarity * 100)
                                    .round(),
                          }),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.strokeOverlayMatch,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _rateAndAdvance(FsrsRating.again),
                                child: Text(c.t('rating.again')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _rateAndAdvance(FsrsRating.hard),
                                child: Text(c.t('rating.hard')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () =>
                                    _rateAndAdvance(FsrsRating.good),
                                child: Text(c.t('rating.good')),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        Row(
                          children: <Widget>[
                            OutlinedButton(
                              onPressed: () => setState(
                                  () => _ghostHintVisible = !_ghostHintVisible),
                              child: Text(c.t('study.ghost_hint')),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => setState(() {
                                _freehandStrokes = <List<StrokePoint>>[];
                              }),
                              child: Text(c.t('study.clear_canvas')),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: _freehandStrokes.isEmpty
                                    ? null
                                    : _compareFreehand,
                                child: Text(c.t('study.check_drawing')),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _kanjiReadings(AppController c, StudyItem item) => <String>[
      if (item.onReadings.isNotEmpty)
        c.t('kanji.on_readings',
            <String, Object>{'readings': item.onReadings.join('、')}),
      if (item.kunReadings.isNotEmpty)
        c.t('kanji.kun_readings', <String, Object>{
          'readings': item.kunReadings.map(StudyItem.displayKun).join('、'),
        }),
    ].join('   ');
