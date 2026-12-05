import 'package:xml/xml.dart';

import '../errors/domain_error.dart';
import 'point.dart';

/// Parses KanjiVG SVG files into ordered 0..109 stroke polylines.
class KanjiVgParser {
  static const int _curveSubdivisions = 12;

  static final RegExp _tokenPattern = RegExp(
    r'([MmLlHhVvCcSsQqTtZz])|([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)',
  );

  static KanjiVgGlyph parseSvg(String svgContent) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(svgContent);
    } on XmlException {
      throw const DomainError('KANJIVG_INVALID_SVG');
    }

    final pathElements = document.findAllElements('path').toList();
    if (pathElements.isEmpty) {
      throw const DomainError('KANJIVG_NO_STROKES');
    }

    final rawPaths = <String>[];
    final strokes = <StrokePolyline>[];

    for (final element in pathElements) {
      final d = element.getAttribute('d');
      if (d == null || d.trim().isEmpty) {
        continue;
      }
      final polyline = parsePathData(d);
      if (polyline.points.length >= 2) {
        rawPaths.add(d.trim());
        strokes.add(polyline);
      }
    }

    if (strokes.isEmpty) {
      throw const DomainError('KANJIVG_NO_STROKES');
    }

    return KanjiVgGlyph(strokes: strokes, rawPaths: rawPaths);
  }

  static StrokePolyline parsePathData(String d) {
    final tokens = _tokenPattern.allMatches(d).map((m) => m.group(0)!).toList();
    final points = <StrokePoint>[];

    var index = 0;
    var command = '';
    var curX = 0.0;
    var curY = 0.0;
    var startX = 0.0;
    var startY = 0.0;
    var lastCtrlX = 0.0;
    var lastCtrlY = 0.0;
    var lastCmd = '';

    double readNumber() {
      if (index >= tokens.length) {
        throw const DomainError('KANJIVG_INVALID_PATH');
      }
      final parsed = double.tryParse(tokens[index]);
      if (parsed == null || !parsed.isFinite) {
        throw const DomainError('KANJIVG_INVALID_PATH');
      }
      index += 1;
      return parsed;
    }

    bool isCommand(String token) =>
        token.length == 1 && RegExp(r'[MmLlHhVvCcSsQqTtZz]').hasMatch(token);

    while (index < tokens.length) {
      if (isCommand(tokens[index])) {
        command = tokens[index];
        index += 1;
      } else if (command.isEmpty) {
        throw const DomainError('KANJIVG_INVALID_PATH');
      }

      switch (command) {
        case 'M':
        case 'm':
          final x = readNumber();
          final y = readNumber();
          curX = command == 'm' ? curX + x : x;
          curY = command == 'm' ? curY + y : y;
          startX = curX;
          startY = curY;
          points.add(StrokePoint(curX, curY));
          // Subsequent coordinate pairs after M/m are implicit L/l per SVG spec.
          command = command == 'm' ? 'l' : 'L';
          lastCmd = 'M';
        case 'L':
        case 'l':
          final x = readNumber();
          final y = readNumber();
          curX = command == 'l' ? curX + x : x;
          curY = command == 'l' ? curY + y : y;
          points.add(StrokePoint(curX, curY));
          lastCmd = 'L';
        case 'H':
        case 'h':
          final x = readNumber();
          curX = command == 'h' ? curX + x : x;
          points.add(StrokePoint(curX, curY));
          lastCmd = 'H';
        case 'V':
        case 'v':
          final y = readNumber();
          curY = command == 'v' ? curY + y : y;
          points.add(StrokePoint(curX, curY));
          lastCmd = 'V';
        case 'C':
        case 'c':
          final rel = command == 'c';
          final x1 = rel ? curX + readNumber() : readNumber();
          final y1 = rel ? curY + readNumber() : readNumber();
          final x2 = rel ? curX + readNumber() : readNumber();
          final y2 = rel ? curY + readNumber() : readNumber();
          final x = rel ? curX + readNumber() : readNumber();
          final y = rel ? curY + readNumber() : readNumber();
          _sampleCubic(points, curX, curY, x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          lastCmd = 'C';
        case 'S':
        case 's':
          final rel = command == 's';
          final x1 =
              (lastCmd == 'C' || lastCmd == 'S') ? 2 * curX - lastCtrlX : curX;
          final y1 =
              (lastCmd == 'C' || lastCmd == 'S') ? 2 * curY - lastCtrlY : curY;
          final x2 = rel ? curX + readNumber() : readNumber();
          final y2 = rel ? curY + readNumber() : readNumber();
          final x = rel ? curX + readNumber() : readNumber();
          final y = rel ? curY + readNumber() : readNumber();
          _sampleCubic(points, curX, curY, x1, y1, x2, y2, x, y);
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          lastCmd = 'S';
        case 'Q':
        case 'q':
          final rel = command == 'q';
          final x1 = rel ? curX + readNumber() : readNumber();
          final y1 = rel ? curY + readNumber() : readNumber();
          final x = rel ? curX + readNumber() : readNumber();
          final y = rel ? curY + readNumber() : readNumber();
          _sampleQuadratic(points, curX, curY, x1, y1, x, y);
          lastCtrlX = x1;
          lastCtrlY = y1;
          curX = x;
          curY = y;
          lastCmd = 'Q';
        case 'T':
        case 't':
          final rel = command == 't';
          final x1 =
              (lastCmd == 'Q' || lastCmd == 'T') ? 2 * curX - lastCtrlX : curX;
          final y1 =
              (lastCmd == 'Q' || lastCmd == 'T') ? 2 * curY - lastCtrlY : curY;
          final x = rel ? curX + readNumber() : readNumber();
          final y = rel ? curY + readNumber() : readNumber();
          _sampleQuadratic(points, curX, curY, x1, y1, x, y);
          lastCtrlX = x1;
          lastCtrlY = y1;
          curX = x;
          curY = y;
          lastCmd = 'T';
        case 'Z':
        case 'z':
          curX = startX;
          curY = startY;
          points.add(StrokePoint(curX, curY));
          lastCmd = 'Z';
        default:
          throw const DomainError('KANJIVG_INVALID_PATH');
      }
    }

    return StrokePolyline(points);
  }

  static void _sampleCubic(
    List<StrokePoint> out,
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) {
    for (var step = 1; step <= _curveSubdivisions; step++) {
      final t = step / _curveSubdivisions;
      final mt = 1.0 - t;
      final x = mt * mt * mt * x0 +
          3 * mt * mt * t * x1 +
          3 * mt * t * t * x2 +
          t * t * t * x3;
      final y = mt * mt * mt * y0 +
          3 * mt * mt * t * y1 +
          3 * mt * t * t * y2 +
          t * t * t * y3;
      out.add(StrokePoint(x, y));
    }
  }

  static void _sampleQuadratic(
    List<StrokePoint> out,
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
  ) {
    for (var step = 1; step <= _curveSubdivisions; step++) {
      final t = step / _curveSubdivisions;
      final mt = 1.0 - t;
      final x = mt * mt * x0 + 2 * mt * t * x1 + t * t * x2;
      final y = mt * mt * y0 + 2 * mt * t * y1 + t * t * y2;
      out.add(StrokePoint(x, y));
    }
  }
}
