import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'lesson_player_screen.dart';

class ReadingLibrary extends StatelessWidget {
  const ReadingLibrary({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final entries = c.readingStatuses;
    return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              children: [
                Text(c.t('lessons.reading_title'),
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary)),
                if (!c.hiraganaComplete)
                  Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(c.t('library.hint'),
                          style: TextStyle(color: palette.inkSecondary))),
                for (final level in entries
                    .map((s) => s.lesson.readingLevel ?? 1)
                    .toSet()) ...[
                  Padding(
                      padding: const EdgeInsets.only(top: 28, bottom: 6),
                      child: Text(c.t('library.level', {'level': level}),
                          style: TextStyle(
                              color: palette.accentIndigo,
                              fontSize: 18,
                              fontWeight: FontWeight.w600))),
                  for (final entry in entries
                      .where((s) => (s.lesson.readingLevel ?? 1) == level)) ...[
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      title: Text(entry.lesson.titleFor(c.uiLocale),
                          style: TextStyle(
                              fontSize: 20, color: palette.inkPrimary)),
                      subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (entry.lesson.summaryFor(c.uiLocale)
                                case final summary?)
                              Text(summary),
                            Wrap(spacing: 12, children: [
                              if (entry.lesson.minutes case final minutes?)
                                Text(c.t(
                                    'library.minutes', {'minutes': minutes})),
                              if (entry.completed)
                                Text(c.t('grammar.completed')),
                              if (c.sceneFor(entry.lesson) > 0)
                                Text(c.t('library.resume',
                                    {'scene': c.sceneFor(entry.lesson) + 1})),
                            ]),
                          ]),
                      trailing: Icon(
                          entry.completed
                              ? Icons.check_circle_outline
                              : Icons.chevron_right,
                          color: palette.accentIndigo),
                      onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                              builder: (_) => LessonPlayerScreen(
                                  controller: c, lesson: entry.lesson))),
                    ),
                  ],
                ],
              ]),
        ));
  }
}
