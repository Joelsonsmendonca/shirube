import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../../state/app_controller.dart';
import '../saved_word_button.dart';

class SavedWordsSection extends StatelessWidget {
  const SavedWordsSection({
    super.key,
    required this.controller,
    required this.onOpenWord,
  });

  final AppController controller;
  final void Function(WordEntry word) onOpenWord;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
        listenable: c,
        builder: (_, __) {
          final progress = c.progress;
          if (progress.savedVocabulary.isEmpty) {
            return const SizedBox.shrink();
          }
          final admitted = ReviewPlan.admittedWordIds(
              words: progress.reviewWords,
              cards: progress.cards,
              reviews: progress.reviews,
              savedWords: c.savedWords,
              today: progress.today);
          return ExpansionTile(title: Text(c.t('words.my_words')), children: [
            for (final word in progress.savedVocabulary)
              ListTile(
                  key: ValueKey(word.id),
                  title: Text(word.text),
                  subtitle: Wrap(spacing: 10, children: [
                    Text(word.kana ?? word.reading),
                    Text(word.translationFor(c.uiLocale)),
                    if (!admitted.contains(word.id))
                      Text(c.t('words.queued_saved'))
                  ]),
                  trailing: SavedWordButton(c, word),
                  onTap: () => onOpenWord(word)),
          ]);
        });
  }
}
