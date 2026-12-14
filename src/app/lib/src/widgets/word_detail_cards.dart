import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

class KanjiEntryCard extends StatelessWidget {
  const KanjiEntryCard({
    super.key,
    required this.palette,
    required this.controller,
    required this.item,
  });

  final ShirubePalette palette;
  final AppController controller;
  final KanjiDictionaryEntry item;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final radicalMeaning = item.radicalMeaningFor(c.uiLocale);
    final structureLine = item.parts.isEmpty
        ? c.t('reader.kanji_radical', <String, Object>{
            'radical': item.radical,
            'meaning': radicalMeaning,
          })
        : c.t('reader.kanji_radical_parts', <String, Object>{
            'radical': item.radical,
            'meaning': radicalMeaning,
            'parts': item.parts.join(' '),
          });
    final readings = <String>[
      if (item.onReadings.isNotEmpty) 'On: ${item.onReadings.join('、')}',
      if (item.kunReadings.isNotEmpty)
        'Kun: ${item.kunReadings.map(StudyItem.displayKun).join('、')}',
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: palette.hairline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.symbol,
            style: TextStyle(
              fontFamily: 'NotoSerifJP',
              fontSize: 36,
              height: 1.1,
              color: palette.inkPrimary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.meaningFor(c.uiLocale),
                  style: TextStyle(
                    color: palette.inkPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  structureLine,
                  style: TextStyle(
                    color: palette.inkSecondary,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                if (readings.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    readings.join(' · '),
                    style: TextStyle(
                      color: palette.inkSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UsageExampleCard extends StatelessWidget {
  const UsageExampleCard({
    super.key,
    required this.palette,
    required this.controller,
    required this.example,
  });

  final ShirubePalette palette;
  final AppController controller;
  final WordUsageExample example;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final readingParts = <String>[
      if (example.kanaReading.isNotEmpty) '[${example.kanaReading}]',
      if (c.readerRomaji && example.romajiReading.isNotEmpty)
        example.romajiReading,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            example.sentence,
            style: TextStyle(
              fontFamily: 'NotoSerifJP',
              fontSize: 20,
              height: 1.35,
              color: palette.inkPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            example.translation,
            style: TextStyle(
              color: palette.inkPrimary,
              fontSize: 15,
              height: 1.35,
            ),
          ),
          if (readingParts.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              readingParts.join(' · '),
              style: TextStyle(
                color: palette.inkSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 2),
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => c.playSentenceAudio(example.audio),
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: Text(c.t('reader.listen_sentence')),
          ),
        ],
      ),
    );
  }
}
