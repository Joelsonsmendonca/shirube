import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../services/progress_card_renderer.dart';
import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

/// The last four weeks of review activity as a calendar grid plus the few
/// numbers that answer "am I keeping this up?".
class ActivityPanel extends StatelessWidget {
  const ActivityPanel({super.key, required this.controller});

  final AppController controller;

  static const int _columns = 7;

  double _opacity(int reviews) => switch (reviews) {
        0 => 0,
        < 5 => 0.3,
        < 15 => 0.6,
        _ => 1,
      };

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final activity = c.studyActivity;
    final accuracy = activity.accuracy;
    final label = TextStyle(fontSize: 13.5, color: palette.inkSecondary);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              c.t('activity.title'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (var row = 0; row < activity.days.length / _columns; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: <Widget>[
                  for (var col = 0; col < _columns; col++)
                    Expanded(
                      child: _cell(
                        c,
                        palette,
                        row * _columns + col < activity.days.length
                            ? activity.days[row * _columns + col]
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Text(
            c.t('activity.active_days', <String, Object>{
              'count': activity.activeDays,
            }),
            style: label,
          ),
          Text(
            c.t('activity.reviews', <String, Object>{
              'count': activity.windowReviews,
            }),
            style: label,
          ),
          Text(
            accuracy == null
                ? c.t('activity.accuracy_none')
                : c.t('activity.accuracy', <String, Object>{
                    'percent': (accuracy * 100).round(),
                  }),
            style: label,
          ),
          Text(
            c.t('activity.longest_streak', <String, Object>{
              'days': c.streak.longestDays,
            }),
            style: label,
          ),
          Text(
            c.t('activity.total', <String, Object>{
              'count': activity.totalReviews,
            }),
            style: label,
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (context) => OutlinedButton.icon(
              onPressed: () => _shareCard(context),
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              label: Text(c.t('activity.share_card')),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareCard(BuildContext context) async {
    final c = controller;
    final activity = c.studyActivity;
    String message;
    try {
      final png = await ProgressCardRenderer.toPng(
        title: c.t('card.title'),
        stats: <(String, String)>[
          (c.t('card.streak'), '${c.streak.currentDays}'),
          (c.t('card.reviews'), '${activity.totalReviews}'),
          (c.t('card.days'), '${activity.activeDays}'),
        ],
        footer: c.t('card.footer'),
      );
      final saved = await FilePicker.saveFile(
        dialogTitle: c.t('activity.share_card'),
        fileName: 'shirube-progress-${c.todayLocal.toIsoDate()}.png',
        bytes: png,
        mimeType: 'image/png',
      );
      if (saved == null) return;
      message = c.t('activity.card_saved');
    } on DomainError catch (err) {
      message = c.errorText(err.code);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _cell(AppController c, ShirubePalette palette, DayActivity? day) {
    if (day == null) return const SizedBox(height: 30);
    final studied = day.reviews > 0;
    return Semantics(
      container: true,
      label: c.t('activity.day_label', <String, Object>{
        'date': day.date.toIsoDate(),
        'count': day.reviews,
      }),
      child: Container(
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: palette.accentIndigo.withValues(alpha: _opacity(day.reviews)),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: studied ? palette.accentIndigo : palette.hairline,
          ),
        ),
      ),
    );
  }
}
