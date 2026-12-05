import 'package:material_ui/material_ui.dart';

import '../theme/shirube_theme.dart';

/// Minimalist calligraphic associative visual cues drawn subtly behind the Kana in Step 1
/// so the learner links the character silhouette directly to its sound before tracing.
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
        'え',
        'お',
        'か',
        'き',
        'く',
        'し',
        'つ',
        'の',
        'ふ',
        'ん',
      }.contains(symbol);

  @override
  Widget build(BuildContext context) {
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

    final accentStroke = Paint()
      ..color = palette.accentIndigo.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final hankoFill = Paint()
      ..color = palette.hankoSeal.withValues(alpha: 0.34)
      ..style = PaintingStyle.fill;

    final hankoStroke = Paint()
      ..color = palette.hankoSeal.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    switch (symbol) {
      case 'お':
        // Golf club top + sweeping big "O" loop + flying red golf ball on the right.
        canvas.drawCircle(Offset(w * 0.50, h * 0.63), w * 0.26, accentStroke);
        canvas.drawCircle(Offset(w * 0.80, h * 0.30), w * 0.08, hankoFill);
        final arc = Path()
          ..moveTo(w * 0.68, h * 0.44)
          ..quadraticBezierTo(w * 0.76, h * 0.36, w * 0.80, h * 0.30);
        canvas.drawPath(arc, hankoStroke);
      case 'あ':
        // Apple silhouette highlighting the lowercase "a" loop inside.
        final apple = Path()
          ..moveTo(w * 0.50, h * 0.24)
          ..cubicTo(w * 0.20, h * 0.16, w * 0.14, h * 0.62, w * 0.34, h * 0.84)
          ..quadraticBezierTo(w * 0.50, h * 0.90, w * 0.66, h * 0.84)
          ..cubicTo(w * 0.86, h * 0.62, w * 0.80, h * 0.16, w * 0.50, h * 0.24);
        canvas.drawPath(apple, accentStroke);
        canvas.drawCircle(Offset(w * 0.58, h * 0.17), w * 0.055, hankoFill);
      case 'い':
        // Twin swimming eels side by side.
        canvas.drawCircle(Offset(w * 0.28, h * 0.26), w * 0.05, hankoFill);
        canvas.drawCircle(Offset(w * 0.72, h * 0.30), w * 0.05, hankoFill);
        final wave = Path()
          ..moveTo(w * 0.18, h * 0.82)
          ..quadraticBezierTo(w * 0.50, h * 0.72, w * 0.82, h * 0.82);
        canvas.drawPath(wave, accentStroke);
      case 'う':
        // Sideways "U" curve with red impact burst at top.
        final uArc = Path()
          ..moveTo(w * 0.28, h * 0.42)
          ..cubicTo(w * 0.78, h * 0.36, w * 0.76, h * 0.82, w * 0.34, h * 0.86);
        canvas.drawPath(uArc, accentStroke);
        canvas.drawCircle(Offset(w * 0.48, h * 0.18), w * 0.06, hankoFill);
      case 'え':
        // Stepping bird beak/crest cue.
        canvas.drawCircle(Offset(w * 0.50, h * 0.20), w * 0.055, hankoFill);
        final wing = Path()
          ..moveTo(w * 0.22, h * 0.42)
          ..lineTo(w * 0.72, h * 0.38)
          ..lineTo(w * 0.26, h * 0.80);
        canvas.drawPath(wing, accentStroke);
      case 'か':
        // Blade cutting branch with spark dot on right.
        canvas.drawLine(Offset(w * 0.24, h * 0.76), Offset(w * 0.64, h * 0.24),
            accentStroke);
        canvas.drawCircle(Offset(w * 0.78, h * 0.42), w * 0.065, hankoFill);
      case 'き':
        // Antique key bow at bottom + teeth at top.
        canvas.drawCircle(Offset(w * 0.50, h * 0.72), w * 0.18, accentStroke);
        canvas.drawLine(Offset(w * 0.28, h * 0.32), Offset(w * 0.72, h * 0.28),
            hankoStroke);
        canvas.drawLine(Offset(w * 0.28, h * 0.46), Offset(w * 0.72, h * 0.42),
            hankoStroke);
      case 'く':
        // Cuckoo beak pointing left with tiny sound waves.
        final beak = Path()
          ..moveTo(w * 0.66, h * 0.20)
          ..lineTo(w * 0.28, h * 0.50)
          ..lineTo(w * 0.66, h * 0.80);
        canvas.drawPath(beak, accentStroke);
        canvas.drawCircle(Offset(w * 0.20, h * 0.50), w * 0.045, hankoFill);
      case 'し':
        // Fishing hook in gentle water ripple.
        final ripple = Path()
          ..moveTo(w * 0.18, h * 0.78)
          ..quadraticBezierTo(w * 0.50, h * 0.92, w * 0.82, h * 0.76);
        canvas.drawPath(ripple, accentStroke);
        canvas.drawCircle(Offset(w * 0.36, h * 0.20), w * 0.05, hankoFill);
      case 'つ':
        // Rolling tsunami crest arc.
        final crest = Path()
          ..moveTo(w * 0.16, h * 0.44)
          ..cubicTo(w * 0.72, h * 0.18, w * 0.90, h * 0.68, w * 0.42, h * 0.82);
        canvas.drawPath(crest, accentStroke);
      case 'の':
        // Circular "No" street sign ring.
        canvas.drawCircle(Offset(w * 0.50, h * 0.52), w * 0.34, hankoStroke);
      case 'ふ':
        // Mount Fuji slopes with flanking clouds.
        final fuji = Path()
          ..moveTo(w * 0.20, h * 0.82)
          ..lineTo(w * 0.50, h * 0.28)
          ..lineTo(w * 0.80, h * 0.82);
        canvas.drawPath(fuji, accentStroke);
        canvas.drawCircle(Offset(w * 0.20, h * 0.56), w * 0.06, hankoFill);
        canvas.drawCircle(Offset(w * 0.80, h * 0.56), w * 0.06, hankoFill);
      case 'ん':
        // Flowing cursive 'n' arch highlight.
        final arch = Path()
          ..moveTo(w * 0.36, h * 0.76)
          ..quadraticBezierTo(w * 0.52, h * 0.42, w * 0.70, h * 0.76);
        canvas.drawPath(arch, accentStroke);
      default:
        // Subtle ink-stone frame accent for all other characters.
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.38, accentStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _MnemonicIllustrationPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.palette != palette;
}
