import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';
import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';
import '../mnemonic_visual_overlay.dart';

class ConfusableQuestionView extends StatelessWidget {
  const ConfusableQuestionView({
    super.key,
    required this.controller,
    required this.filterBar,
    required this.question,
    required this.index,
    required this.total,
    required this.selected,
    required this.onPick,
    required this.onNext,
  });

  final AppController controller;
  final Widget filterBar;
  final ConfusableDrillQuestion question;
  final int index;
  final int total;
  final StudyItem? selected;
  final ValueChanged<StudyItem> onPick;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final q = question;
    final answered = selected != null;
    final wasCorrect = answered && selected!.id == q.target.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${c.t('confusable.title')} (${index + 1}/$total)',
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              children: <Widget>[
                filterBar,
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.sheetSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        q.groupHint,
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 16,
                          color: palette.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        c.t('confusable.prompt',
                            <String, Object>{'reading': q.target.reading}),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () => c.playKanaAudio(q.target.reading),
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: Text(c.t('study.replay_audio')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: q.options.map((opt) {
                    final isTarget = opt.id == q.target.id;
                    final isChosen = selected?.id == opt.id;
                    Color borderColor = palette.hairline;
                    if (answered && isTarget) {
                      borderColor = palette.strokeOverlayMatch;
                    } else if (answered && isChosen && !isTarget) {
                      borderColor = palette.hankoSeal;
                    }
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Material(
                          color: palette.sheetSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: borderColor,
                              width: answered && (isTarget || isChosen) ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: answered ? null : () => onPick(opt),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 22),
                              child: Column(
                                children: <Widget>[
                                  Stack(
                                    alignment: Alignment.center,
                                    children: <Widget>[
                                      if (answered && isTarget)
                                        MnemonicVisualOverlay(
                                          symbol: opt.symbol,
                                          size: 64,
                                        ),
                                      Text(
                                        opt.symbol,
                                        style: TextStyle(
                                          fontFamily: 'NotoSerifJP',
                                          fontSize: 50,
                                          color: palette.inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (answered) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Text(
                                      opt.reading,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isTarget
                                            ? palette.strokeOverlayMatch
                                            : palette.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (answered) ...<Widget>[
                  const SizedBox(height: 18),
                  Text(
                    wasCorrect
                        ? c.t('confusable.correct')
                        : c.t('confusable.wrong', <String, Object>{
                            'chosen': selected!.symbol,
                            'chosenReading': selected!.reading,
                            'target':
                                '${q.target.symbol} (${q.target.reading})',
                          }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: wasCorrect
                          ? palette.strokeOverlayMatch
                          : palette.hankoSeal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.mnemonicForItem(q.target),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: onNext,
                    child: Text(c.t('study.next_step')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
