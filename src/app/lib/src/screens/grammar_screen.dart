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

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            Text(
              c.t('study.grammar_title'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ...c.grammarStatuses.map((status) {
              final lesson = status.lesson;
              if (!status.unlocked) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.sheetSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 6),
                      leading: Icon(Icons.lock_outline_rounded,
                          color: palette.inkSecondary),
                      title: Text(
                        lesson.titleFor(c.uiLocale),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSecondary,
                        ),
                      ),
                      subtitle: Text(
                        c.t('grammar.locked_missing', <String, Object>{
                          'kana': status.missingKana.join(' '),
                        }),
                        style: TextStyle(
                            fontSize: 12, color: palette.inkSecondary),
                      ),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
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
                    onTap: () => _open(lesson),
                    leading: Icon(
                      status.completed
                          ? Icons.check_circle_rounded
                          : Icons.menu_book_rounded,
                      color: status.completed
                          ? palette.strokeOverlayMatch
                          : palette.inkSecondary,
                    ),
                    title: Text(
                      lesson.titleFor(c.uiLocale),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    subtitle: Text(
                      status.completed
                          ? c.t('grammar.completed')
                          : lesson.level,
                      style:
                          TextStyle(fontSize: 12, color: palette.inkSecondary),
                    ),
                    trailing: Text(
                      c.t(status.completed ? 'lesson.again' : 'lesson.start'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.accentIndigo,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
