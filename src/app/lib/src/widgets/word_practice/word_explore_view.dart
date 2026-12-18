import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../../state/app_controller.dart';
import '../../theme/shirube_theme.dart';
import '../kana_mora_bar.dart';
import '../word_visual_badge.dart';

class WordExploreView extends StatelessWidget {
  const WordExploreView(
      {super.key, required this.controller, required this.word});

  final AppController controller;
  final WordEntry word;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          c.t('words.explore_title'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: palette.inkSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            children: <Widget>[
              WordVisualBadge(word: word, size: 70),
              const SizedBox(height: 14),
              KanaMoraBar(
                controller: c,
                wordText: word.text,
                fontSize: 38,
                showReadingSublabel: true,
                alignment: WrapAlignment.center,
              ),
              const SizedBox(height: 12),
              Text(
                c.t('words.tap_kana_hint'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
              ),
              const SizedBox(height: 18),
              Text(
                word.translationFor(c.uiLocale),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                word.reading,
                style: TextStyle(fontSize: 14, color: palette.inkSecondary),
              ),
              if (word.politeForm != null) ...[
                const SizedBox(height: 4),
                Text(
                  c.t('words.polite_form', <String, Object>{
                    'form': word.politeForm!,
                  }),
                  style: TextStyle(fontSize: 14, color: palette.inkSecondary),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => c.playWordAudio(word.id),
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: Text(c.t('study.replay_audio')),
              ),
            ],
          ),
        ),
        if (word.example case final example?) ...<Widget>[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.sheetSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        example.sentence,
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 20,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        example.reading,
                        style: TextStyle(
                            fontSize: 13, color: palette.inkSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        example.translationFor(c.uiLocale),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: c.t('lesson.listen'),
                  onPressed: () => c.playSentenceAudio(example.audio),
                  icon: const Icon(Icons.volume_up_rounded),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
