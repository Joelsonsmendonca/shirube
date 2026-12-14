import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';

class PlacementQuestionView extends StatelessWidget {
  const PlacementQuestionView({
    super.key,
    required this.controller,
    required this.palette,
    required this.quiz,
    required this.index,
    required this.selectedOptionId,
    required this.confirmed,
    required this.wasRight,
    required this.onSelect,
    required this.onConfirm,
    required this.onContinue,
  });

  final AppController controller;
  final ShirubePalette palette;
  final PlacementQuiz quiz;
  final int index;
  final String? selectedOptionId;
  final bool confirmed;
  final bool? wasRight;
  final void Function(StudyItem option) onSelect;
  final VoidCallback onConfirm;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final q = quiz.questions[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          c.t('placement.progress', <String, Object>{
            'current': index + 1,
            'total': quiz.questions.length,
          }),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: palette.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (index + 1) / quiz.questions.length,
          minHeight: 4,
          color: palette.accentIndigo,
          backgroundColor: palette.hairline,
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            children: <Widget>[
              Text(
                q.audioPrompt
                    ? c.t('fixation.listen_pick')
                    : c.t('fixation.read_pick'),
                style: TextStyle(fontSize: 14, color: palette.inkSecondary),
              ),
              const SizedBox(height: 16),
              if (q.audioPrompt)
                FilledButton.tonalIcon(
                  onPressed: () => c.playItemAudio(q.target),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(c.t('study.replay_audio')),
                )
              else
                Text(
                  q.target.symbol,
                  style: TextStyle(
                    fontFamily: 'NotoSerifJP',
                    fontSize: 72,
                    color: palette.inkPrimary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.85,
          children: q.options.map((opt) {
            final isSelected = selectedOptionId == opt.id;
            final isTarget = opt.id == q.target.id;
            Color? bg;
            Color border = palette.hairline;
            double width = 1.5;
            if (confirmed) {
              if (isTarget) {
                bg = palette.strokeOverlayMatch.withValues(alpha: 0.2);
                border = palette.strokeOverlayMatch;
                width = 2;
              } else if (isSelected) {
                bg = palette.hankoSeal.withValues(alpha: 0.2);
                border = palette.hankoSeal;
                width = 2;
              }
            } else if (isSelected) {
              bg = palette.accentIndigo.withValues(alpha: 0.18);
              border = palette.accentIndigo;
              width = 2;
            }
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: confirmed ? null : () => onSelect(opt),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: bg ?? palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: width),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    q.audioPrompt ? opt.symbol : opt.reading,
                    style: TextStyle(
                      fontFamily: q.audioPrompt ? 'NotoSerifJP' : null,
                      fontSize: q.audioPrompt ? 30 : 20,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        if (confirmed) ...<Widget>[
          Text(
            wasRight == true
                ? '${c.t('review.recognition_right')} ${q.target.symbol} (${q.target.reading})'
                : c.t('review.recognition_wrong', <String, Object>{
                    'answer': '${q.target.symbol} (${q.target.reading})',
                  }),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: wasRight == true
                  ? palette.strokeOverlayMatch
                  : palette.hankoSeal,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            onPressed: onContinue,
            child: Text(c.t('lesson.next')),
          ),
        ] else
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            onPressed: selectedOptionId == null ? null : onConfirm,
            child: Text(c.t('lesson.check')),
          ),
      ],
    );
  }
}
