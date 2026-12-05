import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'lesson_player_screen.dart';

class GrammarScreen extends StatefulWidget {
  const GrammarScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<GrammarScreen> createState() => _GrammarScreenState();
}

class _GrammarScreenState extends State<GrammarScreen> {
  Future<void> _open(GrammarLesson lesson) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            LessonPlayerScreen(controller: widget.controller, lesson: lesson),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    TextStyle heading(double size) => TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
        );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            Text(c.t('study.grammar_title'), style: heading(22)),
            const SizedBox(height: 16),
            Text(c.t('lessons.writing_title'), style: heading(17)),
            const SizedBox(height: 10),
            for (final s in c.writingStatuses)
              _tile(
                palette,
                lesson: s.lesson,
                unlocked: s.unlocked,
                completed: s.completed,
                lockedText: c.t('lessons.writing_locked'),
              ),
            const SizedBox(height: 18),
            Text(c.t('lessons.grammar_title'), style: heading(17)),
            const SizedBox(height: 10),
            for (final s in c.grammarStatuses)
              _tile(
                palette,
                lesson: s.lesson,
                unlocked: s.unlocked,
                completed: s.completed,
                lockedText: c.t('grammar.locked_missing', <String, Object>{
                  'kana': s.missingKana.join(' '),
                }),
              ),
            const SizedBox(height: 18),
            Text(c.t('lessons.reading_title'), style: heading(17)),
            const SizedBox(height: 10),
            for (final s in c.readingStatuses)
              _tile(
                palette,
                lesson: s.lesson,
                unlocked: s.unlocked,
                completed: s.completed,
                lockedText: c.t('lessons.reading_locked', <String, Object>{
                  'stage': c.t('path.${s.lesson.after!.name}'),
                }),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    ShirubePalette palette, {
    required GrammarLesson lesson,
    required bool unlocked,
    required bool completed,
    required String lockedText,
  }) {
    final c = widget.controller;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: palette.sheetSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: palette.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          onTap: unlocked ? () => _open(lesson) : null,
          leading: Icon(
            !unlocked
                ? Icons.lock_outline_rounded
                : completed
                    ? Icons.check_circle_rounded
                    : Icons.menu_book_rounded,
            color: unlocked && completed
                ? palette.strokeOverlayMatch
                : palette.inkSecondary,
          ),
          title: Text(
            lesson.titleFor(c.uiLocale),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: unlocked ? palette.inkPrimary : palette.inkSecondary,
            ),
          ),
          subtitle: Text(
            !unlocked
                ? lockedText
                : completed
                    ? c.t('grammar.completed')
                    : lesson.level,
            style: TextStyle(fontSize: 12, color: palette.inkSecondary),
          ),
          trailing: unlocked
              ? Text(
                  c.t(completed ? 'lesson.again' : 'lesson.start'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.accentIndigo,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
