import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import 'confusable_pairs_screen.dart';

/// Dedicated FSRS-5 due-review session: recall from audio + romaji, draw from memory,
/// compare with KanjiVG overlay, and self-rate (persisted immediately after every card).
class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  final StrokeValidator _validator = const StrokeValidator();

  late List<StudyItem> _queue;
  int _index = 0;
  KanjiVgGlyph? _glyph;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _ghostHintVisible = false;
  FreehandComparison? _comparison;
  bool _isDrawing = false;
  bool _sessionComplete = false;

  StudyItem? get _currentItem =>
      (_index >= 0 && _index < _queue.length) ? _queue[_index] : null;

  @override
  void initState() {
    super.initState();
    _queue = List<StudyItem>.from(widget.controller.dueStudyItems);
    if (_queue.isNotEmpty) {
      _loadCurrent();
    }
  }

  Future<void> _loadCurrent() async {
    final item = _currentItem;
    if (item == null) return;
    final loaded = await widget.controller.loadGlyphForItem(item);
    if (!mounted) return;
    setState(() {
      _glyph = loaded;
      _strokes = <List<StrokePoint>>[];
      _ghostHintVisible = false;
      _comparison = null;
    });
    await widget.controller.playItemAudio(item);
  }

  void _compare() {
    final ref = _glyph?.strokes ?? const <StrokePolyline>[];
    final cmp = _validator.compareFreehand(
      drawnStrokes: _strokes,
      referenceStrokes: ref,
      canvasSize: KanjiVgGlyph.coordinateSize,
    );
    setState(() => _comparison = cmp);
  }

  Future<void> _rate(FsrsRating rating) async {
    final item = _currentItem;
    if (item == null) return;
    // Append-only SQLite persistence happens immediately so exiting mid-session loses nothing.
    await widget.controller.recordReview(itemId: item.id, rating: rating);
    if (!mounted) return;

    if (_index + 1 < _queue.length) {
      setState(() => _index += 1);
      await _loadCurrent();
      return;
    }

    setState(() => _sessionComplete = true);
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

    final item = _currentItem!;
    final refStrokes = _glyph?.strokes ?? const <StrokePolyline>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          c.t('review.progress', <String, Object>{
            'done': _index + 1,
            'total': _queue.length,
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
                        onPressed: () =>
                            setState(() => _strokes = <List<StrokePoint>>[]),
                        child: Text(c.t('study.clear_canvas')),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: _strokes.isEmpty ? null : _compare,
                          child: Text(c.t('study.check_drawing')),
                        ),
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
