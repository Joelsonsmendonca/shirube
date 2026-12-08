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
          painter: _KanjiVgGlyphPainter(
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

class _KanjiVgGlyphPainter extends CustomPainter {
  const _KanjiVgGlyphPainter({
    required this.strokes,
    required this.progress,
    required this.color,
    required this.guideColor,
    required this.tipColor,
    required this.strokeWidthFactor,
    required this.showStrokeOrder,
  });

  final List<StrokePolyline> strokes;
  final double progress;
  final Color color;
  final Color guideColor;
  final Color tipColor;
  final double strokeWidthFactor;
  final bool showStrokeOrder;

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
      if (showStrokeOrder) {
        _paintStrokeOrderMarkers(canvas, scale, side);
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
    // Hold briefly at the end of each stroke (last 16% of its slot) so the eye
    // clearly sees where one stroke finishes before the next begins.
    final rawLocalT = (scaledProgress - activeIndex).clamp(0.0, 1.0);
    final localT = (rawLocalT / 0.84).clamp(0.0, 1.0);

    final priorPaint = Paint()
      ..color = color.withValues(alpha: 0.68)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = baseWidth;

    for (var i = 0; i < activeIndex; i++) {
      _paintPolyline(canvas, strokes[i].points, scale, priorPaint);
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
        baseWidth * 0.56,
        Paint()..color = tipColor.withValues(alpha: 0.9),
      );
    }
    if (showStrokeOrder) {
      _paintStrokeOrderMarkers(canvas, scale, side, maxIndex: activeIndex);
    }
  }

  void _paintStrokeOrderMarkers(
    Canvas canvas,
    double scale,
    double side, {
    int? maxIndex,
  }) {
    final limit = maxIndex == null
        ? strokes.length
        : math.min(maxIndex + 1, strokes.length);
    final badgeRadius = (side / 152) * 4.6;
    final arrowPaint = Paint()
      ..color = tipColor.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = (side / 152) * 1.3;

    for (var i = 0; i < limit; i++) {
      final pts = strokes[i].points;
      if (pts.isEmpty) continue;
      final start = Offset(pts.first.x * scale, pts.first.y * scale);

      StrokePoint? aim;
      for (var j = 1; j < pts.length; j++) {
        if (pts.first.distanceTo(pts[j]) >= 6.0) {
          aim = pts[j];
          break;
        }
      }
      aim ??= pts.length > 1 ? pts.last : null;

      var ux = 1.0;
      var uy = 0.0;
      var hasDir = false;
      if (aim != null) {
        final dx = (aim.x - pts.first.x) * scale;
        final dy = (aim.y - pts.first.y) * scale;
        final len = math.sqrt(dx * dx + dy * dy);
        if (len > 1.0) {
          ux = dx / len;
          uy = dy / len;
          hasDir = true;
        }
      }

      // Offset the compact number badge slightly behind the stroke start so it
      // never covers the stroke ink or where curves cross/finish (e.g. あ #3).
      final margin = badgeRadius + 2.0;
      final badgeCenter = Offset(
        (start.dx - ux * (badgeRadius * 1.45)).clamp(margin, side - margin),
        (start.dy - uy * (badgeRadius * 1.45)).clamp(margin, side - margin),
      );

      canvas.drawCircle(
        start,
        (side / 152) * 2.0,
        Paint()..color = tipColor.withValues(alpha: 0.85),
      );
      if (hasDir) {
        final shaftStart = Offset(
          start.dx + ux * ((side / 152) * 3.0),
          start.dy + uy * ((side / 152) * 3.0),
        );
        final arrowLen = (side / 152) * 8.0;
        final tip = Offset(
          shaftStart.dx + ux * arrowLen,
          shaftStart.dy + uy * arrowLen,
        );
        canvas.drawLine(shaftStart, tip, arrowPaint);

        final headLen = (side / 152) * 3.2;
        final angle = math.atan2(uy, ux);
        const spread = 0.6;
        canvas.drawLine(
          tip,
          Offset(
            tip.dx - headLen * math.cos(angle - spread),
            tip.dy - headLen * math.sin(angle - spread),
          ),
          arrowPaint,
        );
        canvas.drawLine(
          tip,
          Offset(
            tip.dx - headLen * math.cos(angle + spread),
            tip.dy - headLen * math.sin(angle + spread),
          ),
          arrowPaint,
        );
      }

      canvas.drawCircle(
        badgeCenter,
        badgeRadius,
        Paint()..color = tipColor.withValues(alpha: 0.92),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: const Color(0xFFFDFBF6),
            fontSize: badgeRadius * 1.3,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          badgeCenter.dx - tp.width / 2,
          badgeCenter.dy - tp.height / 2,
        ),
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
      oldDelegate.tipColor != tipColor ||
      oldDelegate.showStrokeOrder != showStrokeOrder;
}
