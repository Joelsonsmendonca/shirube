import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/activity_panel.dart';

String stageName(AppController c, StudyStageKind kind) => switch (kind) {
      StudyStageKind.hiragana => c.t('path.hiragana'),
      StudyStageKind.katakana => c.t('path.katakana'),
      StudyStageKind.words => c.t('path.words'),
      StudyStageKind.grammar => c.t('path.grammar'),
      StudyStageKind.kanji => c.t('path.kanji'),
    };

class StudyPathScreen extends StatelessWidget {
  const StudyPathScreen({super.key, required this.controller});

  final AppController controller;

  String _hint(StudyStage stage) {
    final c = controller;
    if (stage.comingSoon) return c.t('path.coming_soon');
    if (!stage.available) return c.t('path.kanji_locked');
    if (stage.completed) return c.t('path.done');
    switch (stage.kind) {
      case StudyStageKind.words:
        return c.t('path.words_hint');
      case StudyStageKind.grammar:
        final next = c.grammarStatuses
            .where((g) => !g.unlocked)
            .map((g) => g.missingKana)
            .firstOrNull;
        return next == null
            ? c.t('path.grammar_hint')
            : c.t('path.next_lesson_missing',
                <String, Object>{'kana': next.join(' ')});
      case StudyStageKind.hiragana:
      case StudyStageKind.katakana:
      case StudyStageKind.kanji:
        return c.t('path.kana_hint');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final path = c.studyPath;
        return Scaffold(
          appBar: AppBar(title: Text(c.t('path.title'))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: <Widget>[
              for (var i = 0; i < path.stages.length; i++)
                _StageRow(
                  index: i + 1,
                  count: path.stages.length,
                  name: stageName(c, path.stages[i].kind),
                  stage: path.stages[i],
                  current: i == path.currentIndex,
                  hint: _hint(path.stages[i]),
                  controller: c,
                  palette: palette,
                ),
              const SizedBox(height: 4),
              ActivityPanel(controller: c),
            ],
          ),
        );
      },
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.index,
    required this.count,
    required this.name,
    required this.stage,
    required this.current,
    required this.hint,
    required this.controller,
    required this.palette,
  });

  final int index;
  final int count;
  final String name;
  final StudyStage stage;
  final bool current;
  final String hint;
  final AppController controller;
  final ShirubePalette palette;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final muted = !stage.available || stage.comingSoon;
    final icon = stage.completed
        ? Icon(Icons.check_circle_rounded,
            color: palette.strokeOverlayMatch, size: 22)
        : muted
            ? Icon(Icons.lock_outline_rounded,
                color: palette.inkSecondary, size: 22)
            : Icon(Icons.radio_button_unchecked_rounded,
                color: palette.inkPrimary, size: 22);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: current ? palette.inkPrimary : palette.hairline,
          width: current ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          icon,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  c.t('path.stage_label', <String, Object>{
                    'index': index,
                    'count': count,
                    'name': name,
                  }),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: muted ? palette.inkSecondary : palette.inkPrimary,
                  ),
                ),
                if (!stage.comingSoon) ...<Widget>[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: stage.total == 0 ? 0 : stage.done / stage.total,
                      minHeight: 4,
                      color: palette.accentIndigo,
                      backgroundColor: palette.hairline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.t('path.progress', <String, Object>{
                      'done': stage.done,
                      'total': stage.total,
                    }),
                    style: TextStyle(fontSize: 12, color: palette.inkSecondary),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  hint,
                  style: TextStyle(fontSize: 13, color: palette.inkSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
