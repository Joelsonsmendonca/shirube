import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'saved_word_button.dart';
import 'word_detail_cards.dart';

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
                for (final item in detail.kanji)
                  KanjiEntryCard(
                    palette: palette,
                    controller: c,
                    item: item,
                  ),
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
                  UsageExampleCard(
                    palette: palette,
                    controller: c,
                    example: example,
                  ),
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
}
