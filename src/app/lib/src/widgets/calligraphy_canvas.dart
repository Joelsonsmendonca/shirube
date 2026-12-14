import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';
import 'calligraphy_painter.dart';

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
                  painter: CalligraphyPainter(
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
