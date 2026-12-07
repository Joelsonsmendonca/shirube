import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';

/// Guided multi-kana calligraphy pad for writing a whole word one mora at a
/// time using the embedded KanjiVG guides, playing each kana's sound on
/// completion and the full word audio at the end.
class WordWriteScreen extends StatefulWidget {
  const WordWriteScreen({
    super.key,
    required this.controller,
    required this.word,
  });

  final AppController controller;
  final WordEntry word;

  @override
  State<WordWriteScreen> createState() => _WordWriteScreenState();
}

class _WordWriteScreenState extends State<WordWriteScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late final List<String> _morae = WordDrill.morae(widget.word.text);
  final Map<int, KanjiVgGlyph?> _glyphs = <int, KanjiVgGlyph?>{};
  final Set<int> _completedSlots = <int>{};

  int _slotIndex = 0;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  String? _strokeFeedbackKey;
  bool _showGuides = true;
  bool _isDrawing = false;
  bool _wordCompleted = false;

  String get _currentMora => _morae[_slotIndex];
  KanjiVgGlyph? get _currentGlyph => _glyphs[_slotIndex];

  bool get _slotComplete {
    final ref = _currentGlyph?.strokes ?? const <StrokePolyline>[];
    if (ref.isEmpty) return _strokes.isNotEmpty;
    return _strokes.length >= ref.length;
  }

  @override
  void initState() {
    super.initState();
    _loadAllGlyphs();
  }

  Future<void> _loadAllGlyphs() async {
    for (var i = 0; i < _morae.length; i++) {
      final glyph = await widget.controller.loadGlyphForMora(_morae[i]);
      if (!mounted) return;
      setState(() {
        _glyphs[i] = glyph;
      });
    }
    unawaited(widget.controller.playKanaSymbolAudio(_morae.first));
  }

  void _selectSlot(int index) {
    unawaited(HapticFeedback.selectionClick());
    unawaited(widget.controller.playKanaSymbolAudio(_morae[index]));
    setState(() {
      _slotIndex = index;
      _strokes = <List<StrokePoint>>[];
      _strokeFeedbackKey = null;
      _wordCompleted = false;
    });
  }

  void _handleStroke(List<StrokePoint> normalizedStroke) {
    final refStrokes = _currentGlyph?.strokes ?? const <StrokePolyline>[];
    if (refStrokes.isEmpty || !_showGuides) {
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _strokes = <List<StrokePoint>>[..._strokes, normalizedStroke];
        _strokeFeedbackKey = 'stroke.accepted';
      });
      return;
    }

    final expectedIndex = _strokes.length;
    if (expectedIndex >= refStrokes.length) return;

    final result = _validator.validateGuided(
      drawnPoints: normalizedStroke,
      reference: refStrokes[expectedIndex],
      canvasSize: KanjiVgGlyph.coordinateSize,
    );
    if (result.status == GuidedStrokeStatus.ignored) return;

    if (result.status == GuidedStrokeStatus.accepted) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.selectionClick());
    }

    final nextStrokes = result.status == GuidedStrokeStatus.accepted
        ? <List<StrokePoint>>[..._strokes, normalizedStroke]
        : _strokes;
    final justFinishedSlot = result.status == GuidedStrokeStatus.accepted &&
        nextStrokes.length >= refStrokes.length;

    setState(() {
      _strokes = nextStrokes;
      _strokeFeedbackKey = switch (result.status) {
        GuidedStrokeStatus.accepted => 'stroke.accepted',
        GuidedStrokeStatus.wrongStart => 'stroke.wrong_start',
        GuidedStrokeStatus.wrongDirection => 'stroke.wrong_direction',
        GuidedStrokeStatus.offPath => 'stroke.off_path',
        GuidedStrokeStatus.ignored => _strokeFeedbackKey,
      };
      if (justFinishedSlot) {
        _completedSlots.add(_slotIndex);
      }
    });

    if (justFinishedSlot) {
      unawaited(widget.controller.playKanaSymbolAudio(_currentMora));
    }
  }

  void _advanceSlot() {
    unawaited(HapticFeedback.selectionClick());
    _completedSlots.add(_slotIndex);
    if (_slotIndex + 1 < _morae.length) {
      final nextIndex = _slotIndex + 1;
      setState(() {
        _slotIndex = nextIndex;
        _strokes = <List<StrokePoint>>[];
        _strokeFeedbackKey = null;
      });
      unawaited(widget.controller.playKanaSymbolAudio(_morae[nextIndex]));
      return;
    }
    setState(() => _wordCompleted = true);
    unawaited(widget.controller.playWordAudio(widget.word.id));
  }

  void _restartWord() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _completedSlots.clear();
      _slotIndex = 0;
      _strokes = <List<StrokePoint>>[];
      _strokeFeedbackKey = null;
      _wordCompleted = false;
    });
    unawaited(widget.controller.playKanaSymbolAudio(_morae.first));
  }

  void _undoStroke() {
    if (_strokes.isEmpty) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _strokes = _strokes.sublist(0, _strokes.length - 1);
      _strokeFeedbackKey = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final refStrokes = _currentGlyph?.strokes ?? const <StrokePolyline>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.word.text,
          style: const TextStyle(fontFamily: 'NotoSerifJP'),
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
            physics: _isDrawing
                ? const NeverScrollableScrollPhysics()
                : const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            widget.word.translationFor(c.uiLocale),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: palette.inkPrimary,
                            ),
                          ),
                          Text(
                            widget.word.reading,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: c.t('study.replay_audio'),
                      onPressed: () => c.playWordAudio(widget.word.id),
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    for (var i = 0; i < _morae.length; i++)
                      _SlotPill(
                        mora: _morae[i],
                        active: !_wordCompleted && i == _slotIndex,
                        completed: _completedSlots.contains(i),
                        palette: palette,
                        onTap: () => _selectSlot(i),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_wordCompleted)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: palette.sheetSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: Column(
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 48,
                          color: palette.strokeOverlayMatch,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          c.t('words.write_done'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: palette.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.word.text,
                          style: TextStyle(
                            fontFamily: 'NotoSerifJP',
                            fontSize: 34,
                            color: palette.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _restartWord,
                                child: Text(c.t('words.write_again')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: Text(c.t('words.back_to_words')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else ...<Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        c.t('words.write_kana_progress', <String, Object>{
                          'current': _slotIndex + 1,
                          'total': _morae.length,
                          'kana': _currentMora,
                        }),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: palette.inkSecondary,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => c.playKanaSymbolAudio(_currentMora),
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: Text(
                          c.moraLookup.readingForMora(_currentMora) ??
                              _currentMora,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: 340, maxHeight: 340),
                      child: CalligraphyCanvas(
                        strokesNormalized: _strokes,
                        onStrokeCompleted: _handleStroke,
                        stylusOnly: c.stylusOnly,
                        onStylusDetected: () => c.setStylusOnly(true),
                        referenceStrokes: refStrokes,
                        activeGuideStrokeIndex:
                            _showGuides && _strokes.length < refStrokes.length
                                ? _strokes.length
                                : null,
                        showAllGuides: _showGuides,
                        showGhostHint: !_showGuides,
                        onDrawingChanged: (d) => setState(() => _isDrawing = d),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        refStrokes.isEmpty
                            ? ''
                            : c.t('study.stroke_progress', <String, Object>{
                                'current':
                                    _strokes.length.clamp(0, refStrokes.length),
                                'total': refStrokes.length,
                              }),
                        style: TextStyle(
                            fontSize: 13, color: palette.inkSecondary),
                      ),
                      if (_strokeFeedbackKey != null)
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
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              setState(() => _showGuides = !_showGuides),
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
                        onPressed: () => setState(() {
                          _strokes = <List<StrokePoint>>[];
                          _strokeFeedbackKey = null;
                        }),
                        child: Text(c.t('study.clear_canvas')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _slotComplete ? _advanceSlot : null,
                    child: Text(c.t('study.next_step')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotPill extends StatelessWidget {
  const _SlotPill({
    required this.mora,
    required this.active,
    required this.completed,
    required this.palette,
    required this.onTap,
  });

  final String mora;
  final bool active;
  final bool completed;
  final ShirubePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = active
        ? palette.accentIndigo
        : completed
            ? palette.strokeOverlayMatch
            : palette.hairline;
    final bgColor = active
        ? palette.accentIndigo.withValues(alpha: 0.14)
        : completed
            ? palette.strokeOverlayMatch.withValues(alpha: 0.12)
            : palette.sheetSurface;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor, width: active ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                mora,
                style: TextStyle(
                  fontFamily: 'NotoSerifJP',
                  fontSize: 22,
                  color: active ? palette.accentIndigo : palette.inkPrimary,
                ),
              ),
              if (completed) ...<Widget>[
                const SizedBox(width: 4),
                Icon(Icons.check_rounded,
                    size: 15, color: palette.strokeOverlayMatch),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
