import 'package:material_ui/material_ui.dart';
import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class ConfusableSummaryView extends StatelessWidget {
  const ConfusableSummaryView({
    super.key,
    required this.controller,
    required this.correctCount,
    required this.total,
    required this.onPlayAgain,
  });

  final AppController controller;
  final int correctCount;
  final int total;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(c.t('confusable.title'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 52,
                  color: palette.streakGold,
                ),
                const SizedBox(height: 16),
                Text(
                  c.t('confusable.score', <String, Object>{
                    'correct': correctCount,
                    'total': total,
                  }),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onPlayAgain,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: Text(c.t('confusable.play_again')),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(c.t('nav.home')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
