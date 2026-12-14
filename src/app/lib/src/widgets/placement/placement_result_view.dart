import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class PlacementResultView extends StatelessWidget {
  const PlacementResultView({
    super.key,
    required this.controller,
    required this.palette,
    required this.scriptName,
    required this.correct,
    required this.total,
    required this.passed,
    required this.onMarkDirectly,
  });

  final AppController controller;
  final ShirubePalette palette;
  final String scriptName;
  final int correct;
  final int total;
  final bool passed;
  final VoidCallback onMarkDirectly;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: passed ? palette.strokeOverlayMatch : palette.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                passed
                    ? c.t('placement.passed_title',
                        <String, Object>{'script': scriptName})
                    : c.t('placement.failed_title', <String, Object>{
                        'correct': correct,
                        'total': total,
                      }),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                passed
                    ? c.t('placement.passed_body', <String, Object>{
                        'correct': correct,
                        'total': total,
                      })
                    : c.t('placement.failed_body'),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: palette.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!passed) ...<Widget>[
          OutlinedButton(
            onPressed: onMarkDirectly,
            child: Text(c.t('placement.mark_known', <String, Object>{
              'script': scriptName,
            })),
          ),
          const SizedBox(height: 10),
        ],
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(c.t('placement.done')),
        ),
      ],
    );
  }
}
