import 'package:material_ui/material_ui.dart';
import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class ConfusableEmptyView extends StatelessWidget {
  const ConfusableEmptyView({
    super.key,
    required this.controller,
    required this.filterBar,
    required this.scriptLabel,
    required this.onIncludeAll,
  });

  final AppController controller;
  final Widget filterBar;
  final String scriptLabel;
  final VoidCallback onIncludeAll;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(c.t('confusable.title'))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  filterBar,
                  const Spacer(),
                  Icon(Icons.compare_arrows_rounded,
                      size: 48, color: palette.accentIndigo),
                  const SizedBox(height: 12),
                  Text(
                    c.t('confusable.empty_title'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.t('confusable.empty_body',
                        <String, Object>{'script': scriptLabel}),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: onIncludeAll,
                    child: Text(c.t('confusable.include_all')),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
