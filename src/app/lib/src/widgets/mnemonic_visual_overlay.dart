import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';

/// Restrained calligraphic accent cues drawn quietly in canonical 0..109 KanjiVG
/// coordinates around selected Kana in Step 1 so cues align directly with the
/// handwritten strokes the learner is about to trace.
class MnemonicVisualOverlay extends StatelessWidget {
  const MnemonicVisualOverlay({
    super.key,
    required this.symbol,
    this.size = 152,
  });

  final String symbol;
  final double size;

  static bool hasCustomIllustration(String symbol) => const <String>{
        'あ',
        'い',
        'う',
        'お',
        'く',
        'し',
        'つ',
        'の',
        'ふ',
      }.contains(symbol);

  @override
  Widget build(BuildContext context) {
    if (!hasCustomIllustration(symbol)) {
      return const SizedBox.shrink();
    }
    return CustomPaint(
      size: Size.square(size),
      painter: _MnemonicIllustrationPainter(
        symbol: symbol,
        palette: context.palette,
      ),
    );
  }
}

class _MnemonicIllustrationPainter extends CustomPainter {
  const _MnemonicIllustrationPainter({
    required this.symbol,
    required this.palette,
  });

  final String symbol;
  final ShirubePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / KanjiVgGlyph.coordinateSize;
    Offset pt(double x, double y) => Offset(x * s, y * s);

    final waterStroke = Paint()
      ..color = palette.accentIndigo.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * (size.width / 152)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final hankoFill = Paint()
      ..color = palette.hankoSeal.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    final hankoStroke = Paint()
      ..color = palette.hankoSeal.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * (size.width / 152)
      ..strokeCap = StrokeCap.round;

    switch (symbol) {
      case 'あ':
        // Quiet highlight around KanjiVG stroke 3's lowercase "a" loop.
        final aLoop = Path()
          ..moveTo(66 * s, 46 * s)
          ..cubicTo(24 * s, 46 * s, 18 * s, 88 * s, 48 * s, 88 * s)
          ..cubicTo(74 * s, 88 * s, 88 * s, 60 * s, 66 * s, 46 * s);
        canvas.drawPath(aLoop, waterStroke);
        final tp = TextPainter(
          text: TextSpan(
            text: 'a',
            style: TextStyle(
              fontSize: 18 * s,
              fontWeight: FontWeight.w700,
              fontStyle: FontStyle.italic,
              color: palette.hankoSeal.withValues(alpha: 0.72),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pt(84, 78));
      case 'い':
        // Twin vermilion dots crowning KanjiVG stroke starts (21.5, 29.7) & (73, 36.5).
        canvas.drawCircle(pt(22, 20), 4.6 * s, hankoFill);
        canvas.drawCircle(pt(73, 27), 4.6 * s, hankoFill);
        final wave = Path()
          ..moveTo(18 * s, 91 * s)
          ..quadraticBezierTo(54 * s, 82 * s, 90 * s, 91 * s);
        canvas.drawPath(wave, waterStroke);
      case 'う':
        // Subtle vermilion accent above stroke 1 (42, 15.5) + sideways "U" echo.
        canvas.drawCircle(pt(52, 9), 4.4 * s, hankoFill);
        final uCurve = Path()
          ..moveTo(35 * s, 46 * s)
          ..cubicTo(82 * s, 42 * s, 80 * s, 86 * s, 40 * s, 94 * s);
        canvas.drawPath(uCurve, waterStroke);
      case 'お':
        // Minimal red golf ball resting right by stroke 3 (73, 22.1) + "O" base arc.
        canvas.drawCircle(pt(88, 22), 5.2 * s, hankoFill);
        final oArc = Path()
          ..moveTo(26 * s, 88 * s)
          ..quadraticBezierTo(56 * s, 99 * s, 86 * s, 86 * s);
        canvas.drawPath(oArc, waterStroke);
      case 'く':
        // Tiny vermilion sound-dot near the left vertex + sound arc.
        canvas.drawCircle(pt(24, 54), 4.2 * s, hankoFill);
        final wave = Path()
          ..moveTo(15 * s, 43 * s)
          ..quadraticBezierTo(8 * s, 54 * s, 15 * s, 65 * s);
        canvas.drawPath(wave, waterStroke);
      case 'し':
        // Crown dot above stroke start (39.1, 17.5) + quiet water ripple beneath hook.
        canvas.drawCircle(pt(39, 10), 4.2 * s, hankoFill);
        final ripple = Path()
          ..moveTo(18 * s, 92 * s)
          ..quadraticBezierTo(54 * s, 101 * s, 90 * s, 90 * s);
        canvas.drawPath(ripple, waterStroke);
      case 'つ':
        // Minimal horizontal wave base beneath the rolling tsunami curl.
        final baseWave = Path()
          ..moveTo(16 * s, 92 * s)
          ..quadraticBezierTo(54 * s, 83 * s, 92 * s, 92 * s);
        canvas.drawPath(baseWave, waterStroke);
      case 'の':
        // Thin vermilion ring echoing the circular "No" sign silhouette.
        canvas.drawCircle(pt(54, 56), 39 * s, hankoStroke);
      case 'ふ':
        // Minimal Mount Fuji peak dot above stroke 1 (42.6, 15.6) + horizon baseline.
        canvas.drawCircle(pt(50, 9), 4.2 * s, hankoFill);
        final horizon = Path()
          ..moveTo(14 * s, 94 * s)
          ..lineTo(95 * s, 94 * s);
        canvas.drawPath(horizon, waterStroke);
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MnemonicIllustrationPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.palette != palette;
}
