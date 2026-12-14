import 'package:material_ui/material_ui.dart';

import '../../theme/shirube_theme.dart';

class MiniWordsMessage extends StatelessWidget {
  const MiniWordsMessage({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 15, color: palette.inkSecondary),
      ),
    );
  }
}
