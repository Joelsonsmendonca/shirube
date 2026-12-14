import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';
import '../kana_mora_bar.dart';
import '../word_visual_badge.dart';

class MiniWordTile extends StatelessWidget {
  const MiniWordTile({
    super.key,
    required this.controller,
    required this.word,
    required this.isDone,
    required this.hintsHidden,
    required this.onReveal,
    required this.onPractice,
    required this.onWrite,
  });

  final AppController controller;
  final WordEntry word;
  final bool isDone;
  final bool hintsHidden;
  final VoidCallback onReveal;
  final VoidCallback onPractice;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: KanaMoraBar(
                  controller: c,
                  wordText: word.text,
                  fontSize: 25,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: c.t('lesson.listen'),
                onPressed: () => c.playWordAudio(word.id),
                icon: const Icon(Icons.volume_up_rounded),
              ),
              if (isDone)
                Tooltip(
                  message: c.t('words.read_done'),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: palette.strokeOverlayMatch,
                    ),
                  ),
                ),
              IconButton(
                tooltip: c.t('words.practice'),
                onPressed: () => onPractice(),
                icon: const Icon(Icons.quiz_outlined),
              ),
              IconButton(
                tooltip: c.t('words.draw'),
                onPressed: () => onWrite(),
                icon: const Icon(Icons.edit_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hintsHidden)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onReveal(),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.elevatedSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  c.t('words.tap_to_reveal'),
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.inkSecondary,
                  ),
                ),
              ),
            )
          else ...<Widget>[
            Row(
              children: <Widget>[
                WordVisualBadge(word: word, size: 36),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    word.translationFor(c.uiLocale),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  word.reading,
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.inkSecondary,
                  ),
                ),
              ],
            ),
            if (word.example case final example?) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          example.sentence,
                          style: TextStyle(
                            fontFamily: 'NotoSerifJP',
                            fontSize: 17,
                            color: palette.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          example.reading,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: palette.inkSecondary,
                          ),
                        ),
                        Text(
                          example.translationFor(c.uiLocale),
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: palette.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: c.t('lesson.listen'),
                    onPressed: () => c.playSentenceAudio(example.audio),
                    icon: Icon(
                      Icons.record_voice_over_outlined,
                      size: 20,
                      color: palette.inkSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
