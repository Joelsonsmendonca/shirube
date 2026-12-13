import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/kana_mora_bar.dart';
import '../widgets/saved_word_button.dart';
import '../widgets/word_visual_badge.dart';
import 'word_practice_screen.dart';
import 'word_write_screen.dart';

class MiniWordsScreen extends StatefulWidget {
  const MiniWordsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MiniWordsScreen> createState() => _MiniWordsScreenState();
}

enum _WordFilter { all, todo, done }

class _MiniWordsScreenState extends State<MiniWordsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _WordFilter _filter = _WordFilter.all;
  bool _hideStudyHints = false;
  final Set<String> _revealedWordIds = <String>{};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<WordEntry> _applyFilters(
    List<WordEntry> words,
    Set<String> readIds,
    String locale,
  ) {
    final q = _query.trim().toLowerCase();
    return words.where((word) {
      final isDone = readIds.contains(word.id);
      if (_filter == _WordFilter.done && !isDone) return false;
      if (_filter == _WordFilter.todo && isDone) return false;
      if (q.isEmpty) return true;
      return word.text.toLowerCase().contains(q) ||
          word.reading.toLowerCase().contains(q) ||
          word.translationFor(locale).toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openWordPractice(WordEntry word) async {
    final c = widget.controller;
    final session = c.createSingleWordSession(word);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WordPracticeScreen(
          controller: c,
          session: session,
          title: c.t('words.practice_title'),
        ),
      ),
    );
  }

  Future<void> _openQuickSession(List<WordEntry> targets) async {
    if (targets.isEmpty) return;
    final c = widget.controller;
    final session = c.createQuickWordSession(targets);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WordPracticeScreen(
          controller: c,
          session: session,
          title: c.t('words.quick_session', <String, Object>{
            'count': session.targetWords.length,
          }),
        ),
      ),
    );
  }

  Future<void> _openWordWrite(WordEntry word) async {
    final c = widget.controller;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WordWriteScreen(controller: c, word: word),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final readIds = c.readWordIds;
    final allWords = c.unlockedMiniWords;
    final todoWords = allWords.where((w) => !readIds.contains(w.id)).toList();
    final doneCount = allWords.length - todoWords.length;
    final words = _applyFilters(allWords, readIds, c.uiLocale);
    final quickTargets = todoWords.isNotEmpty ? todoWords : allWords;
    final quickCount = quickTargets.length.clamp(0, 5);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            ListenableBuilder(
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
                  return ExpansionTile(
                      title: Text(c.t('words.my_words')),
                      children: [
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
                              onTap: () => _openWordPractice(word)),
                      ]);
                }),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        c.t('study.mini_words_title'),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: palette.inkPrimary,
                        ),
                      ),
                      if (allWords.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          c.t('words.tap_kana_hint'),
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.inkSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (allWords.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                    ),
                    onPressed: () => setState(() {
                      _hideStudyHints = !_hideStudyHints;
                      _revealedWordIds.clear();
                    }),
                    icon: Icon(
                      _hideStudyHints
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_outlined,
                      size: 16,
                    ),
                    label: Text(
                      _hideStudyHints
                          ? c.t('words.show_study_hints')
                          : c.t('words.hide_study_hints'),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            if (allWords.isNotEmpty) ...<Widget>[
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
                            c.t('words.quick_session', <String, Object>{
                              'count': quickCount,
                            }),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: palette.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            c.t('words.quick_session_subtitle'),
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () => _openQuickSession(quickTargets),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: Text(c.t('words.practice')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final searchField = TextField(
                    controller: _searchCtrl,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: c.t('words.search_hint'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: c.t('lesson.clear'),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: const OutlineInputBorder(),
                    ),
                  );
                  final filterBar = SegmentedButton<_WordFilter>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      textStyle: const TextStyle(fontSize: 12.5),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    segments: <ButtonSegment<_WordFilter>>[
                      ButtonSegment<_WordFilter>(
                        value: _WordFilter.all,
                        label: Text(
                          c.t('words.filter_all_count',
                              <String, Object>{'count': allWords.length}),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment<_WordFilter>(
                        value: _WordFilter.todo,
                        label: Text(
                          c.t('words.filter_todo_count',
                              <String, Object>{'count': todoWords.length}),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment<_WordFilter>(
                        value: _WordFilter.done,
                        label: Text(
                          c.t('words.filter_done_count',
                              <String, Object>{'count': doneCount}),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    selected: <_WordFilter>{_filter},
                    onSelectionChanged: (next) =>
                        setState(() => _filter = next.first),
                  );
                  if (constraints.maxWidth >= 620) {
                    return Row(
                      children: <Widget>[
                        Expanded(child: searchField),
                        const SizedBox(width: 12),
                        filterBar,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      searchField,
                      const SizedBox(height: 8),
                      filterBar,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
            ],
            if (allWords.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  c.t('study.mini_words_empty'),
                  style: TextStyle(fontSize: 15, color: palette.inkSecondary),
                ),
              )
            else if (words.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  c.t('words.no_matches'),
                  style: TextStyle(fontSize: 15, color: palette.inkSecondary),
                ),
              )
            else
              ...words.map((word) {
                final isDone = readIds.contains(word.id);
                final hintsHidden =
                    _hideStudyHints && !_revealedWordIds.contains(word.id);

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
                            onPressed: () => _openWordPractice(word),
                            icon: const Icon(Icons.quiz_outlined),
                          ),
                          IconButton(
                            tooltip: c.t('words.draw'),
                            onPressed: () => _openWordWrite(word),
                            icon: const Icon(Icons.edit_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (hintsHidden)
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () =>
                              setState(() => _revealedWordIds.add(word.id)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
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
                                onPressed: () =>
                                    c.playSentenceAudio(example.audio),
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
              }),
          ],
        ),
      ),
    );
  }
}
