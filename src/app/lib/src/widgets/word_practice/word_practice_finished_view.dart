import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class WordPracticeFinishedView extends StatelessWidget {
  const WordPracticeFinishedView({
    super.key,
    required this.controller,
    required this.firstTryRight,
    required this.totalOriginalDrills,
    required this.completedCount,
    required this.onBack,
  });

  final AppController controller;
  final int firstTryRight;
  final int totalOriginalDrills;
  final int completedCount;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(c.t('words.practice_title'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 56,
                  color: palette.strokeOverlayMatch,
                ),
                const SizedBox(height: 16),
                Text(
                  c.t('words.practice_finished'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  c.t('lesson.finished_score', <String, Object>{
                    'right': firstTryRight,
                    'total': totalOriginalDrills,
                  }),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: palette.inkPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  c.t('words.practice_finished_body', <String, Object>{
                    'count': completedCount,
                  }),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: palette.inkSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: onBack,
                  child: Text(c.t('words.back_to_words')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
