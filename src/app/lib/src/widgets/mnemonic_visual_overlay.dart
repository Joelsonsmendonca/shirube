import 'package:material_ui/material_ui.dart';

import '../theme/shirube_theme.dart';
import 'visual_cue_painters.dart';

/// Expressive calligraphic visual cue drawn in canonical 0..109 KanjiVG
/// coordinates behind all 92 basic Hiragana and Katakana characters so the
/// strokes themselves form the memorable image.
class MnemonicVisualOverlay extends StatelessWidget {
  const MnemonicVisualOverlay({
    super.key,
    required this.symbol,
    this.size = 152,
    this.visible = true,
  });

  final String symbol;
  final double size;
  final bool visible;

  static bool hasCustomIllustration(String symbol) =>
      visualCueSupportedSymbols.contains(symbol);

  @override
  Widget build(BuildContext context) {
    if (!hasCustomIllustration(symbol)) {
      return const SizedBox.shrink();
    }
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: CustomPaint(
        size: Size.square(size),
        painter: VisualCueCanvasPainter(
          symbol: symbol,
          palette: context.palette,
        ),
      ),
    );
  }
}
