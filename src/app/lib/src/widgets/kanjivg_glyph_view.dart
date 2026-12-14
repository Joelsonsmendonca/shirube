import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';
import 'kanjivg_glyph_painter.dart';

/// Shared renderer for a [KanjiVgGlyph] in canonical 0..109 coordinates.
/// Plays a calm stroke-order animation by default (respecting reduced-motion
/// preferences) and falls back cleanly to printed text if the SVG failed to load.
class KanjiVgGlyphView extends StatefulWidget {
  const KanjiVgGlyphView({
    super.key,
    required this.glyph,
    required this.fallbackSymbol,
    this.size = 152,
    this.animate = true,
    this.replayToken = 0,
    this.strokeColor,
    this.strokeWidthFactor = 1.0,
    this.showStrokeOrder = false,
  });

  final KanjiVgGlyph? glyph;
  final String fallbackSymbol;
  final double size;
  final bool animate;
  final int replayToken;
  final Color? strokeColor;
  final double strokeWidthFactor;
  final bool showStrokeOrder;

  @override
  State<KanjiVgGlyphView> createState() => _KanjiVgGlyphViewState();
}

class _KanjiVgGlyphViewState extends State<KanjiVgGlyphView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation(restart: _controller.status == AnimationStatus.dismissed);
  }

  @override
  void didUpdateWidget(covariant KanjiVgGlyphView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final glyphChanged = oldWidget.glyph != widget.glyph;
    final replayed = oldWidget.replayToken != widget.replayToken;
    final animateChanged = oldWidget.animate != widget.animate;
    if (glyphChanged || replayed || animateChanged) {
      _syncAnimation(restart: true);
    }
  }

  void _syncAnimation({required bool restart}) {
    final strokes = widget.glyph?.strokes ?? const <StrokePolyline>[];
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    if (!widget.animate || disableAnim || strokes.isEmpty) {
      _controller.stop();
      _controller.value = 1.0;
      return;
    }
    final perStrokeMs = strokes.length > 6 ? 680 : 1050;
    final totalMs = (strokes.length * perStrokeMs).clamp(1100, 9000);
    _controller.duration = Duration(milliseconds: totalMs);
    if (restart) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final glyph = widget.glyph;
    if (glyph == null || glyph.strokes.isEmpty) {
      return SizedBox.square(
        dimension: widget.size,
        child: Center(
          child: Text(
            widget.fallbackSymbol,
            style: TextStyle(
              fontFamily: 'NotoSerifJP',
              fontSize: widget.size * 0.68,
              height: 1.05,
              color: widget.strokeColor ?? palette.inkPrimary,
            ),
          ),
        ),
      );
    }

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: KanjiVgGlyphPainter(
            strokes: glyph.strokes,
            progress: _controller.value,
            color: widget.strokeColor ?? palette.inkPrimary,
            guideColor: palette.strokeGuide.withValues(alpha: 0.24),
            tipColor: palette.hankoSeal,
            strokeWidthFactor: widget.strokeWidthFactor,
            showStrokeOrder: widget.showStrokeOrder,
          ),
        ),
      ),
    );
  }
}
