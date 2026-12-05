import 'package:material_ui/material_ui.dart';

import '../theme/shirube_theme.dart';

/// Restrained calligraphic accent cues drawn quietly around selected Kana in Step 1.
/// Uses the same minimalist ink-and-seal grammar as い (two subtle accents, zero cartoon clutter);
/// characters without a clean anatomical cue render nothing so the glyph stays undisturbed.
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
    final w = size.width;
    final h = size.height;

    final waterStroke = Paint()
      ..color = palette.accentIndigo.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final hankoFill = Paint()
      ..color = palette.hankoSeal.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    final hankoStroke = Paint()
      ..color = palette.hankoSeal.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    switch (symbol) {
      case 'あ':
        // Quiet highlight around the hidden lowercase cursive "a" loop at the bottom,
        // plus a crisp serif "a" anchor badge tucked delicately in the bottom-right corner.
        final aLoop = Path()
          ..moveTo(w * 0.62, h * 0.50)
          ..cubicTo(w * 0.24, h * 0.48, w * 0.18, h * 0.84, w * 0.46, h * 0.82)
          ..cubicTo(w * 0.68, h * 0.80, w * 0.82, h * 0.56, w * 0.60, h * 0.50);
        canvas.drawPath(aLoop, waterStroke);
        final tp = TextPainter(
          text: TextSpan(
            text: 'a',
            style: TextStyle(
              fontSize: w * 0.16,
              fontWeight: FontWeight.w700,
              fontStyle: FontStyle.italic,
              color: palette.hankoSeal.withValues(alpha: 0.72),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(w * 0.78, h * 0.74));
      case 'い':
        // Twin vermilion dots crowning the two strokes + gentle water ripple below.
        canvas.drawCircle(Offset(w * 0.28, h * 0.26), w * 0.045, hankoFill);
        canvas.drawCircle(Offset(w * 0.72, h * 0.30), w * 0.045, hankoFill);
        final wave = Path()
          ..moveTo(w * 0.18, h * 0.84)
          ..quadraticBezierTo(w * 0.50, h * 0.75, w * 0.82, h * 0.84);
        canvas.drawPath(wave, waterStroke);
      case 'う':
        // Subtle vermilion accent dot above the top stroke + faint sideways "U" echo.
        canvas.drawCircle(Offset(w * 0.50, h * 0.16), w * 0.045, hankoFill);
        final uCurve = Path()
          ..moveTo(w * 0.32, h * 0.44)
          ..cubicTo(w * 0.76, h * 0.40, w * 0.74, h * 0.80, w * 0.36, h * 0.86);
        canvas.drawPath(uCurve, waterStroke);
      case 'お':
        // Minimal red golf ball resting right on the floating right tick + subtle "O" base arc.
        canvas.drawCircle(Offset(w * 0.80, h * 0.30), w * 0.055, hankoFill);
        final oArc = Path()
          ..moveTo(w * 0.26, h * 0.82)
          ..quadraticBezierTo(w * 0.52, h * 0.92, w * 0.78, h * 0.80);
        canvas.drawPath(oArc, waterStroke);
      case 'く':
        // Tiny vermilion sound-dot at the beak tip with two delicate sound arcs to the left.
        canvas.drawCircle(Offset(w * 0.24, h * 0.50), w * 0.04, hankoFill);
        final wave = Path()
          ..moveTo(w * 0.16, h * 0.40)
          ..quadraticBezierTo(w * 0.10, h * 0.50, w * 0.16, h * 0.60);
        canvas.drawPath(wave, waterStroke);
      case 'し':
        // Same quiet water ripple aesthetic beneath the fishing hook curve.
        final ripple = Path()
          ..moveTo(w * 0.18, h * 0.82)
          ..quadraticBezierTo(w * 0.50, h * 0.92, w * 0.82, h * 0.80);
        canvas.drawPath(ripple, waterStroke);
        canvas.drawCircle(Offset(w * 0.36, h * 0.19), w * 0.04, hankoFill);
      case 'つ':
        // Minimal horizontal wave base beneath the rolling tsunami curl.
        final baseWave = Path()
          ..moveTo(w * 0.16, h * 0.84)
          ..quadraticBezierTo(w * 0.50, h * 0.75, w * 0.84, h * 0.84);
        canvas.drawPath(baseWave, waterStroke);
      case 'の':
        // Thin vermilion ring echoing the circular "No" sign silhouette.
        canvas.drawCircle(Offset(w * 0.50, h * 0.52), w * 0.36, hankoStroke);
      case 'ふ':
        // Minimal Mount Fuji horizon baseline with tiny peak dot at top.
        canvas.drawCircle(Offset(w * 0.50, h * 0.18), w * 0.04, hankoFill);
        final horizon = Path()
          ..moveTo(w * 0.16, h * 0.84)
          ..lineTo(w * 0.84, h * 0.84);
        canvas.drawPath(horizon, waterStroke);
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MnemonicIllustrationPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.palette != palette;
}
