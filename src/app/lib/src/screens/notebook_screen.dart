import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../services/local_store.dart';
import '../services/notebook_page_renderer.dart';
import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/kanjivg_glyph_view.dart';

enum _NotebookMode { repeat, free }

enum _GuideMode { all, firstOnly, none }

/// Full-bleed Japanese practice notebook (renshuuchou / genkouyoushi).
/// Dedicates nearly 100% of the viewport to handwriting with a single slim,
/// collapsible 44px toolbar and all configuration tucked in a bottom sheet.
class PracticeNotebookScreen extends StatefulWidget {
  const PracticeNotebookScreen({
    super.key,
    required this.controller,
    this.initialBatch,
    this.initialItem,
    this.initialWord,
  });

  final AppController controller;
  final StudyBatch? initialBatch;
  final StudyItem? initialItem;
  final WordEntry? initialWord;

  @override
  State<PracticeNotebookScreen> createState() => _PracticeNotebookScreenState();
}

class _PracticeNotebookScreenState extends State<PracticeNotebookScreen> {
  _NotebookMode _mode = _NotebookMode.repeat;
  _GuideMode _guideMode = _GuideMode.firstOnly;
  bool _fullscreen = false;

  late List<StudyItem> _targetItems;
  late String _targetLabel;
  WordEntry? _activeWord;
  int _selectedItemIndex = 0;
  final Map<String, KanjiVgGlyph?> _glyphs = <String, KanjiVgGlyph?>{};

  late List<List<List<StrokePoint>>> _boxes;
  final List<int> _boxUndoHistory = <int>[];
  List<List<StrokePoint>> _freeStrokes = <List<StrokePoint>>[];
  bool _isDrawing = false;
  int _replayToken = 0;

  bool get _isWordSequence => _activeWord != null && _targetItems.length > 1;

  StudyItem? get _activeItem =>
      _targetItems.isEmpty ? null : _targetItems[_selectedItemIndex];

  List<StudyItem> _itemsForWord(WordEntry word) {
    final c = widget.controller;
    return WordDrill.morae(word.text)
        .map((mora) {
          final direct = c.moraLookup.studyItemForMora(mora);
          if (direct != null) return direct;
          if (mora == 'っ') return c.moraLookup.studyItemForMora('つ');
          if (mora == 'ッ') return c.moraLookup.studyItemForMora('ツ');
          return null;
        })
        .whereType<StudyItem>()
        .toList();
  }

  void _resetBoxesForCurrentTarget() {
    final count = _isWordSequence ? _targetItems.length * 2 : 8;
    _boxes = List<List<List<StrokePoint>>>.generate(
      count,
      (_) => <List<StrokePoint>>[],
    );
    _boxUndoHistory.clear();
  }

  @override
  void initState() {
    super.initState();
    _initTarget();
    _resetBoxesForCurrentTarget();
    _loadGlyphs();
  }

  void _initTarget() {
    final c = widget.controller;
    if (widget.initialItem != null) {
      _activeWord = null;
      _targetItems = <StudyItem>[widget.initialItem!];
      _targetLabel =
          '${widget.initialItem!.symbol} (${widget.initialItem!.reading})';
    } else if (widget.initialWord != null) {
      final w = widget.initialWord!;
      _activeWord = w;
      _targetItems = _itemsForWord(w);
      _targetLabel = '${w.text} (${w.translationFor(c.uiLocale)})';
    } else if (widget.initialBatch != null) {
      _activeWord = null;
      _targetItems = c.itemsForBatch(widget.initialBatch!);
      _targetLabel = widget.initialBatch!.titleFor(c.uiLocale);
    } else {
      _activeWord = null;
      final batch = c.activeBatch;
      _targetItems = c.itemsForBatch(batch);
      _targetLabel = batch.titleFor(c.uiLocale);
    }
    _selectedItemIndex = 0;
  }

  Future<void> _loadGlyphs() async {
    for (final item in _targetItems) {
      if (_glyphs.containsKey(item.id)) continue;
      final g = await widget.controller.loadGlyphForItem(item);
      if (!mounted) return;
      setState(() => _glyphs[item.id] = g);
    }
  }

  bool get _hasAnyInk => _mode == _NotebookMode.free
      ? _freeStrokes.isNotEmpty
      : _boxes.any((b) => b.isNotEmpty);

  void _addRows() {
    unawaited(HapticFeedback.selectionClick());
    final extra = _isWordSequence ? _targetItems.length : 6;
    setState(() {
      _boxes.addAll(
        List<List<List<StrokePoint>>>.generate(
          extra,
          (_) => <List<StrokePoint>>[],
        ),
      );
    });
  }

  void _clearPage() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      if (_mode == _NotebookMode.free) {
        _freeStrokes = <List<StrokePoint>>[];
      } else {
        _boxes = List<List<List<StrokePoint>>>.generate(
          _boxes.length,
          (_) => <List<StrokePoint>>[],
        );
        _boxUndoHistory.clear();
      }
    });
  }

  void _undoLastStroke() {
    unawaited(HapticFeedback.selectionClick());
    if (_mode == _NotebookMode.free) {
      if (_freeStrokes.isEmpty) return;
      setState(() {
        _freeStrokes = _freeStrokes.sublist(0, _freeStrokes.length - 1);
      });
      return;
    }
    while (_boxUndoHistory.isNotEmpty) {
      final idx = _boxUndoHistory.removeLast();
      if (idx >= 0 && idx < _boxes.length && _boxes[idx].isNotEmpty) {
        setState(() {
          _boxes[idx] = _boxes[idx].sublist(0, _boxes[idx].length - 1);
        });
        return;
      }
    }
  }

  Future<void> _savePage() async {
    if (!_hasAnyInk) return;
    final c = widget.controller;
    final title = _mode == _NotebookMode.free
        ? c.t('notebook.mode_free')
        : (_activeItem != null
            ? '${_activeItem!.symbol} (${_activeItem!.reading}) · $_targetLabel'
            : _targetLabel);
    final payload = _mode == _NotebookMode.free
        ? <List<List<StrokePoint>>>[
            _freeStrokes.map((s) => List<StrokePoint>.of(s)).toList(),
          ]
        : _boxes
            .map((box) => box.map((s) => List<StrokePoint>.of(s)).toList())
            .toList();
    await c.saveNotebookPage(title: title, boxes: payload);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(c.t('notebook.saved_toast'))),
    );
  }

  Future<void> _openSavedPages() async {
    final c = widget.controller;
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => ListenableBuilder(
        listenable: c,
        builder: (ctx, _) {
          final pages = c.savedNotebookPages;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    c.t('notebook.saved_pages',
                        <String, Object>{'count': pages.length}),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  if (c.unreadableNotebookCount > 0) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      c.t('notebook.unreadable_pages',
                          <String, Object>{'count': c.unreadableNotebookCount}),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.inkSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (pages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        c.t('notebook.saved_empty'),
                        style: TextStyle(
                          fontSize: 13.5,
                          color: palette.inkSecondary,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: pages.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final page = pages[idx];
                          final strokeCount = page.boxes
                              .fold<int>(0, (sum, b) => sum + b.length);
                          return ListTile(
                            tileColor: palette.sheetSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: palette.hairline),
                            ),
                            title: Text(page.title),
                            subtitle: Text(
                              '${page.savedAtUtc.toLocal().toString().substring(0, 16)} · $strokeCount',
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.inkSecondary,
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                if (page.boxes.length == 1 &&
                                    page.title == c.t('notebook.mode_free')) {
                                  _mode = _NotebookMode.free;
                                  _freeStrokes = page.boxes.first
                                      .map((s) => List<StrokePoint>.of(s))
                                      .toList();
                                } else {
                                  _mode = _NotebookMode.repeat;
                                  _boxes = page.boxes
                                      .map((b) => b
                                          .map((s) => List<StrokePoint>.of(s))
                                          .toList())
                                      .toList();
                                  if (_boxes.isEmpty) {
                                    _boxes =
                                        List<List<List<StrokePoint>>>.generate(
                                      8,
                                      (_) => <List<StrokePoint>>[],
                                    );
                                  }
                                  _boxUndoHistory.clear();
                                }
                              });
                              Navigator.of(ctx).pop();
                            },
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  tooltip: c.t('notebook.export_page'),
                                  icon: const Icon(Icons.ios_share_rounded),
                                  onPressed: () => _exportPage(page),
                                ),
                                IconButton(
                                  tooltip: c.t('notebook.delete_page'),
                                  icon:
                                      const Icon(Icons.delete_outline_rounded),
                                  onPressed: () =>
                                      c.deleteNotebookPage(page.id),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportPage(SavedNotebookPage page) async {
    final c = widget.controller;
    String message;
    try {
      final png = await NotebookPageRenderer.toPng(page);
      final saved = await FilePicker.saveFile(
        dialogTitle: c.t('notebook.export_page'),
        fileName: 'shirube-notebook-${page.id}.png',
        bytes: png,
        mimeType: 'image/png',
      );
      if (saved == null) return;
      message = c.t('notebook.export_success');
    } on DomainError catch (err) {
      message = c.errorText(err.code);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openCharacterPicker() async {
    final c = widget.controller;
    final palette = context.palette;
    var tab =
        _activeWord != null ? 'words' : (_activeItem?.script ?? 'hiragana');
    if (tab != 'hiragana' &&
        tab != 'katakana' &&
        tab != 'kanji' &&
        tab != 'words') {
      tab = 'hiragana';
    }
    var query = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final q = query.trim().toLowerCase();
          final allItems = c.catalog.items;
          final filteredItems = allItems.where((item) {
            if (q.isEmpty) return item.script == tab;
            final meaning = (item.meaningFor(c.uiLocale) ?? '').toLowerCase();
            return item.symbol.contains(q) ||
                item.reading.toLowerCase().contains(q) ||
                meaning.contains(q) ||
                item.onReadings.any((r) => r.toLowerCase().contains(q)) ||
                item.kunReadings.any((r) => r.toLowerCase().contains(q));
          }).toList();

          final filteredWords = c.content.words.where((w) {
            if (q.isEmpty) return true;
            return w.text.contains(q) ||
                w.reading.toLowerCase().contains(q) ||
                w.translationFor(c.uiLocale).toLowerCase().contains(q);
          }).toList();

          final viewHeight = MediaQuery.sizeOf(ctx).height;
          final keyboardInset = MediaQuery.viewInsetsOf(ctx).bottom;
          final maxAvailable = math.max(140.0, viewHeight - keyboardInset - 24);
          final sheetHeight = math.min(viewHeight * 0.85, maxAvailable);

          return Padding(
            padding: EdgeInsets.only(bottom: keyboardInset),
            child: SizedBox(
              height: sheetHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            autofocus: false,
                            decoration: InputDecoration(
                              hintText: c.t('notebook.search_hint'),
                              prefixIcon:
                                  const Icon(Icons.search_rounded, size: 20),
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onChanged: (v) => setSheetState(() => query = v),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: c.t('common.cancel'),
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (q.isEmpty) ...<Widget>[
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: <Widget>[
                            for (final (key, label) in <(String, String)>[
                              ('hiragana', c.t('home.hiragana')),
                              ('katakana', c.t('home.katakana')),
                              ('kanji', c.t('home.kanji')),
                              ('words', c.t('nav.words')),
                            ]) ...<Widget>[
                              ChoiceChip(
                                selected: tab == key,
                                label: Text(label),
                                onSelected: (_) =>
                                    setSheetState(() => tab = key),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (!_isWordSequence &&
                        _targetItems.length > 1 &&
                        q.isEmpty) ...<Widget>[
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _targetItems.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (_, i) => ChoiceChip(
                            selected: _selectedItemIndex == i,
                            label: Text(
                              '${_targetItems[i].symbol} ${_targetItems[i].reading}',
                              style: const TextStyle(
                                fontFamily: 'NotoSerifJP',
                                fontSize: 14,
                              ),
                            ),
                            onSelected: (_) {
                              setState(() {
                                _mode = _NotebookMode.repeat;
                                _activeWord = null;
                                _selectedItemIndex = i;
                                _replayToken += 1;
                              });
                              unawaited(c.playItemAudio(_targetItems[i]));
                              Navigator.of(ctx).pop();
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Expanded(
                      child: (tab == 'words' && q.isEmpty) ||
                              (q.isNotEmpty && filteredItems.isEmpty)
                          ? ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: filteredWords.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (_, idx) {
                                final w = filteredWords[idx];
                                return ListTile(
                                  dense: true,
                                  tileColor: palette.sheetSurface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(color: palette.hairline),
                                  ),
                                  title: Text(
                                    '${w.text}  (${w.reading})',
                                    style: const TextStyle(
                                      fontFamily: 'NotoSerifJP',
                                      fontSize: 16,
                                    ),
                                  ),
                                  subtitle: Text(
                                    w.translationFor(c.uiLocale),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: palette.inkSecondary,
                                    ),
                                  ),
                                  onTap: () {
                                    final items = _itemsForWord(w);
                                    if (items.isEmpty) return;
                                    setState(() {
                                      _mode = _NotebookMode.repeat;
                                      _activeWord = w;
                                      _targetItems = items;
                                      _targetLabel =
                                          '${w.text} (${w.translationFor(c.uiLocale)})';
                                      _selectedItemIndex = 0;
                                      _replayToken += 1;
                                      _resetBoxesForCurrentTarget();
                                    });
                                    unawaited(_loadGlyphs());
                                    unawaited(c.playWordAudio(w.id));
                                    Navigator.of(ctx).pop();
                                  },
                                );
                              },
                            )
                          : GridView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 76,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 0.92,
                              ),
                              itemCount: filteredItems.length,
                              itemBuilder: (_, idx) {
                                final item = filteredItems[idx];
                                final meaning = item.meaningFor(c.uiLocale);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    setState(() {
                                      _mode = _NotebookMode.repeat;
                                      _activeWord = null;
                                      _targetItems = <StudyItem>[item];
                                      _targetLabel =
                                          '${item.symbol} (${item.reading})';
                                      _selectedItemIndex = 0;
                                      _replayToken += 1;
                                      _resetBoxesForCurrentTarget();
                                    });
                                    unawaited(_loadGlyphs());
                                    unawaited(c.playItemAudio(item));
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: palette.sheetSurface,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: !_isWordSequence &&
                                                _activeItem?.id == item.id
                                            ? palette.accentIndigo
                                            : palette.hairline,
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: <Widget>[
                                        Text(
                                          item.symbol,
                                          style: TextStyle(
                                            fontFamily: 'NotoSerifJP',
                                            fontSize: 24,
                                            color: palette.inkPrimary,
                                          ),
                                        ),
                                        Text(
                                          meaning ?? item.reading,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: palette.inkSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openOptionsSheet() async {
    final c = widget.controller;
    final palette = context.palette;
    final activeItem = _activeItem;
    final activeGlyph = activeItem == null ? null : _glyphs[activeItem.id];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  c.t('notebook.options'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c.t('notebook.no_fsrs_note'),
                  style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
                ),
                const SizedBox(height: 14),
                SegmentedButton<_NotebookMode>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<_NotebookMode>>[
                    ButtonSegment<_NotebookMode>(
                      value: _NotebookMode.repeat,
                      label: Text(c.t('notebook.mode_repeat')),
                    ),
                    ButtonSegment<_NotebookMode>(
                      value: _NotebookMode.free,
                      label: Text(c.t('notebook.mode_free')),
                    ),
                  ],
                  selected: <_NotebookMode>{_mode},
                  onSelectionChanged: (v) {
                    setState(() => _mode = v.first);
                    setSheetState(() {});
                  },
                ),
                if (_mode == _NotebookMode.repeat) ...<Widget>[
                  const SizedBox(height: 12),
                  SegmentedButton<_GuideMode>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<_GuideMode>>[
                      ButtonSegment<_GuideMode>(
                        value: _GuideMode.all,
                        label: Text(c.t('notebook.guide_all')),
                      ),
                      ButtonSegment<_GuideMode>(
                        value: _GuideMode.firstOnly,
                        label: Text(c.t('notebook.guide_first')),
                      ),
                      ButtonSegment<_GuideMode>(
                        value: _GuideMode.none,
                        label: Text(c.t('notebook.guide_none')),
                      ),
                    ],
                    selected: <_GuideMode>{_guideMode},
                    onSelectionChanged: (v) {
                      setState(() => _guideMode = v.first);
                      setSheetState(() {});
                    },
                  ),
                ],
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.t('study.stylus_only')),
                  value: c.stylusOnly,
                  onChanged: (v) {
                    c.setStylusOnly(v);
                    setSheetState(() {});
                  },
                ),
                if (activeItem != null && activeGlyph != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.play_arrow_rounded),
                    title: Text(c.t('study.replay_strokes')),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      setState(() => _replayToken += 1);
                      _showStrokePreview(activeItem, activeGlyph);
                    },
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmark_add_outlined),
                  title: Text(c.t('notebook.save_page')),
                  enabled: _hasAnyInk,
                  onTap: _hasAnyInk
                      ? () {
                          Navigator.of(ctx).pop();
                          unawaited(_savePage());
                        }
                      : null,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmarks_outlined),
                  title: Text(
                    c.t('notebook.saved_pages',
                        <String, Object>{'count': c.savedNotebookPages.length}),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    unawaited(_openSavedPages());
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStrokePreview(StudyItem item, KanjiVgGlyph glyph) {
    final c = widget.controller;
    final palette = context.palette;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${item.symbol} (${item.reading})'),
        content: SizedBox(
          width: 220,
          height: 220,
          child: KanjiVgGlyphView(
            glyph: glyph,
            fallbackSymbol: item.symbol,
            size: 200,
            replayToken: _replayToken,
            strokeColor: palette.inkPrimary,
            animate: true,
            showStrokeOrder: true,
          ),
        ),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => c.playItemAudio(item),
            icon: const Icon(Icons.volume_up_rounded, size: 18),
            label: Text(c.t('study.replay_audio')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(c.t('common.cancel')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final activeItem = _activeItem;
    final activeGlyph = activeItem == null ? null : _glyphs[activeItem.id];
    final refStrokes = activeGlyph?.strokes ?? const <StrokePolyline>[];

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: palette.canvasBackground,
          body: SafeArea(
            child: Stack(
              children: <Widget>[
                Column(
                  children: <Widget>[
                    if (!_fullscreen) _buildSlimToolbar(c, palette, activeItem),
                    Expanded(
                      child: _mode == _NotebookMode.free
                          ? _FreeJapaneseSheet(
                              strokes: _freeStrokes,
                              stylusOnly: c.stylusOnly,
                              onStylusDetected: () => c.setStylusOnly(true),
                              onStrokeCompleted: (stroke) {
                                setState(() {
                                  _freeStrokes = <List<StrokePoint>>[
                                    ..._freeStrokes,
                                    stroke,
                                  ];
                                });
                              },
                            )
                          : _buildRepetitionSheet(c, palette, refStrokes),
                    ),
                  ],
                ),
                if (_fullscreen)
                  Positioned(
                    top: 8,
                    right: c.leftHanded ? null : 8,
                    left: c.leftHanded ? 8 : null,
                    child: Material(
                      color: palette.sheetSurface.withValues(alpha: 0.86),
                      shape: CircleBorder(
                        side: BorderSide(color: palette.hairline),
                      ),
                      child: IconButton(
                        tooltip: c.t('notebook.exit_fullscreen'),
                        onPressed: () => setState(() => _fullscreen = false),
                        icon: Icon(
                          Icons.fullscreen_exit_rounded,
                          size: 20,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSlimToolbar(
    AppController c,
    ShirubePalette palette,
    StudyItem? activeItem,
  ) {
    final targetPill = InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: _openCharacterPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: palette.sheetSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (_mode == _NotebookMode.free)
              Text(
                c.t('notebook.mode_free'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              )
            else if (_isWordSequence && _activeWord != null)
              Text(
                _activeWord!.text,
                style: TextStyle(
                  fontFamily: 'NotoSerifJP',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              )
            else if (activeItem != null) ...<Widget>[
              Text(
                activeItem.symbol,
                style: TextStyle(
                  fontFamily: 'NotoSerifJP',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                activeItem.reading,
                style: TextStyle(
                  fontSize: 12.5,
                  color: palette.inkSecondary,
                ),
              ),
            ],
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 18,
              color: palette.inkSecondary,
            ),
          ],
        ),
      ),
    );

    IconButton compactBtn({
      required String tooltip,
      required VoidCallback? onPressed,
      required IconData icon,
    }) =>
        IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 34, height: 36),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 19),
        );

    final actionButtons = <Widget>[
      if (_mode == _NotebookMode.repeat &&
          (_activeWord != null || activeItem != null))
        compactBtn(
          tooltip: c.t('study.replay_audio'),
          onPressed: () {
            if (_activeWord != null) {
              unawaited(c.playWordAudio(_activeWord!.id));
            } else if (activeItem != null) {
              unawaited(c.playItemAudio(activeItem));
            }
          },
          icon: Icons.volume_up_rounded,
        ),
      compactBtn(
        tooltip: c.t('study.undo_stroke'),
        onPressed: _hasAnyInk ? _undoLastStroke : null,
        icon: Icons.undo_rounded,
      ),
      compactBtn(
        tooltip: c.t('notebook.clear_page'),
        onPressed: _hasAnyInk ? _clearPage : null,
        icon: Icons.delete_sweep_outlined,
      ),
      compactBtn(
        tooltip: c.t('notebook.save_page'),
        onPressed: _hasAnyInk ? _savePage : null,
        icon: Icons.bookmark_add_outlined,
      ),
      compactBtn(
        tooltip: c.t('notebook.fullscreen'),
        onPressed: () => setState(() => _fullscreen = true),
        icon: Icons.fullscreen_rounded,
      ),
      compactBtn(
        tooltip: c.t('notebook.options'),
        onPressed: _openOptionsSheet,
        icon: Icons.tune_rounded,
      ),
    ];

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: palette.canvasBackground,
        border: Border(bottom: BorderSide(color: palette.hairline, width: 0.7)),
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            tooltip: widget.controller.t('common.back'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: targetPill,
              ),
            ),
          ),
          const SizedBox(width: 4),
          ...(c.leftHanded ? actionButtons.reversed : actionButtons),
        ],
      ),
    );
  }

  Widget _buildRepetitionSheet(
    AppController c,
    ShirubePalette palette,
    List<StrokePolyline> refStrokes,
  ) {
    final activeItem = _activeItem;
    final activeGlyph = activeItem == null ? null : _glyphs[activeItem.id];
    final isWord = _isWordSequence;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 700 ? 4 : 2;
        final cellWidth = constraints.maxWidth / cols;
        return SingleChildScrollView(
          physics: _isDrawing
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          child: Column(
            children: <Widget>[
              Wrap(
                spacing: 0,
                runSpacing: 0,
                children: <Widget>[
                  if (!isWord && activeItem != null)
                    _StrokeOrderModelCell(
                      size: cellWidth,
                      item: activeItem,
                      glyph: activeGlyph,
                      replayToken: _replayToken,
                      hintLabel: c.t('notebook.tap_demo_hint'),
                      onTap: () {
                        setState(() => _replayToken += 1);
                        unawaited(c.playItemAudio(activeItem));
                      },
                    ),
                  for (var i = 0; i < _boxes.length; i++)
                    Builder(builder: (context) {
                      final cellItem = isWord
                          ? _targetItems[i % _targetItems.length]
                          : activeItem;
                      final cellGlyph =
                          cellItem == null ? null : _glyphs[cellItem.id];
                      final cellRef =
                          cellGlyph?.strokes ?? const <StrokePolyline>[];
                      final showGhost = _guideMode == _GuideMode.all ||
                          (_guideMode == _GuideMode.firstOnly &&
                              (isWord ? i < _targetItems.length : i == 0));

                      return SizedBox(
                        width: cellWidth,
                        height: cellWidth,
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: CalligraphyCanvas(
                                sheetCell: true,
                                strokesNormalized: _boxes[i],
                                onStrokeCompleted: (stroke) {
                                  setState(() {
                                    _boxUndoHistory.add(i);
                                    _boxes[i] = <List<StrokePoint>>[
                                      ..._boxes[i],
                                      stroke,
                                    ];
                                  });
                                },
                                stylusOnly: c.stylusOnly,
                                onStylusDetected: () => c.setStylusOnly(true),
                                referenceStrokes: isWord ? cellRef : refStrokes,
                                showGhostHint: showGhost,
                                onDrawingChanged: (drawing) =>
                                    setState(() => _isDrawing = drawing),
                              ),
                            ),
                            if (isWord && cellItem != null)
                              Positioned(
                                top: 5,
                                left: 5,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(7),
                                  onTap: () {
                                    unawaited(c.playItemAudio(cellItem));
                                    if (cellGlyph != null) {
                                      setState(() => _replayToken += 1);
                                      _showStrokePreview(cellItem, cellGlyph);
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.sheetSurface
                                          .withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(7),
                                      border:
                                          Border.all(color: palette.hairline),
                                    ),
                                    child: Text(
                                      '${cellItem.symbol} ${cellItem.reading}',
                                      style: TextStyle(
                                        fontFamily: 'NotoSerifJP',
                                        fontSize: 11.5,
                                        color: palette.inkSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: TextButton.icon(
                  onPressed: _addRows,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(c.t('notebook.add_row')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// First cell of the repetition sheet: shows animated KanjiVG stroke order
/// (numbered badges + directional arrows) over the same Japanese practice grid.
/// Tapping replays the stroke animation and audio.
class _StrokeOrderModelCell extends StatelessWidget {
  const _StrokeOrderModelCell({
    required this.size,
    required this.item,
    required this.glyph,
    required this.replayToken,
    required this.hintLabel,
    required this.onTap,
  });

  final double size;
  final StudyItem item;
  final KanjiVgGlyph? glyph;
  final int replayToken;
  final String hintLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: palette.sheetSurface,
          border: Border.all(color: palette.hairline, width: 0.6),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned.fill(
              child: CustomPaint(
                painter: _CellCrossPainter(color: palette.guideLine),
              ),
            ),
            KanjiVgGlyphView(
              glyph: glyph,
              fallbackSymbol: item.symbol,
              size: size * 0.88,
              animate: true,
              replayToken: replayToken,
              strokeColor: palette.inkPrimary,
              showStrokeOrder: true,
            ),
            Positioned(
              left: 6,
              bottom: 4,
              child: Text(
                hintLabel,
                style: TextStyle(
                  fontSize: 10.5,
                  color: palette.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CellCrossPainter extends CustomPainter {
  const _CellCrossPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.8;
    final halfW = size.width / 2;
    final halfH = size.height / 2;
    for (var p = 8.0; p < size.height - 8.0; p += 10.0) {
      canvas.drawLine(
        Offset(halfW, p),
        Offset(halfW, math.min(p + 5.0, size.height - 8.0)),
        paint,
      );
    }
    for (var p = 8.0; p < size.width - 8.0; p += 10.0) {
      canvas.drawLine(
        Offset(p, halfH),
        Offset(math.min(p + 5.0, size.width - 8.0), halfH),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CellCrossPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 100% edge-to-edge continuous Japanese genkouyoushi sheet for free writing.
class _FreeJapaneseSheet extends StatefulWidget {
  const _FreeJapaneseSheet({
    required this.strokes,
    required this.stylusOnly,
    required this.onStylusDetected,
    required this.onStrokeCompleted,
  });

  final List<List<StrokePoint>> strokes;
  final bool stylusOnly;
  final VoidCallback onStylusDetected;
  final ValueChanged<List<StrokePoint>> onStrokeCompleted;

  @override
  State<_FreeJapaneseSheet> createState() => _FreeJapaneseSheetState();
}

class _FreeJapaneseSheetState extends State<_FreeJapaneseSheet> {
  List<StrokePoint> _active = <StrokePoint>[];
  int? _pointerId;

  bool _accepts(PointerDeviceKind kind) {
    if (kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus) {
      return true;
    }
    if (widget.stylusOnly) return false;
    return kind == PointerDeviceKind.touch ||
        kind == PointerDeviceKind.mouse ||
        kind == PointerDeviceKind.trackpad;
  }

  double _pressure(PointerEvent e) {
    final isStylus = e.kind == PointerDeviceKind.stylus ||
        e.kind == PointerDeviceKind.invertedStylus;
    if (!isStylus) return 0.5;
    final range = e.pressureMax - e.pressureMin;
    if (!range.isFinite || range <= 0) {
      return e.pressure.isFinite && e.pressure > 0
          ? e.pressure.clamp(0.0, 1.0).toDouble()
          : 0.5;
    }
    return ((e.pressure - e.pressureMin) / range).clamp(0.0, 1.0).toDouble();
  }

  StrokePoint _norm(Offset pos, Size size, double pressure) {
    if (size.width <= 0 || size.height <= 0) return const StrokePoint(0, 0);
    return StrokePoint.withPressure(
      (pos.dx / size.width * 1000.0).clamp(0.0, 1000.0),
      (pos.dy / size.height * 1000.0).clamp(0.0, 1000.0),
      pressure,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (e.kind == PointerDeviceKind.stylus ||
                e.kind == PointerDeviceKind.invertedStylus) {
              if (!widget.stylusOnly) widget.onStylusDetected();
            }
            if (!_accepts(e.kind) || _pointerId != null) return;
            _pointerId = e.pointer;
            setState(() {
              _active = <StrokePoint>[
                _norm(e.localPosition, size, _pressure(e)),
              ];
            });
          },
          onPointerMove: (e) {
            if (e.pointer != _pointerId) return;
            final pt = _norm(e.localPosition, size, _pressure(e));
            if (_active.isNotEmpty && _active.last.distanceTo(pt) < 1.5) return;
            setState(() => _active = <StrokePoint>[..._active, pt]);
          },
          onPointerUp: (e) {
            if (e.pointer != _pointerId) return;
            final done = List<StrokePoint>.unmodifiable(_active);
            _pointerId = null;
            setState(() => _active = <StrokePoint>[]);
            if (done.length >= 2) widget.onStrokeCompleted(done);
          },
          onPointerCancel: (e) {
            if (e.pointer != _pointerId) return;
            _pointerId = null;
            setState(() => _active = <StrokePoint>[]);
          },
          child: CustomPaint(
            size: size,
            painter: _GenkouyoushiPainter(
              palette: palette,
              strokes: widget.strokes,
              active: _active,
            ),
          ),
        );
      },
    );
  }
}

class _GenkouyoushiPainter extends CustomPainter {
  const _GenkouyoushiPainter({
    required this.palette,
    required this.strokes,
    required this.active,
  });

  final ShirubePalette palette;
  final List<List<StrokePoint>> strokes;
  final List<StrokePoint> active;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw authentic Japanese squared notebook grid across 100% of the sheet.
    final cell = math.max(72.0, math.min(size.width / 4, 110.0));
    final major = Paint()
      ..color = palette.hairline
      ..strokeWidth = 0.8;
    final minor = Paint()
      ..color = palette.guideLine.withValues(alpha: 0.45)
      ..strokeWidth = 0.6;

    for (var x = 0.0; x <= size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), major);
      final mid = x + cell / 2;
      if (mid < size.width) {
        _dashedVertical(canvas, mid, size.height, minor);
      }
    }
    for (var y = 0.0; y <= size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), major);
      final mid = y + cell / 2;
      if (mid < size.height) {
        _dashedHorizontal(canvas, mid, size.width, minor);
      }
    }

    final sx = size.width / 1000.0;
    final sy = size.height / 1000.0;
    const baseWidth = 4.2;
    final paint = Paint()
      ..color = palette.strokeUser
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = baseWidth;

    void drawStroke(List<StrokePoint> pts) {
      if (pts.length < 2) return;
      final varied = pts.any((p) => (p.pressure - 0.5).abs() > 0.04);
      if (!varied) {
        final path = Path()..moveTo(pts.first.x * sx, pts.first.y * sy);
        for (var i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].x * sx, pts[i].y * sy);
        }
        canvas.drawPath(path, paint);
        return;
      }
      final seg = Paint()
        ..color = palette.strokeUser
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (var i = 1; i < pts.length; i++) {
        final a = pts[i - 1];
        final b = pts[i];
        seg.strokeWidth =
            baseWidth * (0.55 + ((a.pressure + b.pressure) * 0.45));
        canvas.drawLine(
          Offset(a.x * sx, a.y * sy),
          Offset(b.x * sx, b.y * sy),
          seg,
        );
      }
    }

    for (final s in strokes) {
      drawStroke(s);
    }
    drawStroke(active);
  }

  void _dashedVertical(Canvas c, double x, double h, Paint p) {
    for (var y = 4.0; y < h; y += 10.0) {
      c.drawLine(Offset(x, y), Offset(x, math.min(y + 4.0, h)), p);
    }
  }

  void _dashedHorizontal(Canvas c, double y, double w, Paint p) {
    for (var x = 4.0; x < w; x += 10.0) {
      c.drawLine(Offset(x, y), Offset(math.min(x + 4.0, w), y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _GenkouyoushiPainter oldDelegate) => true;
}
