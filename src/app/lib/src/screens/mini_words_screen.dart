import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/word_drill_view.dart';

class MiniWordsScreen extends StatefulWidget {
  const MiniWordsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MiniWordsScreen> createState() => _MiniWordsScreenState();
}

enum _Open { practice, draw }

enum _WordFilter { all, todo, done }

class _MiniWordsScreenState extends State<MiniWordsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _WordFilter _filter = _WordFilter.all;

  String? _openWordId;
  _Open? _open;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _isDrawing = false;
  WordDrill? _drill;
  bool? _answered;
  int _drillCount = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggle(WordEntry word, _Open open) => setState(() {
        final closing = _openWordId == word.id && _open == open;
        _openWordId = closing ? null : word.id;
        _open = closing ? null : open;
        _strokes = <List<StrokePoint>>[];
        _answered = null;
        _drill = open == _Open.practice && !closing
            ? widget.controller.wordDrill(word)
            : null;
        _drillCount++;
        if (_drill?.kind == WordDrillKind.listen) {
          widget.controller.playWordAudio(word.id);
        }
      });

  Future<void> _answer(WordEntry word, bool correct) async {
    if (correct) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
    setState(() => _answered = correct);
    await widget.controller.recordWordAnswer(word, correct: correct);
  }

  void _nextDrill(WordEntry word) => setState(() {
        _answered = null;
        _drill = widget.controller.wordDrill(word);
        _drillCount++;
        if (_drill!.kind == WordDrillKind.listen) {
          widget.controller.playWordAudio(word.id);
        }
      });

  void _undoStroke() {
    if (_strokes.isEmpty) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _strokes = _strokes.sublist(0, _strokes.length - 1);
    });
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

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final readIds = c.readWordIds;
    final allWords = c.unlockedMiniWords;
    final words = _applyFilters(allWords, readIds, c.uiLocale);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          physics: _isDrawing
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            Text(
              c.t('study.mini_words_title'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 16),
            if (allWords.length >= 6) ...<Widget>[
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
                    segments: <ButtonSegment<_WordFilter>>[
                      ButtonSegment<_WordFilter>(
                        value: _WordFilter.all,
                        label: Text(c.t('words.filter_all')),
                      ),
                      ButtonSegment<_WordFilter>(
                        value: _WordFilter.todo,
                        label: Text(c.t('words.filter_todo')),
                      ),
                      ButtonSegment<_WordFilter>(
                        value: _WordFilter.done,
                        label: Text(c.t('words.filter_done')),
                      ),
                    ],
                    selected: <_WordFilter>{_filter},
                    onSelectionChanged: (next) =>
                        setState(() => _filter = next.first),
                  );
                  if (constraints.maxWidth >= 560) {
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
              const SizedBox(height: 12),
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
                final open = _openWordId == word.id ? _open : null;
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
                        children: <Widget>[
                          Text(
                            word.text,
                            style: TextStyle(
                              fontFamily: 'NotoSerifJP',
                              fontSize: 28,
                              color: palette.inkPrimary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  word.translationFor(c.uiLocale),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: palette.inkPrimary,
                                  ),
                                ),
                                Text(
                                  word.reading,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: palette.inkSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => c.playWordAudio(word.id),
                            icon: const Icon(Icons.volume_up_rounded),
                          ),
                          if (readIds.contains(word.id))
                            Tooltip(
                              message: c.t('words.read_done'),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(Icons.check_circle_rounded,
                                    color: palette.strokeOverlayMatch),
                              ),
                            ),
                          IconButton(
                            tooltip: c.t('words.practice'),
                            onPressed: () => _toggle(word, _Open.practice),
                            icon: Icon(open == _Open.practice
                                ? Icons.close_rounded
                                : Icons.quiz_outlined),
                          ),
                          IconButton(
                            tooltip: c.t('words.draw'),
                            onPressed: () => _toggle(word, _Open.draw),
                            icon: Icon(open == _Open.draw
                                ? Icons.close_rounded
                                : Icons.edit_rounded),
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
                                      fontSize: 18,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    example.reading,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: palette.inkSecondary),
                                  ),
                                  Text(
                                    example.translationFor(c.uiLocale),
                                    style: TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                        color: palette.inkSecondary),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: c.t('lesson.listen'),
                              onPressed: () =>
                                  c.playSentenceAudio(example.audio),
                              icon: Icon(Icons.record_voice_over_outlined,
                                  size: 20, color: palette.inkSecondary),
                            ),
                          ],
                        ),
                      ],
                      if (open == _Open.practice && _drill != null) ...<Widget>[
                        const SizedBox(height: 16),
                        WordDrillView(
                          key: ValueKey<int>(_drillCount),
                          controller: c,
                          word: word,
                          drill: _drill!,
                          answered: _answered,
                          onAnswer: (right) => _answer(word, right),
                        ),
                        if (_answered != null) ...<Widget>[
                          const SizedBox(height: 16),
                          WordDrillFeedback(
                            controller: c,
                            word: word,
                            drill: _drill!,
                            answered: _answered!,
                            onNext: () => _nextDrill(word),
                          ),
                        ],
                      ],
                      if (open == _Open.draw) ...<Widget>[
                        const SizedBox(height: 12),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: CalligraphyCanvas(
                              strokesNormalized: _strokes,
                              onStrokeCompleted: (s) => setState(() =>
                                  _strokes = <List<StrokePoint>>[
                                    ..._strokes,
                                    s
                                  ]),
                              stylusOnly: c.stylusOnly,
                              onStylusDetected: () => c.setStylusOnly(true),
                              onDrawingChanged: (d) =>
                                  setState(() => _isDrawing = d),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            IconButton.outlined(
                              tooltip: c.t('study.undo_stroke'),
                              onPressed: _strokes.isEmpty ? null : _undoStroke,
                              icon: const Icon(Icons.undo_rounded, size: 18),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => setState(
                                  () => _strokes = <List<StrokePoint>>[]),
                              child: Text(c.t('study.clear_canvas')),
                            ),
                          ],
                        ),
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
