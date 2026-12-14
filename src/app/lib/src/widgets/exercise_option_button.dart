import 'package:material_ui/material_ui.dart';

import '../theme/shirube_theme.dart';

const String _jp = 'NotoSerifJP';

class ExerciseOptionButton extends StatelessWidget {
  const ExerciseOptionButton({
    super.key,
    required this.palette,
    required this.label,
    required this.jp,
    required this.picked,
    this.selected = false,
    required this.onTap,
  });

  final ShirubePalette palette;
  final String label;
  final bool jp;
  final bool? picked;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (picked) {
      true => palette.strokeOverlayMatch,
      false => palette.hankoSeal,
      null => selected ? palette.accentIndigo : palette.hairline,
    };
    final bg = switch (picked) {
      true => palette.strokeOverlayMatch.withValues(alpha: 0.14),
      false => palette.hankoSeal.withValues(alpha: 0.14),
      null => selected ? palette.accentIndigo.withValues(alpha: 0.14) : null,
    };
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        backgroundColor: bg,
        side: BorderSide(
            color: color, width: (picked != null || selected) ? 2 : 1),
        foregroundColor: palette.inkPrimary,
      ),
      child: Text(label,
          style: jp
              ? const TextStyle(fontFamily: _jp, fontSize: 22)
              : const TextStyle(fontSize: 16)),
    );
  }
}
