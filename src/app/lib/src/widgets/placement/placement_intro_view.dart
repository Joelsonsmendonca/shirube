import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class PlacementIntroView extends StatelessWidget {
  const PlacementIntroView({
    super.key,
    required this.controller,
    required this.palette,
    required this.scriptName,
    required this.alreadyMastered,
    required this.onStart,
    required this.onMarkDirectly,
    required this.onUndo,
  });

  final AppController controller;
  final ShirubePalette palette;
  final String scriptName;
  final bool alreadyMastered;
  final VoidCallback onStart;
  final VoidCallback onMarkDirectly;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                c.t('placement.title', <String, Object>{'script': scriptName}),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                c.t('placement.subtitle'),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: palette.inkSecondary,
                ),
              ),
              if (alreadyMastered) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.strokeOverlayMatch.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    c.t('placement.known_badge'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.strokeOverlayMatch,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: onStart,
          child: Text(c.t('placement.start_quiz')),
        ),
        const SizedBox(height: 10),
        if (!alreadyMastered)
          OutlinedButton(
            onPressed: onMarkDirectly,
            child: Text(c.t('placement.mark_known', <String, Object>{
              'script': scriptName,
            })),
          )
        else
          OutlinedButton(
            onPressed: onUndo,
            child: Text(c.t('placement.undo_known', <String, Object>{
              'script': scriptName,
            })),
          ),
      ],
    );
  }
}
