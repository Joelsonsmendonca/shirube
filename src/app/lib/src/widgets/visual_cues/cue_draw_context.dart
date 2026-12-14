import 'package:material_ui/material_ui.dart';

import '../../theme/shirube_theme.dart';

class CueDrawContext {
  CueDrawContext({
    required this.canvas,
    required this.s,
    required this.palette,
  })  : indigoStroke = Paint()
          ..color = palette.accentIndigo.withValues(alpha: 0.62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
        indigoFill = Paint()
          ..color = palette.accentIndigo.withValues(alpha: 0.18)
          ..style = PaintingStyle.fill,
        hankoStroke = Paint()
          ..color = palette.hankoSeal.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
        hankoFill = Paint()
          ..color = palette.hankoSeal.withValues(alpha: 0.78)
          ..style = PaintingStyle.fill,
        hankoTint = Paint()
          ..color = palette.hankoSeal.withValues(alpha: 0.18)
          ..style = PaintingStyle.fill,
        goldStroke = Paint()
          ..color = palette.streakGold.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3 * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
        goldFill = Paint()
          ..color = palette.streakGold.withValues(alpha: 0.20)
          ..style = PaintingStyle.fill;

  final Canvas canvas;
  final double s;
  final ShirubePalette palette;
  final Paint indigoStroke;
  final Paint indigoFill;
  final Paint hankoStroke;
  final Paint hankoFill;
  final Paint hankoTint;
  final Paint goldStroke;
  final Paint goldFill;

  Offset pt(double x, double y) => Offset(x * s, y * s);

  void circle(double x, double y, double r, Paint paint) =>
      canvas.drawCircle(pt(x, y), r * s, paint);

  void oval(double cx, double cy, double rx, double ry, Paint paint) =>
      canvas.drawOval(
        Rect.fromCenter(
            center: pt(cx, cy), width: rx * 2 * s, height: ry * 2 * s),
        paint,
      );

  void line(double x1, double y1, double x2, double y2, Paint paint) =>
      canvas.drawLine(pt(x1, y1), pt(x2, y2), paint);

  void quad(double x1, double y1, double cx, double cy, double x2, double y2,
      Paint paint) {
    final p = Path()
      ..moveTo(x1 * s, y1 * s)
      ..quadraticBezierTo(cx * s, cy * s, x2 * s, y2 * s);
    canvas.drawPath(p, paint);
  }

  void wave(double x1, double x2, double y, {double amp = 5, Paint? paint}) {
    final mid = (x1 + x2) / 2;
    final q1 = (x1 + mid) / 2;
    final q2 = (mid + x2) / 2;
    final p = Path()
      ..moveTo(x1 * s, y * s)
      ..quadraticBezierTo(q1 * s, (y - amp) * s, mid * s, y * s)
      ..quadraticBezierTo(q2 * s, (y + amp) * s, x2 * s, y * s);
    canvas.drawPath(p, paint ?? indigoStroke);
  }

  void letter(String text, double x, double y,
      {double size = 18, Color? color}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size * s,
          fontWeight: FontWeight.w700,
          fontStyle: FontStyle.italic,
          color: color ?? palette.hankoSeal.withValues(alpha: 0.85),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pt(x, y));
  }

  void poly(List<(double, double)> pts, Paint paint, {bool close = false}) {
    if (pts.isEmpty) return;
    final p = Path()..moveTo(pts.first.$1 * s, pts.first.$2 * s);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].$1 * s, pts[i].$2 * s);
    }
    if (close) p.close();
    canvas.drawPath(p, paint);
  }

  void soundArcs(double x, double y, {required bool left}) {
    final dir = left ? -1.0 : 1.0;
    for (final r in <double>[7, 13]) {
      final p = Path()
        ..moveTo((x + dir * 2) * s, (y - r * 0.8) * s)
        ..quadraticBezierTo(
          (x + dir * r) * s,
          y * s,
          (x + dir * 2) * s,
          (y + r * 0.8) * s,
        );
      canvas.drawPath(p, hankoStroke);
    }
  }
}
