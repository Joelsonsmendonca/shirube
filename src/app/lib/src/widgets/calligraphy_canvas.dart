import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';

/// Square 1:1 calligraphy canvas storing all ink in canonical 0..109 KanjiVG coordinates
/// so rotation, split-screen, window resize, and theme changes never erase or warp strokes.
class CalligraphyCanvas extends StatefulWidget {
  const CalligraphyCanvas({
    super.key,
    required this.strokesNormalized,
    required this.onStrokeCompleted,
    required this.stylusOnly,
    required this.onStylusDetected,
    this.referenceStrokes = const <StrokePolyline>[],
    this.activeGuideStrokeIndex,
    this.showAllGuides = false,
    this.showGhostHint = false,
    this.showOverlayComparison = false,
    this.onDrawingChanged,
    this.sheetCell = false,
  });

  final List<List<StrokePoint>> strokesNormalized;
  final ValueChanged<List<StrokePoint>> onStrokeCompleted;
  final bool stylusOnly;
  final VoidCallback onStylusDetected;
  final List<StrokePolyline> referenceStrokes;
  final int? activeGuideStrokeIndex;
  final bool showAllGuides;
  final bool showGhostHint;
  final bool showOverlayComparison;
  final ValueChanged<bool>? onDrawingChanged;

  /// Borderless Japanese practice-sheet cell styling (no rounded card frame).
  final bool sheetCell;

  @override
  State<CalligraphyCanvas> createState() => _CalligraphyCanvasState();
}

class _CalligraphyCanvasState extends State<CalligraphyCanvas> {
  List<StrokePoint> _activeStroke = <StrokePoint>[];
  int? _activePointerId;

  bool _acceptsDevice(PointerDeviceKind kind) {
    if (kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus) {
      return true;
    }
    if (widget.stylusOnly) {
      return false;
    }
    return kind == PointerDeviceKind.touch ||
        kind == PointerDeviceKind.mouse ||
        kind == PointerDeviceKind.trackpad;
  }

  double _normalizedPressure(PointerEvent event) {
    final isStylus = event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus;
    if (!isStylus) return 0.5;
    final range = event.pressureMax - event.pressureMin;
    if (!range.isFinite || range <= 0) {
      return event.pressure.isFinite && event.pressure > 0
          ? event.pressure.clamp(0.0, 1.0).toDouble()
          : 0.5;
    }
    return ((event.pressure - event.pressureMin) / range)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  StrokePoint _toNormalized(Offset local, double size, double pressure) {
    if (size <= 0) return const StrokePoint(0, 0);
    final scale = KanjiVgGlyph.coordinateSize / size;
    final x = (local.dx * scale).clamp(0.0, KanjiVgGlyph.coordinateSize);
    final y = (local.dy * scale).clamp(0.0, KanjiVgGlyph.coordinateSize);
    return StrokePoint.withPressure(x, y, pressure);
  }

  void _handleDown(PointerDownEvent event, double size) {
    if (event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus) {
      if (!widget.stylusOnly) {
        widget.onStylusDetected();
      }
    }
    if (!_acceptsDevice(event.kind)) return;
    if (_activePointerId != null) return;

    _activePointerId = event.pointer;
    widget.onDrawingChanged?.call(true);
    setState(() {
      _activeStroke = <StrokePoint>[
        _toNormalized(event.localPosition, size, _normalizedPressure(event)),
      ];
    });
  }

  void _handleMove(PointerMoveEvent event, double size) {
    if (event.pointer != _activePointerId) return;
    final nextPoint =
        _toNormalized(event.localPosition, size, _normalizedPressure(event));
    if (_activeStroke.isNotEmpty &&
        _activeStroke.last.distanceTo(nextPoint) < 0.35) {
      return;
    }
    setState(() {
      _activeStroke = <StrokePoint>[..._activeStroke, nextPoint];
    });
  }

  void _handleUpOrCancel(PointerEvent event) {
    if (event.pointer != _activePointerId) return;
    final finished = List<StrokePoint>.unmodifiable(_activeStroke);
    _activePointerId = null;
    widget.onDrawingChanged?.call(false);
    setState(() {
      _activeStroke = <StrokePoint>[];
    });
    if (finished.length >= 2) {
      widget.onStrokeCompleted(finished);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = math.min(constraints.maxWidth, constraints.maxHeight);
          final radius = widget.sheetCell ? 0.0 : 14.0;
          return ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.sheetCell
                    ? palette.canvasBackground
                    : palette.sheetSurface,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: palette.hairline,
                  width: widget.sheetCell ? 0.6 : 1.0,
                ),
              ),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _handleDown(e, size),
                onPointerMove: (e) => _handleMove(e, size),
                onPointerUp: _handleUpOrCancel,
                onPointerCancel: _handleUpOrCancel,
                child: CustomPaint(
                  size: Size.square(size),
                  painter: _CalligraphyPainter(
                    palette: palette,
                    completedStrokes: widget.strokesNormalized,
                    activeStroke: _activeStroke,
                    referenceStrokes: widget.referenceStrokes,
                    activeGuideStrokeIndex: widget.activeGuideStrokeIndex,
                    showAllGuides: widget.showAllGuides,
                    showGhostHint: widget.showGhostHint,
                    showOverlayComparison: widget.showOverlayComparison,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CalligraphyPainter extends CustomPainter {
  const _CalligraphyPainter({
    required this.palette,
    required this.completedStrokes,
    required this.activeStroke,
    required this.referenceStrokes,
    required this.activeGuideStrokeIndex,
    required this.showAllGuides,
    required this.showGhostHint,
    required this.showOverlayComparison,
  });

  final ShirubePalette palette;
  final List<List<StrokePoint>> completedStrokes;
  final List<StrokePoint> activeStroke;
  final List<StrokePolyline> referenceStrokes;
  final int? activeGuideStrokeIndex;
  final bool showAllGuides;
  final bool showGhostHint;
  final bool showOverlayComparison;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final scale = side / KanjiVgGlyph.coordinateSize;

    _paintPracticeGrid(canvas, side);

    if (showAllGuides || showGhostHint || showOverlayComparison) {
      for (var i = 0; i < referenceStrokes.length; i++) {
        final isActive = activeGuideStrokeIndex == i;
        final guideColor = showOverlayComparison
            ? palette.strokeOverlayMatch.withValues(alpha: 0.78)
            : showGhostHint
                ? palette.strokeGuide.withValues(alpha: 0.65)
                : isActive
                    ? palette.accentIndigo.withValues(alpha: 0.82)
                    : palette.strokeGuide.withValues(alpha: 0.58);

        _paintPolyline(
          canvas,
          referenceStrokes[i].points,
          scale,
          Paint()
            ..color = guideColor
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = (isActive ? 5.2 : 4.2) * (side / 260),
        );
      }

      if (showAllGuides &&
          activeGuideStrokeIndex != null &&
          activeGuideStrokeIndex! >= 0 &&
          activeGuideStrokeIndex! < referenceStrokes.length) {
        _paintStartSeal(
            canvas, referenceStrokes[activeGuideStrokeIndex!], scale, side);
      }
    }

    final baseWidth = 6.4 * (side / 260);
    final inkPaint = Paint()
      ..color = palette.strokeUser
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = baseWidth;

    for (final stroke in completedStrokes) {
      _paintInkStroke(canvas, stroke, scale, inkPaint, baseWidth);
    }
    if (activeStroke.length >= 2) {
      _paintInkStroke(canvas, activeStroke, scale, inkPaint, baseWidth);
    }
  }

  void _paintPracticeGrid(Canvas canvas, double side) {
    final gridPaint = Paint()
      ..color = palette.guideLine
      ..strokeWidth = 1.0;

    final half = side / 2;
    const dash = 6.0;
    const gap = 6.0;
    for (var pos = 12.0; pos < side - 12.0; pos += dash + gap) {
      final end = math.min(pos + dash, side - 12.0);
      canvas.drawLine(Offset(half, pos), Offset(half, end), gridPaint);
      canvas.drawLine(Offset(pos, half), Offset(end, half), gridPaint);
    }
  }

  void _paintStartSeal(
      Canvas canvas, StrokePolyline stroke, double scale, double side) {
    if (stroke.points.isEmpty) return;
    final start =
        Offset(stroke.points.first.x * scale, stroke.points.first.y * scale);
    final radius = 5.5 * (side / 260);
    canvas.drawCircle(
      start,
      radius * 1.6,
      Paint()..color = palette.hankoSeal.withValues(alpha: 0.22),
    );
    canvas.drawCircle(start, radius, Paint()..color = palette.hankoSeal);

    // Paint a short directional arrow along the initial stroke tangent so
    // learners immediately see which way to pull short/ambiguous strokes.
    StrokePoint? aim;
    for (var i = 1; i < stroke.points.length; i++) {
      if (stroke.points.first.distanceTo(stroke.points[i]) >= 5.0) {
        aim = stroke.points[i];
        break;
      }
    }
    aim ??= stroke.points.length > 1 ? stroke.points.last : null;
    if (aim == null) return;

    final dx = (aim.x - stroke.points.first.x) * scale;
    final dy = (aim.y - stroke.points.first.y) * scale;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1.0) return;

    final ux = dx / len;
    final uy = dy / len;
    final shaftStart =
        Offset(start.dx + ux * (radius * 1.5), start.dy + uy * (radius * 1.5));
    final arrowLen = 15.0 * (side / 260);
    final tip =
        Offset(shaftStart.dx + ux * arrowLen, shaftStart.dy + uy * arrowLen);

    final arrowPaint = Paint()
      ..color = palette.hankoSeal
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.4 * (side / 260);

    canvas.drawLine(shaftStart, tip, arrowPaint);

    final headLen = 5.5 * (side / 260);
    final angle = math.atan2(uy, ux);
    const spread = 0.58;
    final leftWing = Offset(
      tip.dx - headLen * math.cos(angle - spread),
      tip.dy - headLen * math.sin(angle - spread),
    );
    final rightWing = Offset(
      tip.dx - headLen * math.cos(angle + spread),
      tip.dy - headLen * math.sin(angle + spread),
    );
    canvas.drawLine(tip, leftWing, arrowPaint);
    canvas.drawLine(tip, rightWing, arrowPaint);
  }

  void _paintInkStroke(
    Canvas canvas,
    List<StrokePoint> pts,
    double scale,
    Paint basePaint,
    double baseWidth,
  ) {
    if (pts.length < 2) return;
    final hasPressureVariation =
        pts.any((p) => (p.pressure - 0.5).abs() > 0.04);
    if (!hasPressureVariation) {
      _paintPolyline(canvas, pts, scale, basePaint);
      return;
    }
    final segPaint = Paint()
      ..color = basePaint.color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final avgPressure = (a.pressure + b.pressure) * 0.5;
      segPaint.strokeWidth = baseWidth * (0.55 + avgPressure * 0.9);
      canvas.drawLine(
        Offset(a.x * scale, a.y * scale),
        Offset(b.x * scale, b.y * scale),
        segPaint,
      );
    }
  }

  void _paintPolyline(
      Canvas canvas, List<StrokePoint> pts, double scale, Paint paint) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.x * scale, pts.first.y * scale);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].x * scale, pts[i].y * scale);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CalligraphyPainter oldDelegate) => true;
}
