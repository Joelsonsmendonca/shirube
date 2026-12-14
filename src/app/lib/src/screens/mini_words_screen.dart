import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../widgets/mini_words/mini_word_tile.dart';
import '../widgets/mini_words/mini_words_header.dart';
import '../widgets/mini_words/mini_words_message.dart';
import '../widgets/mini_words/quick_session_card.dart';
import '../widgets/mini_words/saved_words_section.dart';
import '../widgets/mini_words/word_filter.dart';
import '../widgets/mini_words/word_search_and_filters.dart';
import 'word_practice_screen.dart';
import 'word_write_screen.dart';

class MiniWordsScreen extends StatefulWidget {
  const MiniWordsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MiniWordsScreen> createState() => _MiniWordsScreenState();
}

class _MiniWordsScreenState extends State<MiniWordsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  WordFilter _filter = WordFilter.all;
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
      if (_filter == WordFilter.done && !isDone) return false;
      if (_filter == WordFilter.todo && isDone) return false;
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
            SavedWordsSection(controller: c, onOpenWord: _openWordPractice),
            MiniWordsHeader(
              controller: c,
              hasWords: allWords.isNotEmpty,
              hideStudyHints: _hideStudyHints,
              onToggleHints: () => setState(() {
                _hideStudyHints = !_hideStudyHints;
                _revealedWordIds.clear();
              }),
            ),
            const SizedBox(height: 16),
            if (allWords.isNotEmpty) ...<Widget>[
              QuickSessionCard(
                controller: c,
                quickCount: quickCount,
                onStart: () => _openQuickSession(quickTargets),
              ),
              const SizedBox(height: 14),
              WordSearchAndFilters(
                controller: c,
                searchController: _searchCtrl,
                query: _query,
                filter: _filter,
                totalCount: allWords.length,
                todoCount: todoWords.length,
                doneCount: doneCount,
                onQueryChanged: (value) => setState(() => _query = value),
                onCleared: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
                onFilterChanged: (next) => setState(() => _filter = next),
              ),
              const SizedBox(height: 14),
            ],
            if (allWords.isEmpty)
              MiniWordsMessage(text: c.t('study.mini_words_empty'))
            else if (words.isEmpty)
              MiniWordsMessage(text: c.t('words.no_matches'))
            else
              ...words.map((word) {
                return MiniWordTile(
                  controller: c,
                  word: word,
                  isDone: readIds.contains(word.id),
                  hintsHidden:
                      _hideStudyHints && !_revealedWordIds.contains(word.id),
                  onReveal: () => setState(() => _revealedWordIds.add(word.id)),
                  onPractice: () => _openWordPractice(word),
                  onWrite: () => _openWordWrite(word),
                );
              }),
          ],
        ),
      ),
    );
  }
}
