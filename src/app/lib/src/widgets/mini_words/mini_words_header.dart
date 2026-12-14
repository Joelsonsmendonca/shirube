import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class MiniWordsHeader extends StatelessWidget {
  const MiniWordsHeader({
    super.key,
    required this.controller,
    required this.hasWords,
    required this.hideStudyHints,
    required this.onToggleHints,
  });

  final AppController controller;
  final bool hasWords;
  final bool hideStudyHints;
  final VoidCallback onToggleHints;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                c.t('study.mini_words_title'),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              if (hasWords) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  c.t('words.tap_kana_hint'),
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.inkSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasWords) ...<Widget>[
          const SizedBox(width: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onPressed: onToggleHints,
            icon: Icon(
              hideStudyHints
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_outlined,
              size: 16,
            ),
            label: Text(
              hideStudyHints
                  ? c.t('words.show_study_hints')
                  : c.t('words.hide_study_hints'),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ],
    );
  }
}
