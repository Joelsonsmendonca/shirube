import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'saved_word_button.dart';

class WordDetailSheet extends StatelessWidget {
  const WordDetailSheet({
    super.key,
    required this.controller,
    required this.token,
    required this.example,
    required this.word,
    required this.readingId,
    this.contextNote,
  });

  final AppController controller;
  final GrammarToken token;
  final WordExample example;
  final WordEntry? word;
  final String readingId;
  final String? contextNote;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final text = token.surface;
    final kana = token.kana ?? word?.kana;
    final reading = token.reading ?? word?.reading;
    final audioId = word?.id ?? token.wordId;
    final meaning =
        word?.translationFor(c.uiLocale) ?? token.glossFor(c.uiLocale);
    final kanji = <StudyItem>[
      for (final rune in text.runes)
        for (final item in c.catalog.items)
          if (item.script == 'kanji' &&
              item.symbol == String.fromCharCode(rune))
            item,
    ];

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .72,
        minChildSize: .42,
        maxChildSize: .94,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          children: [
            Row(
              children: [
                const Spacer(),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.inkSecondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: c.t('lesson.exit'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'NotoSerifJP',
                fontSize: 38,
                color: palette.inkPrimary,
              ),
            ),
            if (kana != null || reading != null) ...[
              const SizedBox(height: 6),
              Text(
                [
                  if (kana != null) '[$kana]',
                  if (c.readerRomaji && reading != null) reading,
                ].join(' · '),
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.inkSecondary, fontSize: 16),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              meaning,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: palette.inkPrimary),
            ),
            if (contextNote != null) ...[
              const SizedBox(height: 16),
              _contextCard(palette, contextNote!),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (audioId != null)
                  FilledButton.tonalIcon(
                    onPressed: () => c.playWordAudio(audioId),
                    icon: const Icon(Icons.volume_up_rounded),
                    label: Text(c.t('lesson.listen')),
                  ),
                if (word != null && token.isSaveable)
                  SavedWordButton(c, word!, readingId: readingId),
              ],
            ),
            if (kanji.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                c.t('reader.word_kanji'),
                style: TextStyle(
                  color: palette.inkPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in kanji) _kanjiCard(palette, item),
            ],
            ...[
              const SizedBox(height: 24),
              Text(
                c.t('reader.word_examples'),
                style: TextStyle(
                  color: palette.inkPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _exampleCard(palette, example),
            ],
          ],
        ),
      ),
    );
  }

  Widget _contextCard(ShirubePalette palette, String note) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.elevatedSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: palette.accentIndigo, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                note,
                style: TextStyle(
                  color: palette.inkPrimary,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _kanjiCard(ShirubePalette palette, StudyItem item) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: palette.hairline),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.symbol,
              style: TextStyle(
                fontFamily: 'NotoSerifJP',
                fontSize: 34,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.meaningFor(controller.uiLocale) ?? '',
                    style: TextStyle(
                      color: palette.inkPrimary,
                      fontSize: 15,
                    ),
                  ),
                  if (item.onReadings.isNotEmpty || item.kunReadings.isNotEmpty)
                    Text(
                      [
                        if (item.onReadings.isNotEmpty)
                          'On: ${item.onReadings.join('、')}',
                        if (item.kunReadings.isNotEmpty)
                          'Kun: ${item.kunReadings.map(StudyItem.displayKun).join('、')}',
                      ].join(' · '),
                      style: TextStyle(
                        color: palette.inkSecondary,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _exampleCard(ShirubePalette palette, WordExample example) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.elevatedSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              example.sentence,
              style: TextStyle(
                fontFamily: 'NotoSerifJP',
                fontSize: 21,
                color: palette.inkPrimary,
              ),
            ),
            if (controller.readerRomaji) ...[
              const SizedBox(height: 6),
              Text(
                example.reading,
                style: TextStyle(color: palette.inkSecondary, fontSize: 13),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              example.translationFor(controller.uiLocale),
              style: TextStyle(color: palette.inkPrimary, fontSize: 15),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: controller.t('lesson.listen'),
                onPressed: () => controller.playSentenceAudio(example.audio),
                icon: const Icon(Icons.volume_up_rounded),
              ),
            ),
          ],
        ),
      );
}
