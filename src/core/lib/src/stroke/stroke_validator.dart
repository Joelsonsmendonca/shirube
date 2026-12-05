import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'point.dart';

enum GuidedStrokeStatus {
  ignored,
  accepted,
  wrongStart,
  wrongDirection,
  offPath,
}

@immutable
class GuidedStrokeResult {
  const GuidedStrokeResult({
    required this.status,
    required this.meanDeviationRatio,
    required this.directionCosine,
  });

  final GuidedStrokeStatus status;

  /// Mean point-to-point error divided by the canonical 109-unit canvas size.
  final double meanDeviationRatio;
  final double directionCosine;
}

@immutable
class FreehandComparison {
  FreehandComparison({
    required List<StrokePolyline> normalizedDrawnStrokes,
    required this.strokeCountMatched,
    required this.overallSimilarity,
  }) : normalizedDrawnStrokes =
            List<StrokePolyline>.unmodifiable(normalizedDrawnStrokes);

  final List<StrokePolyline> normalizedDrawnStrokes;
  final bool strokeCountMatched;

  /// Calm 0..1 similarity score for non-punitive self-assessment overlay.
  final double overallSimilarity;
}

/// Normalizes canvas coordinates to 0..109 KanjiVG space and validates guided/freehand strokes.
class StrokeValidator {
  const StrokeValidator({
    this.guidedToleranceRatio = 0.18,
    this.startToleranceRatio = 0.24,
    this.minStrokeLengthNormalized = 3.0,
    this.resampleCount = 24,
  });

  final double guidedToleranceRatio;
  final double startToleranceRatio;
  final double minStrokeLengthNormalized;
  final int resampleCount;

  /// Converts screen/canvas points into canonical 0..109 KanjiVG coordinates.
  StrokePolyline normalizeToKanjiVg(
    List<StrokePoint> rawPoints, {
    required double canvasSize,
  }) {
    if (canvasSize <= 0 || !canvasSize.isFinite || rawPoints.isEmpty) {
      return StrokePolyline(const <StrokePoint>[]);
    }
    final scale = KanjiVgGlyph.coordinateSize / canvasSize;
    final clean = <StrokePoint>[];
    for (final p in rawPoints) {
      if (p.x.isFinite && p.y.isFinite) {
        clean.add(StrokePoint(p.x * scale, p.y * scale));
      }
    }
    return StrokePolyline(clean);
  }

  GuidedStrokeResult validateGuided({
    required List<StrokePoint> drawnPoints,
    required StrokePolyline reference,
    required double canvasSize,
  }) {
    final normalized = normalizeToKanjiVg(drawnPoints, canvasSize: canvasSize);
    if (normalized.points.length < 2 ||
        normalized.totalLength < minStrokeLengthNormalized) {
      return const GuidedStrokeResult(
        status: GuidedStrokeStatus.ignored,
        meanDeviationRatio: 0.0,
        directionCosine: 1.0,
      );
    }

    final drawnResampled = normalized.resample(resampleCount);
    final refResampled = reference.resample(resampleCount);

    final directionCos = _directionCosine(drawnResampled, refResampled);
    final forwardError = _meanDeviationRatio(drawnResampled, refResampled);
    final reverseError = _meanDeviationRatio(
      StrokePolyline(drawnResampled.points.reversed),
      refResampled,
    );

    if (directionCos < 0.0 && reverseError < forwardError) {
      return GuidedStrokeResult(
        status: GuidedStrokeStatus.wrongDirection,
        meanDeviationRatio: forwardError,
        directionCosine: directionCos,
      );
    }

    final startDistanceRatio =
        drawnResampled.points.first.distanceTo(refResampled.points.first) /
            KanjiVgGlyph.coordinateSize;

    if (forwardError > guidedToleranceRatio) {
      return GuidedStrokeResult(
        status: GuidedStrokeStatus.offPath,
        meanDeviationRatio: forwardError,
        directionCosine: directionCos,
      );
    }

    if (startDistanceRatio > startToleranceRatio) {
      return GuidedStrokeResult(
        status: GuidedStrokeStatus.wrongStart,
        meanDeviationRatio: forwardError,
        directionCosine: directionCos,
      );
    }

    return GuidedStrokeResult(
      status: GuidedStrokeStatus.accepted,
      meanDeviationRatio: forwardError,
      directionCosine: directionCos,
    );
  }

  /// Non-punitive comparison for Step 3 freehand recall before self-rating.
  FreehandComparison compareFreehand({
    required List<List<StrokePoint>> drawnStrokes,
    required List<StrokePolyline> referenceStrokes,
    required double canvasSize,
  }) {
    final normalized = <StrokePolyline>[];
    for (final raw in drawnStrokes) {
      final poly = normalizeToKanjiVg(raw, canvasSize: canvasSize);
      if (poly.points.length >= 2 &&
          poly.totalLength >= minStrokeLengthNormalized) {
        normalized.add(poly);
      }
    }

    final countMatched = normalized.length == referenceStrokes.length;
    if (normalized.isEmpty || referenceStrokes.isEmpty) {
      return FreehandComparison(
        normalizedDrawnStrokes: normalized,
        strokeCountMatched: countMatched,
        overallSimilarity: 0.0,
      );
    }

    final pairCount = math.min(normalized.length, referenceStrokes.length);
    var totalSim = 0.0;
    for (var i = 0; i < pairCount; i++) {
      final dev = _meanDeviationRatio(
        normalized[i].resample(resampleCount),
        referenceStrokes[i].resample(resampleCount),
      );
      totalSim += (1.0 - dev * 2.0).clamp(0.0, 1.0);
    }

    final maxCount = math.max(normalized.length, referenceStrokes.length);
    final similarity = (totalSim / maxCount).clamp(0.0, 1.0);

    return FreehandComparison(
      normalizedDrawnStrokes: normalized,
      strokeCountMatched: countMatched,
      overallSimilarity: similarity,
    );
  }

  double _meanDeviationRatio(StrokePolyline a, StrokePolyline b) {
    final n = math.min(a.points.length, b.points.length);
    if (n == 0) return 1.0;
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      sum += a.points[i].distanceTo(b.points[i]);
    }
    return (sum / n) / KanjiVgGlyph.coordinateSize;
  }

  double _directionCosine(StrokePolyline drawn, StrokePolyline ref) {
    final dx1 = drawn.points.last.x - drawn.points.first.x;
    final dy1 = drawn.points.last.y - drawn.points.first.y;
    final dx2 = ref.points.last.x - ref.points.first.x;
    final dy2 = ref.points.last.y - ref.points.first.y;

    final mag1 = math.sqrt(dx1 * dx1 + dy1 * dy1);
    final mag2 = math.sqrt(dx2 * dx2 + dy2 * dy2);
    // Closed loops have near-zero start-to-end vector; do not flag as reversed.
    if (mag1 < 1e-3 || mag2 < 1e-3) {
      return 1.0;
    }
    return ((dx1 * dx2 + dy1 * dy2) / (mag1 * mag2)).clamp(-1.0, 1.0);
  }
}
