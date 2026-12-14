import 'package:material_ui/material_ui.dart';

class WordVisualSpec {
  const WordVisualSpec({
    this.icon,
    this.swatch,
    this.label,
    required this.color,
  });

  final IconData? icon;
  final Color? swatch;
  final String? label;
  final Color color;
}
