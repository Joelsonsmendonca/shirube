import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';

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
  });

  final KanjiVgGlyph? glyph;
  final String fallbackSymbol;
  final double size;
  final bool animate;
  final int replayToken;
  final Color? strokeColor;
  final double strokeWidthFactor;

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
    final perStrokeMs = strokes.length > 6 ? 320 : 440;
    final totalMs = (strokes.length * perStrokeMs).clamp(480, 4200);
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
          painter: _KanjiVgGlyphPainter(
            strokes: glyph.strokes,
            progress: _controller.value,
            color: widget.strokeColor ?? palette.inkPrimary,
            guideColor: palette.strokeGuide.withValues(alpha: 0.24),
            tipColor: palette.hankoSeal,
            strokeWidthFactor: widget.strokeWidthFactor,
          ),
        ),
      ),
    );
  }
}

class _KanjiVgGlyphPainter extends CustomPainter {
  const _KanjiVgGlyphPainter({
    required this.strokes,
    required this.progress,
    required this.color,
    required this.guideColor,
    required this.tipColor,
    required this.strokeWidthFactor,
  });

  final List<StrokePolyline> strokes;
  final double progress;
  final Color color;
  final Color guideColor;
  final Color tipColor;
  final double strokeWidthFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final scale = side / KanjiVgGlyph.coordinateSize;
    final baseWidth = 5.4 * (side / 152) * strokeWidthFactor;

    final inkPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = baseWidth;

    if (progress >= 0.999) {
      for (final stroke in strokes) {
        _paintPolyline(canvas, stroke.points, scale, inkPaint);
      }
      return;
    }

    // Show faint silhouette beneath the animating stroke so the overall shape
    // stays legible from frame 0 without jarring pop-in.
    final faintPaint = Paint()
      ..color = guideColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = baseWidth * 0.85;
    for (final stroke in strokes) {
      _paintPolyline(canvas, stroke.points, scale, faintPaint);
    }

    final scaledProgress = progress * strokes.length;
    final activeIndex = scaledProgress.floor().clamp(0, strokes.length - 1);
    final localT = (scaledProgress - activeIndex).clamp(0.0, 1.0);

    for (var i = 0; i < activeIndex; i++) {
      _paintPolyline(canvas, strokes[i].points, scale, inkPaint);
    }

    final activePoints = _slicePolyline(strokes[activeIndex].points, localT);
    if (activePoints.length >= 2) {
      _paintPolyline(canvas, activePoints, scale, inkPaint);
    }
    if (activePoints.isNotEmpty) {
      final tip = Offset(
        activePoints.last.x * scale,
        activePoints.last.y * scale,
      );
      canvas.drawCircle(
        tip,
        baseWidth * 0.62,
        Paint()..color = tipColor.withValues(alpha: 0.85),
      );
    }
  }

  static List<StrokePoint> _slicePolyline(
    List<StrokePoint> pts,
    double fraction,
  ) {
    if (pts.isEmpty || fraction <= 0) return const <StrokePoint>[];
    if (pts.length == 1 || fraction >= 1.0) return pts;

    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += pts[i - 1].distanceTo(pts[i]);
    }
    if (total <= 1e-6) return <StrokePoint>[pts.first];

    final target = total * fraction;
    final out = <StrokePoint>[pts.first];
    var walked = 0.0;
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final seg = a.distanceTo(b);
      if (walked + seg >= target) {
        final t = seg <= 1e-6 ? 0.0 : (target - walked) / seg;
        out.add(StrokePoint(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t));
        break;
      }
      out.add(b);
      walked += seg;
    }
    return out;
  }

  static void _paintPolyline(
    Canvas canvas,
    List<StrokePoint> pts,
    double scale,
    Paint paint,
  ) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.x * scale, pts.first.y * scale);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].x * scale, pts[i].y * scale);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _KanjiVgGlyphPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokes != strokes ||
      oldDelegate.color != color ||
      oldDelegate.guideColor != guideColor ||
      oldDelegate.tipColor != tipColor;
}
