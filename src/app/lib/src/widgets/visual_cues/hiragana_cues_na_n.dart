import 'cue_draw_context.dart';

bool paintHiraganaNaToN(CueDrawContext c, String symbol) {
  switch (symbol) {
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
