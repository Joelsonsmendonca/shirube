import 'package:material_ui/material_ui.dart';

import 'cue_draw_context.dart';

bool paintHiraganaAToTo(CueDrawContext c, String symbol) {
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
    default:
      return false;
  }
}
