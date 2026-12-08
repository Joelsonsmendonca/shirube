import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Canonical point in KanjiVG 0..109 coordinate space (or raw canvas pixels before normalization).
@immutable
class StrokePoint {
  const StrokePoint(this.x, this.y, {this.pressure = 0.5});

  factory StrokePoint.withPressure(double x, double y, double rawPressure) {
    final normalized =
        rawPressure.isFinite ? rawPressure.clamp(0.0, 1.0).toDouble() : 0.5;
    return StrokePoint(x, y, pressure: normalized);
  }

  final double x;
  final double y;

  /// Normalized stylus pressure in 0.0..1.0; defaults to 0.5 for touch/mouse.
  final double pressure;

  double distanceTo(StrokePoint other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  @override
  bool operator ==(Object other) =>
      other is StrokePoint &&
      x == other.x &&
      y == other.y &&
      pressure == other.pressure;

  @override
  int get hashCode => Object.hash(x, y, pressure);

  @override
  String toString() => 'StrokePoint($x, $y)';
}

@immutable
class StrokePolyline {
  StrokePolyline(Iterable<StrokePoint> points)
      : points = List<StrokePoint>.unmodifiable(points);

  final List<StrokePoint> points;

  double get totalLength {
    if (points.length < 2) return 0.0;
    var length = 0.0;
    for (var i = 1; i < points.length; i++) {
      length += points[i - 1].distanceTo(points[i]);
    }
    return length;
  }

  /// Resamples the polyline into [sampleCount] equidistant points for stable comparison.
  StrokePolyline resample(int sampleCount) {
    if (points.length < 2 || sampleCount < 2) {
      return this;
    }
    final length = totalLength;
    if (length <= 1e-6) {
      return StrokePolyline(
          List<StrokePoint>.filled(sampleCount, points.first));
    }

    final step = length / (sampleCount - 1);
    final resampled = <StrokePoint>[points.first];
    var accumulated = 0.0;
    var prev = points.first;

    for (var i = 1; i < points.length; i++) {
      final curr = points[i];
      var segLen = prev.distanceTo(curr);
      while (accumulated + segLen >= step && resampled.length < sampleCount) {
        final t = segLen <= 1e-9 ? 0.0 : (step - accumulated) / segLen;
        final interpolated = StrokePoint(
          prev.x + t * (curr.x - prev.x),
          prev.y + t * (curr.y - prev.y),
        );
        resampled.add(interpolated);
        prev = interpolated;
        segLen = prev.distanceTo(curr);
        accumulated = 0.0;
      }
      accumulated += segLen;
      prev = curr;
    }

    while (resampled.length < sampleCount) {
      resampled.add(points.last);
    }
    return StrokePolyline(resampled);
  }
}

@immutable
class KanjiVgGlyph {
  KanjiVgGlyph({
    required List<StrokePolyline> strokes,
    required List<String> rawPaths,
  })  : strokes = List<StrokePolyline>.unmodifiable(strokes),
        rawPaths = List<String>.unmodifiable(rawPaths);

  static const double coordinateSize = 109.0;

  final List<StrokePolyline> strokes;
  final List<String> rawPaths;

  /// How much of the box the big kana of a yoon takes, and the small one.
  /// KanjiVG draws a small ゃ almost as large as や, so it is shrunk further
  /// here: the size difference is what tells きゃ from きや.
  static const double _bigScale = 0.62;
  static const double _smallScale = 0.46;

  /// A yoon such as きゃ, drawn as [big] on the left and [small] on the right,
  /// sitting on the same baseline, in the order a learner writes them.
  static KanjiVgGlyph sideBySide(KanjiVgGlyph big, KanjiVgGlyph small) {
    const bigSize = coordinateSize * _bigScale;
    const smallSize = coordinateSize * _smallScale;
    const top = (coordinateSize - bigSize) / 2;
    Iterable<StrokePolyline> placed(
            KanjiVgGlyph g, double scale, double dx, double dy) =>
        g.strokes.map((s) => StrokePolyline(s.points
            .map((p) => StrokePoint(dx + p.x * scale, dy + p.y * scale))));
    return KanjiVgGlyph(
      strokes: <StrokePolyline>[
        ...placed(big, _bigScale, 0, top),
        ...placed(small, _smallScale, coordinateSize - smallSize,
            top + bigSize - smallSize),
      ],
      // The SVG paths are only kept for single glyphs; nothing draws a pair
      // from them.
      rawPaths: const <String>[],
    );
  }
}
