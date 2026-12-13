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
    required this.detail,
    required this.word,
    required this.readingId,
  });

  final AppController controller;
  final GrammarToken token;
  final WordDetailEntry detail;
  final WordEntry? word;
  final String readingId;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final dictLine = _dictionaryFormLine(c);
    final pronunciationLine = _pronunciationLine(c);
    final meaningLine = detail.attachedParticleRole == null
        ? detail.meaning
        : c.t('reader.meaning_with_particle', <String, Object>{
            'meaning': detail.meaning,
            'role': detail.attachedParticleRole!,
          });

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .78,
        minChildSize: .45,
        maxChildSize: .95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 16),
              _rubyHeader(palette),
              if (dictLine != null) ...[
                const SizedBox(height: 8),
                Text(
                  dictLine,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.inkSecondary,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ],
              if (pronunciationLine != null) ...[
                const SizedBox(height: 6),
                Text(
                  pronunciationLine,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.inkSecondary, fontSize: 15),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                meaningLine,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  color: palette.inkPrimary,
                  height: 1.3,
                ),
              ),
              if (detail.contextNote != null) ...[
                const SizedBox(height: 16),
                _contextCard(palette, detail.contextNote!),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (detail.audioId != null)
                    FilledButton.tonalIcon(
                      onPressed: () => c.playWordAudio(detail.audioId!),
                      icon: const Icon(Icons.volume_up_rounded),
                      label: Text(c.t('lesson.listen')),
                    ),
                  if (word != null && token.isSaveable)
                    SavedWordButton(c, word!, readingId: readingId),
                ],
              ),
              if (detail.kanji.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  c.t('reader.word_kanji'),
                  style: TextStyle(
                    color: palette.inkPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in detail.kanji) _kanjiCard(palette, item),
              ],
              if (detail.examples.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  c.t('reader.word_examples'),
                  style: TextStyle(
                    color: palette.inkPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                for (final example in detail.examples)
                  _exampleCard(palette, example),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _dictionaryFormLine(AppController c) {
    final form = detail.dictionaryForm;
    if (form == null) return null;
    if (detail.attachedParticle != null &&
        detail.attachedParticleRole != null) {
      return c.t('reader.dictionary_form_particle', <String, Object>{
        'form': form,
        'particle': detail.attachedParticle!,
        'role': detail.attachedParticleRole!,
      });
    }
    return c.t('reader.dictionary_form', <String, Object>{'form': form});
  }

  String? _pronunciationLine(AppController c) {
    final parts = <String>[
      if (detail.showBracketedKana) '[${detail.spokenKana}]',
      if (c.readerRomaji && detail.moraRomaji.isNotEmpty) detail.moraRomaji,
    ];
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  Widget _rubyHeader(ShirubePalette palette) {
    final hasRuby = detail.headerSegments.any((s) => s.ruby != null);
    return Semantics(
      header: true,
      label: detail.displayText,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final segment in detail.headerSegments)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasRuby)
                      Text(
                        segment.ruby ?? ' ',
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 15,
                          height: 1.2,
                          color: palette.inkSecondary,
                        ),
                      ),
                    Text(
                      segment.text,
                      style: TextStyle(
                        fontFamily: 'NotoSerifJP',
                        fontSize: 38,
                        height: 1.2,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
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

  Widget _kanjiCard(ShirubePalette palette, KanjiDictionaryEntry item) {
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

  Widget _exampleCard(ShirubePalette palette, WordUsageExample example) {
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
