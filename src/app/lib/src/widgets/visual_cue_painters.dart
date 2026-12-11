import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';

/// Supported set of all 46 basic Hiragana + 46 basic Katakana symbols with
/// hand-crafted vector visual cue illustrations in KanjiVG 0..109 coordinates.
const Set<String> visualCueSupportedSymbols = <String>{
  // 46 Hiragana
  'あ', 'い', 'う', 'え', 'お',
  'か', 'き', 'く', 'け', 'こ',
  'さ', 'し', 'す', 'せ', 'そ',
  'た', 'ち', 'つ', 'て', 'と',
  'な', 'に', 'ぬ', 'ね', 'の',
  'は', 'ひ', 'ふ', 'へ', 'ほ',
  'ま', 'み', 'む', 'め', 'も',
  'や', 'ゆ', 'よ',
  'ら', 'り', 'る', 'れ', 'ろ',
  'わ', 'を', 'ん',
  // 46 Katakana
  'ア', 'イ', 'ウ', 'エ', 'オ',
  'カ', 'キ', 'ク', 'ケ', 'コ',
  'サ', 'シ', 'ス', 'セ', 'ソ',
  'タ', 'チ', 'ツ', 'テ', 'ト',
  'ナ', 'ニ', 'ヌ', 'ネ', 'ノ',
  'ハ', 'ヒ', 'フ', 'ヘ', 'ホ',
  'マ', 'ミ', 'ム', 'メ', 'モ',
  'ヤ', 'ユ', 'ヨ',
  'ラ', 'リ', 'ル', 'レ', 'ロ',
  'ワ', 'ヲ', 'ン',
};

/// Draws expressive, calm ink-and-hanko vector illustrations aligned directly
/// to the 0..109 KanjiVG coordinate space so the kana strokes themselves form
/// the visual object.
class VisualCueCanvasPainter extends CustomPainter {
  const VisualCueCanvasPainter({
    required this.symbol,
    required this.palette,
  });

  final String symbol;
  final ShirubePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / KanjiVgGlyph.coordinateSize;
    final ctx = _CueDrawContext(canvas: canvas, s: s, palette: palette);
    if (!_paintHiragana(ctx, symbol)) {
      _paintKatakana(ctx, symbol);
    }
  }

  @override
  bool shouldRepaint(covariant VisualCueCanvasPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.palette != palette;
}

class _CueDrawContext {
  _CueDrawContext({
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

bool _paintHiragana(_CueDrawContext c, String symbol) {
  switch (symbol) {
    case 'あ':
      // Cursive lowercase "a" tucked under a cross + warm highlight halo.
      c.oval(52, 68, 30, 22, c.indigoFill);
      final aLoop = Path()
        ..moveTo(68 * c.s, 46 * c.s)
        ..cubicTo(22 * c.s, 46 * c.s, 18 * c.s, 90 * c.s, 49 * c.s, 89 * c.s)
        ..cubicTo(76 * c.s, 88 * c.s, 90 * c.s, 60 * c.s, 68 * c.s, 46 * c.s);
      c.canvas.drawPath(aLoop, c.goldStroke);
      c.letter('a', 84, 72, size: 22);
      return true;
    case 'い':
      // Two twin "i" dots / eels swimming side by side above gentle ripples.
      c.circle(23, 18, 5.5, c.hankoFill);
      c.circle(75, 25, 5.5, c.hankoFill);
      c.oval(28, 56, 11, 26, c.indigoFill);
      c.oval(78, 56, 10, 22, c.indigoFill);
      c.wave(14, 95, 92, amp: 6);
      c.letter('i', 45, 72, size: 17, color: c.palette.streakGold);
      return true;
    case 'う':
      // Sideways "U" curving back with a top knock accent.
      c.circle(53, 12, 5.2, c.hankoFill);
      final uCurve = Path()
        ..moveTo(34 * c.s, 44 * c.s)
        ..cubicTo(86 * c.s, 40 * c.s, 84 * c.s, 86 * c.s, 38 * c.s, 95 * c.s);
      c.canvas.drawPath(uCurve, c.goldStroke);
      c.soundArcs(84, 62, left: false);
      c.letter('U', 12, 56, size: 20);
      return true;
    case 'え':
      // Elegant heron / stylized 2 stepping forward with a vermilion crest.
      c.oval(50, 42, 16, 11, c.indigoFill);
      c.circle(54, 14, 4.8, c.hankoFill);
      c.quad(20, 88, 52, 74, 92, 88, c.indigoStroke);
      c.letter('E', 80, 14, size: 20);
      return true;
    case 'お':
      // Golfer swinging into a big "O" loop with red golf ball flying right.
      c.circle(55, 68, 25, c.indigoFill);
      c.circle(86, 24, 6.2, c.hankoFill);
      c.quad(68, 34, 78, 28, 82, 26, c.hankoStroke);
      c.quad(22, 92, 54, 100, 88, 90, c.goldStroke);
      c.letter('O', 84, 74, size: 20);
      return true;
    case 'か':
      // Sharp blade cutting a stick with a red spark flying off.
      c.poly([(16, 40), (62, 34), (56, 84), (36, 78)], c.indigoFill,
          close: true);
      c.circle(84, 34, 5.8, c.hankoFill);
      c.line(74, 22, 82, 28, c.hankoStroke);
      c.line(88, 20, 86, 27, c.hankoStroke);
      c.line(92, 38, 98, 41, c.hankoStroke);
      return true;
    case 'き':
      // Kiosk / antique key with two top crossbars and round bow handle below.
      c.poly([(22, 26), (86, 22), (82, 52), (24, 54)], c.indigoFill,
          close: true);
      c.oval(52, 78, 24, 14, c.goldFill);
      c.oval(52, 78, 24, 14, c.goldStroke);
      c.circle(78, 30, 4.2, c.hankoFill);
      return true;
    case 'く':
      // Unmistakable Cuckoo bird: round head behind "<" beak, bright eye, crest & sound arcs!
      c.oval(69, 54, 24, 28, c.indigoFill);
      c.oval(69, 54, 24, 28, c.indigoStroke);
      // Crest feathers on top of the cuckoo head.
      c.quad(64, 26, 70, 14, 78, 20, c.indigoStroke);
      c.quad(72, 27, 81, 16, 87, 23, c.indigoStroke);
      // Bright vermilion eye + pupil.
      c.circle(68, 42, 6.0, c.hankoFill);
      c.circle(66, 41, 2.2, Paint()..color = c.palette.sheetSurface);
      // Open beak interior highlight matching "<".
      c.poly([(36, 54), (62, 24), (56, 54), (66, 84)], c.goldFill, close: true);
      // "Cu-cu!" sound waves radiating left from the open beak.
      c.soundArcs(28, 54, left: true);
      return true;
    case 'け':
      // Curved cheese slice / vertical wall on left + cross on right.
      c.poly([(16, 22), (34, 24), (32, 86), (18, 82)], c.goldFill, close: true);
      c.oval(74, 52, 20, 26, c.indigoFill);
      c.circle(24, 46, 3.8, c.hankoFill);
      c.circle(26, 66, 3.2, c.hankoFill);
      return true;
    case 'こ':
      // Two Koi fish swimming parallel in curved top/bottom arcs.
      c.oval(56, 28, 24, 9, c.indigoFill);
      c.circle(76, 27, 3.4, c.hankoFill);
      c.poly([(28, 28), (18, 21), (19, 34)], c.indigoStroke, close: true);
      c.oval(54, 80, 28, 10, c.goldFill);
      c.circle(30, 79, 3.4, c.hankoFill);
      c.poly([(82, 80), (93, 73), (92, 87)], c.goldStroke, close: true);
      return true;
    case 'さ':
      // Smiling face (single crossbar + happy curved chin below).
      c.oval(54, 58, 32, 30, c.indigoFill);
      c.circle(36, 46, 4.2, c.hankoFill);
      c.circle(72, 42, 4.2, c.hankoFill);
      c.quad(32, 72, 54, 88, 76, 72, c.goldStroke);
      return true;
    case 'し':
      // Long fishing hook with red bobber & water ripple ("SHII!" silence).
      c.circle(38, 14, 5.4, c.hankoFill);
      c.wave(14, 94, 92, amp: 5);
      // Small fish approaching the hook tip on right.
      c.oval(80, 62, 11, 6, c.goldFill);
      c.oval(80, 62, 11, 6, c.goldStroke);
      c.poly([(91, 62), (99, 56), (99, 68)], c.goldStroke, close: true);
      return true;
    case 'す':
      // Swirling loop hanging from a top bar (juice whirlpool / swing).
      c.circle(54, 58, 15, c.goldFill);
      c.circle(54, 58, 15, c.goldStroke);
      c.circle(54, 58, 4.2, c.hankoFill);
      c.wave(22, 86, 94, amp: 4);
      return true;
    case 'せ':
      // Open mouth saying "SE!" with two vertical teeth from top bar.
      c.oval(54, 58, 34, 24, c.indigoFill);
      c.oval(54, 58, 34, 24, c.indigoStroke);
      c.circle(34, 48, 3.8, c.hankoFill);
      c.circle(74, 46, 3.8, c.hankoFill);
      c.soundArcs(90, 56, left: false);
      return true;
    case 'そ':
      // Sewing stitch Z + curved C loop at the bottom with needle dot.
      c.poly([(24, 22), (76, 22), (24, 52), (82, 50)], c.indigoFill);
      c.quad(36, 58, 22, 82, 64, 92, c.goldStroke);
      c.circle(82, 22, 4.6, c.hankoFill);
      return true;
    case 'た':
      // Clear visual "t" on left and "a" (こ) on right.
      c.oval(32, 52, 18, 32, c.indigoFill);
      c.oval(72, 66, 20, 22, c.goldFill);
      c.letter('t', 14, 14, size: 19);
      c.letter('a', 82, 28, size: 19, color: c.palette.streakGold);
      return true;
    case 'ち':
      // Cheerful number 5 leaping forward.
      c.oval(54, 68, 28, 22, c.goldFill);
      c.circle(46, 20, 4.5, c.hankoFill);
      c.letter('5', 78, 18, size: 22);
      return true;
    case 'つ':
      // Big curling Tsunami wave with foam spray and water base.
      final crest = Path()
        ..moveTo(16 * c.s, 48 * c.s)
        ..cubicTo(52 * c.s, 22 * c.s, 96 * c.s, 36 * c.s, 84 * c.s, 72 * c.s)
        ..quadraticBezierTo(64 * c.s, 88 * c.s, 24 * c.s, 84 * c.s)
        ..close();
      c.canvas.drawPath(crest, c.indigoFill);
      c.circle(78, 28, 4.2, c.hankoFill);
      c.circle(88, 36, 3.0, c.hankoFill);
      c.wave(12, 96, 92, amp: 5);
      return true;
    case 'て':
      // Flat roof curving under into a C-shaped hand ("Te").
      c.oval(56, 66, 26, 24, c.indigoFill);
      c.line(16, 26, 88, 22, c.goldStroke);
      c.circle(84, 24, 4.4, c.hankoFill);
      return true;
    case 'と':
      // Curved toe/stump with a sharp red splinter stuck into the top.
      c.oval(56, 72, 28, 20, c.indigoFill);
      c.poly([(36, 14), (48, 48), (54, 44)], c.hankoTint, close: true);
      c.circle(42, 16, 4.8, c.hankoFill);
      return true;
    case 'な':
      // Small cross on left + ribbon knot loop on right.
      c.oval(32, 38, 16, 20, c.indigoFill);
      c.circle(68, 76, 14, c.goldFill);
      c.circle(68, 76, 14, c.goldStroke);
      c.circle(80, 34, 4.8, c.hankoFill);
      return true;
    case 'に':
      // Upright ninja/leg on left beside two horizontal steps.
      c.poly([(18, 20), (34, 20), (32, 88), (18, 86)], c.indigoFill,
          close: true);
      c.circle(26, 16, 5.2, c.hankoFill);
      c.oval(68, 56, 22, 26, c.goldFill);
      return true;
    case 'ぬ':
      // Tangled swirling cloud strands with a closed loop on bottom right.
      c.oval(50, 56, 34, 26, c.indigoFill);
      c.circle(78, 74, 11, c.hankoTint);
      c.circle(78, 74, 11, c.hankoStroke);
      return true;
    case 'ね':
      // Cat (Neko) curling its tail into a loop beside a vertical post.
      c.line(30, 14, 30, 94, c.indigoStroke);
      c.oval(66, 56, 22, 24, c.indigoFill);
      c.circle(76, 76, 10, c.hankoTint);
      c.circle(76, 76, 10, c.hankoStroke);
      // Little cat ears on top right.
      c.poly([(54, 32), (58, 20), (65, 30)], c.goldStroke);
      c.poly([(69, 30), (76, 20), (80, 32)], c.goldStroke);
      return true;
    case 'の':
      // Red circular "NO" sign with diagonal slash feel.
      c.circle(54, 56, 39, c.hankoTint);
      c.circle(54, 56, 39, c.hankoStroke);
      c.letter('NO', 68, 10, size: 15);
      return true;
    case 'は':
      // Tall "H" laughing "Ha!" with a bottom-right loop.
      c.oval(24, 54, 11, 34, c.indigoFill);
      c.circle(72, 76, 13, c.goldFill);
      c.circle(72, 76, 13, c.goldStroke);
      c.letter('H', 10, 12, size: 18);
      return true;
    case 'ひ':
      // Wide grinning mouth laughing "Hi-hi!"
      c.oval(54, 58, 34, 26, c.indigoFill);
      c.circle(36, 32, 4.5, c.hankoFill);
      c.circle(72, 32, 4.5, c.hankoFill);
      c.quad(28, 66, 54, 88, 80, 66, c.goldStroke);
      return true;
    case 'ふ':
      // Mount Fuji peak in center with two drifting clouds flanking it.
      c.poly([(54, 26), (26, 88), (82, 88)], c.indigoFill, close: true);
      c.poly([(54, 26), (44, 46), (64, 46)], c.goldFill, close: true);
      c.circle(54, 16, 4.8, c.hankoFill);
      c.oval(19, 68, 11, 7, c.goldStroke);
      c.oval(90, 68, 11, 7, c.goldStroke);
      return true;
    case 'へ':
      // Pointed mountain / hat peak in one clean ridge.
      c.poly([(14, 68), (44, 34), (94, 78)], c.indigoFill, close: true);
      c.circle(44, 26, 5.0, c.hankoFill);
      c.line(10, 84, 98, 84, c.goldStroke);
      return true;
    case 'ほ':
      // Like は with a double-bar top hat ("Ho-ho!").
      c.poly([(46, 18), (88, 18), (86, 46), (48, 46)], c.hankoTint,
          close: true);
      c.circle(72, 78, 12, c.goldFill);
      c.circle(72, 78, 12, c.goldStroke);
      c.circle(68, 14, 4.0, c.hankoFill);
      return true;
    case 'ま':
      // Ship mast with two yardarms and knotted rope loop at bottom.
      c.poly([(24, 24), (84, 24), (78, 54), (30, 54)], c.indigoFill,
          close: true);
      c.circle(54, 78, 14, c.goldFill);
      c.circle(54, 78, 14, c.goldStroke);
      c.wave(16, 92, 95, amp: 4);
      return true;
    case 'み':
      // Cursive "21" highlighted cleanly.
      c.oval(42, 66, 22, 20, c.indigoFill);
      c.line(78, 42, 74, 90, c.goldStroke);
      c.letter('21', 72, 12, size: 19);
      return true;
    case 'む':
      // Cow snout curving around with a little horn dot ("Muuu!").
      c.oval(46, 62, 26, 24, c.indigoFill);
      c.circle(84, 34, 5.4, c.hankoFill);
      c.circle(36, 64, 3.2, c.hankoFill);
      c.circle(52, 64, 3.2, c.hankoFill);
      return true;
    case 'め':
      // Round eye / medal without the closing loop of ぬ.
      c.oval(54, 58, 34, 24, c.indigoFill);
      c.oval(54, 58, 34, 24, c.indigoStroke);
      c.circle(54, 58, 10, c.goldFill);
      c.circle(54, 58, 4.5, c.hankoFill);
      return true;
    case 'も':
      // Fish hook (し) crossed by two worms/baits.
      c.oval(54, 38, 26, 12, c.goldFill);
      c.circle(26, 34, 4.2, c.hankoFill);
      c.circle(26, 54, 4.2, c.hankoFill);
      c.wave(18, 90, 92, amp: 4);
      return true;
    case 'や':
      // Yak head in profile with two small horns on top.
      c.oval(56, 56, 30, 22, c.indigoFill);
      c.circle(64, 22, 4.6, c.hankoFill);
      c.circle(44, 26, 4.0, c.hankoFill);
      c.circle(74, 52, 3.6, c.hankoFill);
      return true;
    case 'ゆ':
      // Tropical fish swimming in a circle with a vertical fin.
      c.oval(56, 54, 32, 24, c.indigoFill);
      c.oval(56, 54, 32, 24, c.indigoStroke);
      c.circle(74, 48, 4.2, c.hankoFill);
      c.poly([(24, 54), (12, 42), (12, 66)], c.goldStroke, close: true);
      return true;
    case 'よ':
      // Yo-yo hanging on a string with spinning round wheel at bottom.
      c.line(54, 16, 54, 72, c.indigoStroke);
      c.circle(50, 76, 16, c.hankoTint);
      c.circle(50, 76, 16, c.hankoStroke);
      c.circle(50, 76, 4.2, c.hankoFill);
      return true;
    case 'ら':
      // Sitting mouse/rabbit in profile with ear on top and round back.
      c.oval(54, 66, 26, 22, c.indigoFill);
      c.oval(48, 22, 12, 6, c.hankoTint);
      c.circle(66, 54, 3.8, c.hankoFill);
      return true;
    case 'り':
      // Two tall reeds by a river bank, right stroke longer.
      c.oval(32, 44, 9, 24, c.indigoFill);
      c.oval(74, 54, 10, 34, c.goldFill);
      c.wave(14, 94, 94, amp: 4);
      return true;
    case 'る':
      // Number 3 cradling a bright vermilion Ruby gem inside its bottom loop!
      c.oval(54, 62, 28, 24, c.indigoFill);
      c.circle(50, 82, 10, c.hankoTint);
      c.circle(50, 82, 5.2, c.hankoFill);
      c.letter('3', 14, 16, size: 19);
      return true;
    case 'れ':
      // Vertical post with an oar/leg kicking open to the right.
      c.line(34, 16, 34, 92, c.indigoStroke);
      c.oval(70, 62, 20, 26, c.goldFill);
      c.circle(86, 80, 5.0, c.hankoFill);
      return true;
    case 'ろ':
      // Open number 3 following an open road (no ruby loop at the end!).
      c.oval(54, 62, 28, 24, c.indigoFill);
      c.quad(34, 90, 62, 92, 84, 74, c.goldStroke);
      c.letter('3', 14, 16, size: 19);
      return true;
    case 'わ':
      // Swan curving inward beside a vertical post.
      c.line(34, 16, 34, 92, c.indigoStroke);
      c.oval(66, 58, 24, 24, c.indigoFill);
      c.circle(60, 42, 4.2, c.hankoFill);
      return true;
    case 'を':
      // Surfer balancing on a curling wave.
      c.circle(46, 18, 5.2, c.hankoFill);
      c.oval(54, 70, 30, 18, c.indigoFill);
      c.wave(14, 96, 92, amp: 5);
      return true;
    case 'ん':
      // Cursive lowercase "n" echoed softly.
      c.oval(54, 62, 32, 26, c.indigoFill);
      c.letter('n', 74, 18, size: 24);
      return true;
    default:
      return false;
  }
}

void _paintKatakana(_CueDrawContext c, String symbol) {
  switch (symbol) {
    case 'ア':
      // Sharp anchor / tilted capital A chopping downward.
      c.poly([(22, 24), (88, 24), (62, 56), (44, 88)], c.indigoFill,
          close: true);
      c.circle(86, 24, 5.0, c.hankoFill);
      c.letter('A', 76, 68, size: 22);
    case 'イ':
      // Info board / easel on two slanted legs.
      c.poly([(64, 18), (22, 58), (58, 92), (58, 44)], c.indigoFill,
          close: true);
      c.circle(66, 18, 5.2, c.hankoFill);
      c.letter('I', 78, 66, size: 22);
    case 'ウ':
      // Angular roof twin of hiragana う.
      c.poly([(22, 34), (54, 16), (86, 34)], c.hankoTint, close: true);
      c.circle(54, 18, 4.6, c.hankoFill);
      c.oval(54, 62, 28, 24, c.indigoFill);
    case 'エ':
      // Steel elevator I-beam.
      c.poly([(24, 24), (84, 24), (84, 86), (24, 86)], c.indigoFill,
          close: true);
      c.line(22, 24, 86, 24, c.goldStroke);
      c.line(18, 86, 90, 86, c.goldStroke);
      c.letter('E', 80, 44, size: 18);
    case 'オ':
      // Opera dancer kicking left with outstretched arms.
      c.circle(62, 16, 5.6, c.hankoFill);
      c.poly([(22, 38), (88, 38), (62, 88), (22, 76)], c.indigoFill,
          close: true);
      c.letter('O', 14, 14, size: 18);
    case 'カ':
      // Angular twin of か blade cutting cleanly.
      c.poly([(20, 36), (82, 36), (70, 86), (26, 84)], c.indigoFill,
          close: true);
      c.circle(82, 36, 4.8, c.hankoFill);
    case 'キ':
      // Top skeleton of the key / kiosk き.
      c.poly([(22, 34), (84, 28), (86, 60), (20, 66)], c.indigoFill,
          close: true);
      c.circle(84, 30, 4.4, c.hankoFill);
      c.circle(86, 56, 4.4, c.hankoFill);
    case 'ク':
      // Sharp Cuckoo/hawk beak angled left with eye & sound arcs!
      c.oval(66, 52, 24, 28, c.indigoFill);
      c.circle(64, 38, 5.4, c.hankoFill);
      c.soundArcs(26, 48, left: true);
    case 'ケ':
      // Stylized open capital K.
      c.poly([(24, 20), (86, 36), (62, 90), (28, 56)], c.indigoFill,
          close: true);
      c.letter('K', 74, 68, size: 22);
    case 'コ':
      // Two crisp right-angle safe / bracket corners.
      c.poly([(24, 26), (82, 26), (82, 82), (24, 82)], c.indigoFill,
          close: true);
      c.circle(82, 26, 4.8, c.hankoFill);
      c.circle(82, 82, 4.8, c.hankoFill);
    case 'サ':
      // Two fence stakes holding a horizontal bar.
      c.poly([(20, 36), (88, 36), (82, 78), (34, 78)], c.indigoFill,
          close: true);
      c.circle(36, 22, 4.4, c.hankoFill);
      c.circle(72, 20, 4.4, c.hankoFill);
    case 'シ':
      // Smiling face looking UP-right: flat eyes + upward sweeping smile!
      c.oval(54, 56, 34, 30, c.indigoFill);
      c.circle(28, 28, 4.6, c.hankoFill);
      c.circle(22, 50, 4.6, c.hankoFill);
      // Upward arrow cue showing stroke goes UP-right.
      c.quad(34, 84, 64, 74, 86, 32, c.goldStroke);
      c.poly([(78, 34), (86, 30), (88, 40)], c.goldStroke);
    case 'ス':
      // Skier / surfer racing downhill with trailing leg.
      c.circle(74, 22, 5.2, c.hankoFill);
      c.poly([(24, 26), (78, 26), (52, 66), (84, 86)], c.indigoFill);
      c.line(14, 92, 94, 76, c.goldStroke);
    case 'セ':
      // Crisp 2-stroke angular twin of せ.
      c.oval(54, 56, 32, 24, c.indigoFill);
      c.circle(84, 38, 4.8, c.hankoFill);
    case 'ソ':
      // One vertical drop + stroke falling DOWN-left (arrow down!).
      c.circle(28, 24, 5.2, c.hankoFill);
      c.quad(82, 24, 72, 62, 34, 88, c.goldStroke);
      c.poly([(34, 78), (32, 89), (43, 87)], c.goldStroke);
    case 'タ':
      // Like ク with a red inner bar/tag inside the curve.
      c.oval(58, 54, 28, 30, c.indigoFill);
      c.line(38, 48, 64, 60, c.hankoStroke);
      c.circle(52, 54, 4.8, c.hankoFill);
    case 'チ':
      // Slanted roof + crossbar + kicking leg.
      c.poly([(26, 26), (78, 18), (82, 52), (24, 52)], c.indigoFill,
          close: true);
      c.circle(56, 20, 4.5, c.hankoFill);
      c.quad(56, 52, 54, 78, 32, 92, c.goldStroke);
    case 'ツ':
      // Two upright drops + stroke crashing DOWN-left (arrow down!).
      c.circle(26, 26, 5.0, c.hankoFill);
      c.circle(52, 22, 5.0, c.hankoFill);
      c.quad(84, 26, 74, 62, 36, 88, c.goldStroke);
      c.poly([(36, 78), (34, 89), (45, 87)], c.goldStroke);
    case 'テ':
      // Tall telephone pole with two parallel crossbars on top.
      c.poly([(24, 22), (84, 22), (84, 48), (24, 48)], c.indigoFill,
          close: true);
      c.circle(24, 22, 4.0, c.hankoFill);
      c.circle(84, 22, 4.0, c.hankoFill);
    case 'ト':
      // Upright totem pole with one branch jutting right.
      c.poly([(38, 16), (52, 16), (52, 92), (38, 92)], c.indigoFill,
          close: true);
      c.circle(78, 56, 5.2, c.hankoFill);
    case 'ナ':
      // Slender cross curving softly left at bottom.
      c.oval(54, 54, 28, 30, c.indigoFill);
      c.circle(56, 20, 4.8, c.hankoFill);
    case 'ニ':
      // Two clean parallel bars (kanji for 2 = Ni).
      c.poly([(26, 34), (82, 34), (82, 44), (26, 44)], c.indigoFill,
          close: true);
      c.poly([(18, 72), (90, 72), (90, 82), (18, 82)], c.goldFill, close: true);
      c.letter('2', 84, 14, size: 19);
    case 'ヌ':
      // Crossed chopsticks over curved cloud/noodles.
      c.oval(52, 56, 30, 26, c.indigoFill);
      c.circle(44, 52, 5.0, c.hankoFill);
      c.line(38, 46, 76, 74, c.goldStroke);
    case 'ネ':
      // Bird nest resting atop a tall branch.
      c.oval(54, 34, 28, 14, c.goldFill);
      c.circle(54, 18, 5.0, c.hankoFill);
      c.line(54, 48, 54, 92, c.indigoStroke);
    case 'ノ':
      // Diagonal slash inside a quiet red "NO" circle.
      c.circle(54, 54, 38, c.hankoTint);
      c.circle(54, 54, 38, c.hankoStroke);
      c.letter('NO', 68, 10, size: 15);
    case 'ハ':
      // Conical hat / peaked roof opening left and right (kanji 8).
      c.poly([(40, 30), (16, 82), (92, 82), (68, 30)], c.indigoFill,
          close: true);
      c.circle(54, 22, 4.8, c.hankoFill);
    case 'ヒ':
      // High-heel profile L with side crossbar.
      c.poly([
        (26, 20),
        (40, 20),
        (40, 82),
        (86, 82),
        (86, 70),
        (40, 70)
      ], c.indigoFill, close: true);
      c.circle(78, 38, 4.8, c.hankoFill);
    case 'フ':
      // Mount Fuji slope falling sharply down-left from a crisp corner.
      c.poly([(22, 28), (82, 28), (32, 86)], c.indigoFill, close: true);
      c.circle(82, 28, 5.2, c.hankoFill);
    case 'ヘ':
      // Mountain peak identical to hiragana へ.
      c.poly([(14, 68), (44, 34), (94, 78)], c.indigoFill, close: true);
      c.circle(44, 26, 5.0, c.hankoFill);
    case 'ホ':
      // Tall glowing cross with two sparks at bottom corners.
      c.oval(54, 52, 28, 32, c.indigoFill);
      c.circle(26, 74, 5.2, c.hankoFill);
      c.circle(82, 74, 5.2, c.hankoFill);
    case 'マ':
      // Triangular manta ray wing gliding down to a point.
      c.poly([(20, 30), (88, 30), (58, 76)], c.indigoFill, close: true);
      c.circle(60, 76, 5.2, c.hankoFill);
    case 'ミ':
      // Three parallel stacked streaks flying diagonally.
      for (final y in <double>[26, 52, 80]) {
        c.line(26, y - 4, 80, y + 6, c.goldStroke);
        c.circle(82, y + 6, 3.8, c.hankoFill);
      }
    case 'ム':
      // Geometric cow snout triangle ("Mu!").
      c.poly([(52, 22), (22, 82), (84, 78)], c.indigoFill, close: true);
      c.circle(84, 78, 5.2, c.hankoFill);
    case 'メ':
      // Diagonal X slash across an eye oval.
      c.oval(54, 54, 34, 22, c.indigoFill);
      c.circle(54, 54, 5.0, c.hankoFill);
    case 'モ':
      // Two horizontal bars crossing an angular L hook.
      c.poly([(24, 26), (82, 26), (82, 54), (24, 54)], c.indigoFill,
          close: true);
      c.quad(52, 54, 52, 86, 86, 84, c.goldStroke);
    case 'ヤ':
      // Sharp 2-stroke angular twin of や.
      c.oval(56, 54, 30, 26, c.indigoFill);
      c.circle(84, 34, 4.8, c.hankoFill);
    case 'ユ':
      // Periscope emerging from flat sea horizon.
      c.poly([(28, 28), (74, 28), (70, 82), (28, 82)], c.indigoFill,
          close: true);
      c.wave(12, 96, 88, amp: 4);
      c.circle(74, 28, 4.6, c.hankoFill);
    case 'ヨ':
      // Backward capital E shouting "Yo!".
      c.poly([(26, 24), (80, 24), (80, 84), (26, 84)], c.indigoFill,
          close: true);
      c.letter('E', 10, 44, size: 18);
    case 'ラ':
      // Ramen bowl with flat lid floating above フ.
      c.line(28, 22, 78, 22, c.hankoStroke);
      c.poly([(22, 42), (84, 42), (66, 86), (36, 86)], c.indigoFill,
          close: true);
      c.circle(54, 16, 4.2, c.hankoFill);
    case 'リ':
      // Two upright river reeds.
      c.oval(32, 42, 8, 22, c.indigoFill);
      c.oval(74, 54, 9, 34, c.goldFill);
      c.wave(16, 92, 94, amp: 4);
    case 'ル':
      // Two spreading tree roots.
      c.quad(38, 24, 34, 68, 16, 88, c.indigoStroke);
      c.quad(62, 20, 62, 84, 92, 72, c.goldStroke);
      c.circle(18, 86, 4.2, c.hankoFill);
      c.circle(90, 72, 4.2, c.hankoFill);
    case 'レ':
      // Crisp upward oar / check-mark sweeping right.
      c.poly([(32, 20), (32, 84), (88, 56)], c.indigoFill, close: true);
      c.circle(86, 56, 5.2, c.hankoFill);
    case 'ロ':
      // Closed square road block / mouth box.
      c.poly([(24, 26), (84, 26), (84, 82), (24, 82)], c.indigoFill,
          close: true);
      c.poly([(24, 26), (84, 26), (84, 82), (24, 82)], c.goldStroke,
          close: true);
    case 'ワ':
      // Open wine glass rim curving down.
      c.poly([(24, 26), (84, 26), (56, 84), (24, 54)], c.indigoFill,
          close: true);
      c.circle(24, 26, 4.4, c.hankoFill);
      c.circle(84, 26, 4.4, c.hankoFill);
    case 'ヲ':
      // Two horizontal wave crests stacked above a sweeping curve.
      c.wave(20, 86, 26, amp: 3);
      c.wave(22, 82, 52, amp: 3);
      c.oval(56, 60, 26, 26, c.indigoFill);
    case 'ン':
      // One flat dash on left + long stroke sweeping UP-right (arrow up!).
      c.circle(28, 30, 5.2, c.hankoFill);
      c.quad(26, 82, 58, 74, 86, 32, c.goldStroke);
      c.poly([(77, 34), (86, 30), (87, 40)], c.goldStroke);
    default:
      // Quiet fallback halo for derived/kanji symbols if ever requested.
      final r = math.min(36.0, 36.0);
      c.circle(54, 54, r, c.indigoFill);
  }
}
