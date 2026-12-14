import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';
import 'word_visuals/word_visual_specs_everyday.dart';
import 'word_visuals/word_visual_specs_people_places.dart';

/// Calm visual cue emblem for a Japanese word (color swatch for colors,
/// numeral seal for numbers, or semantic vector icon + accent tint for every
/// word in the catalog) so vocabulary forms a concrete visual anchor.
class WordVisualBadge extends StatelessWidget {
  const WordVisualBadge({
    super.key,
    required this.word,
    this.size = 56,
  });

  final WordEntry word;
  final double size;

  static String _slug(String id) {
    final parts = id.split(':');
    return parts.isEmpty ? id : parts.last;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final slug = _slug(word.id);
    final spec = peoplePlacesVisualSpec(slug, palette) ??
        everydayVisualSpec(slug, palette);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: spec.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: spec.color.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      child: spec.swatch != null
          ? Container(
              width: size * 0.56,
              height: size * 0.56,
              decoration: BoxDecoration(
                color: spec.swatch,
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.inkPrimary.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
            )
          : spec.label != null
              ? Text(
                  spec.label!,
                  style: TextStyle(
                    fontSize: size * 0.44,
                    fontWeight: FontWeight.w700,
                    color: spec.color,
                  ),
                )
              : Icon(
                  spec.icon,
                  size: size * 0.52,
                  color: spec.color,
                ),
    );
  }
}
