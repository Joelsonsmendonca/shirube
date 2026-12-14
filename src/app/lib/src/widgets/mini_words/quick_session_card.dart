import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class QuickSessionCard extends StatelessWidget {
  const QuickSessionCard({
    super.key,
    required this.controller,
    required this.quickCount,
    required this.onStart,
  });

  final AppController controller;
  final int quickCount;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  c.t('words.quick_session', <String, Object>{
                    'count': quickCount,
                  }),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  c.t('words.quick_session_subtitle'),
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => onStart(),
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: Text(c.t('words.practice')),
          ),
        ],
      ),
    );
  }
}
