import 'dart:math' as math;

import 'cue_draw_context.dart';

void paintKatakana(CueDrawContext c, String symbol) {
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
