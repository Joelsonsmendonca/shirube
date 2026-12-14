import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';
import 'visual_cues/cue_draw_context.dart';
import 'visual_cues/hiragana_cues_a_to.dart';
import 'visual_cues/hiragana_cues_na_n.dart';
import 'visual_cues/katakana_cues.dart';

export 'visual_cues/visual_cue_symbols.dart';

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
    final ctx = CueDrawContext(canvas: canvas, s: s, palette: palette);
    if (!paintHiraganaAToTo(ctx, symbol) && !paintHiraganaNaToN(ctx, symbol)) {
      paintKatakana(ctx, symbol);
    }
  }

  @override
  bool shouldRepaint(covariant VisualCueCanvasPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.palette != palette;
}
