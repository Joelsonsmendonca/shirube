import 'package:material_ui/material_ui.dart';

import '../../theme/shirube_theme.dart';

class WordPracticeBottomBar extends StatelessWidget {
  const WordPracticeBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        border: Border(top: BorderSide(color: palette.hairline)),
      ),
      child: child,
    );
  }
}
