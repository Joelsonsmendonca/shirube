import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/kanjivg_glyph_view.dart';

enum _NotebookMode { repeat, free }

enum _GuideMode { all, firstOnly, none }

/// Free calligraphy practice notebook (renshuuchou) — zero FSRS pressure,
/// unlimited repetition squares, optional KanjiVG guides & stroke replay,
/// and opt-in local page saving.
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

  late List<StudyItem> _targetItems;
  late String _targetLabel;
  int _selectedItemIndex = 0;
  final Map<String, KanjiVgGlyph?> _glyphs = <String, KanjiVgGlyph?>{};

  late List<List<List<StrokePoint>>> _boxes;
  int _activeBoxIndex = 0;
  bool _isDrawing = false;
  int _replayToken = 0;

  StudyItem? get _activeItem =>
      _targetItems.isEmpty ? null : _targetItems[_selectedItemIndex];

  @override
  void initState() {
    super.initState();
    _initTarget();
    _boxes = List<List<List<StrokePoint>>>.generate(
      4,
      (_) => <List<StrokePoint>>[],
    );
    _loadGlyphs();
  }

  void _initTarget() {
    final c = widget.controller;
    if (widget.initialItem != null) {
      _targetItems = <StudyItem>[widget.initialItem!];
      _targetLabel =
          '${widget.initialItem!.symbol} (${widget.initialItem!.reading})';
    } else if (widget.initialWord != null) {
      final w = widget.initialWord!;
      final moras = WordDrill.morae(w.text);
      _targetItems = moras
          .map(c.moraLookup.studyItemForMora)
          .whereType<StudyItem>()
          .toList();
      _targetLabel = '${w.text} (${w.translationFor(c.uiLocale)})';
    } else if (widget.initialBatch != null) {
      _targetItems = c.itemsForBatch(widget.initialBatch!);
      _targetLabel = widget.initialBatch!.titleFor(c.uiLocale);
    } else {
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

  void _addBoxes() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _boxes.addAll(
        List<List<List<StrokePoint>>>.generate(
          4,
          (_) => <List<StrokePoint>>[],
        ),
      );
    });
  }

  void _clearPage() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _boxes = List<List<List<StrokePoint>>>.generate(
        _boxes.length,
        (_) => <List<StrokePoint>>[],
      );
      _activeBoxIndex = 0;
    });
  }

  void _clearBox(int index) {
    if (index < 0 || index >= _boxes.length) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _boxes[index] = <List<StrokePoint>>[];
    });
  }

  void _undoBoxStroke(int index) {
    if (index < 0 || index >= _boxes.length || _boxes[index].isEmpty) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _boxes[index] = _boxes[index].sublist(0, _boxes[index].length - 1);
    });
  }

  bool get _hasAnyInk => _boxes.any((b) => b.isNotEmpty);

  Future<void> _savePage() async {
    if (!_hasAnyInk) return;
    final c = widget.controller;
    final title =
        _mode == _NotebookMode.free ? c.t('notebook.mode_free') : _targetLabel;
    await c.saveNotebookPage(
      title: title,
      boxes: _boxes
          .map((box) => box.map((s) => List<StrokePoint>.of(s)).toList())
          .toList(),
    );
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
                                _boxes = page.boxes
                                    .map((b) => b
                                        .map((s) => List<StrokePoint>.of(s))
                                        .toList())
                                    .toList();
                                if (_boxes.isEmpty) {
                                  _boxes =
                                      List<List<List<StrokePoint>>>.generate(
                                    4,
                                    (_) => <List<StrokePoint>>[],
                                  );
                                }
                                _targetLabel = page.title;
                              });
                              Navigator.of(ctx).pop();
                            },
                            trailing: IconButton(
                              tooltip: c.t('notebook.delete_page'),
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => c.deleteNotebookPage(page.id),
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

  Future<void> _pickTarget() async {
    final c = widget.controller;
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                c.t('notebook.pick_target'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: c.catalog.batches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final batch = c.catalog.batches[idx];
                    final items = c.itemsForBatch(batch);
                    return ListTile(
                      tileColor: palette.sheetSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: palette.hairline),
                      ),
                      title: Text(batch.titleFor(c.uiLocale)),
                      subtitle: Text(
                        items.map((i) => i.symbol).join('  '),
                        style: const TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 16,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _mode = _NotebookMode.repeat;
                          _targetItems = items;
                          _targetLabel = batch.titleFor(c.uiLocale);
                          _selectedItemIndex = 0;
                        });
                        unawaited(_loadGlyphs());
                        Navigator.of(ctx).pop();
                      },
                    );
                  },
                ),
              ),
            ],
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
          appBar: AppBar(
            title: Text(c.t('notebook.title')),
            actions: <Widget>[
              IconButton(
                tooltip: c.t('notebook.saved_pages',
                    <String, Object>{'count': c.savedNotebookPages.length}),
                onPressed: _openSavedPages,
                icon: Badge(
                  isLabelVisible: c.savedNotebookPages.isNotEmpty,
                  label: Text('${c.savedNotebookPages.length}'),
                  child: const Icon(Icons.bookmarks_outlined, size: 20),
                ),
              ),
              IconButton(
                tooltip: c.t('notebook.save_page'),
                onPressed: _hasAnyInk ? _savePage : null,
                icon: const Icon(Icons.bookmark_add_outlined, size: 20),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: OutlinedButton.icon(
                  onPressed: () => c.setStylusOnly(!c.stylusOnly),
                  icon: Icon(
                    c.stylusOnly ? Icons.edit_rounded : Icons.touch_app_rounded,
                    size: 16,
                  ),
                  label: Text(
                    c.stylusOnly
                        ? c.t('study.stylus_only')
                        : c.t('study.finger_mode'),
                  ),
                ),
              ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: SingleChildScrollView(
                physics: _isDrawing
                    ? const NeverScrollableScrollPhysics()
                    : const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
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
                          onSelectionChanged: (v) =>
                              setState(() => _mode = v.first),
                        ),
                        Text(
                          c.t('notebook.no_fsrs_note'),
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_mode == _NotebookMode.repeat) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.sheetSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    _targetLabel,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _pickTarget,
                                  icon: const Icon(Icons.swap_horiz_rounded,
                                      size: 16),
                                  label: Text(c.t('notebook.pick_target')),
                                ),
                              ],
                            ),
                            if (_targetItems.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  for (var i = 0; i < _targetItems.length; i++)
                                    ChoiceChip(
                                      selected: _selectedItemIndex == i,
                                      label: Text(
                                        '${_targetItems[i].symbol}  ${_targetItems[i].reading}',
                                        style: const TextStyle(
                                          fontFamily: 'NotoSerifJP',
                                          fontSize: 15,
                                        ),
                                      ),
                                      onSelected: (_) {
                                        setState(() => _selectedItemIndex = i);
                                        unawaited(
                                          c.playItemAudio(_targetItems[i]),
                                        );
                                      },
                                    ),
                                  if (activeItem != null)
                                    IconButton.outlined(
                                      tooltip: c.t('study.replay_audio'),
                                      onPressed: () =>
                                          c.playItemAudio(activeItem),
                                      icon: const Icon(Icons.volume_up_rounded,
                                          size: 18),
                                    ),
                                  if (activeItem != null && activeGlyph != null)
                                    IconButton.outlined(
                                      tooltip: c.t('study.replay_strokes'),
                                      onPressed: () {
                                        setState(() => _replayToken += 1);
                                        _showStrokePreview(
                                            activeItem, activeGlyph);
                                      },
                                      icon: const Icon(Icons.play_arrow_rounded,
                                          size: 18),
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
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
                              onSelectionChanged: (v) =>
                                  setState(() => _guideMode = v.first),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = _mode == _NotebookMode.free
                            ? (constraints.maxWidth >= 700 ? 2 : 1)
                            : (constraints.maxWidth >= 700 ? 4 : 2);
                        const spacing = 12.0;
                        final boxWidth =
                            (constraints.maxWidth - (cols - 1) * spacing) /
                                cols;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: <Widget>[
                            for (var i = 0; i < _boxes.length; i++)
                              SizedBox(
                                width: boxWidth,
                                child: Column(
                                  children: <Widget>[
                                    CalligraphyCanvas(
                                      strokesNormalized: _boxes[i],
                                      onStrokeCompleted: (stroke) {
                                        setState(() {
                                          _activeBoxIndex = i;
                                          _boxes[i] = <List<StrokePoint>>[
                                            ..._boxes[i],
                                            stroke,
                                          ];
                                        });
                                      },
                                      stylusOnly: c.stylusOnly,
                                      onStylusDetected: () =>
                                          c.setStylusOnly(true),
                                      referenceStrokes:
                                          _mode == _NotebookMode.repeat
                                              ? refStrokes
                                              : const <StrokePolyline>[],
                                      showGhostHint: _mode ==
                                              _NotebookMode.repeat &&
                                          (_guideMode == _GuideMode.all ||
                                              (_guideMode ==
                                                      _GuideMode.firstOnly &&
                                                  i == 0)),
                                      onDrawingChanged: (drawing) => setState(
                                        () {
                                          _isDrawing = drawing;
                                          if (drawing) _activeBoxIndex = i;
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: c.leftHanded
                                          ? MainAxisAlignment.start
                                          : MainAxisAlignment.end,
                                      children: <Widget>[
                                        if (_boxes[i].isNotEmpty) ...<Widget>[
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: c.t('study.undo_stroke'),
                                            onPressed: () => _undoBoxStroke(i),
                                            icon: const Icon(
                                              Icons.undo_rounded,
                                              size: 16,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => _clearBox(i),
                                            child: Text(
                                              c.t('notebook.clear_box'),
                                              style:
                                                  const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: c.leftHanded
                          ? WrapAlignment.start
                          : WrapAlignment.end,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: _addBoxes,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(c.t('notebook.add_row')),
                        ),
                        OutlinedButton.icon(
                          onPressed: _hasAnyInk ? _clearPage : null,
                          icon:
                              const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: Text(c.t('notebook.clear_page')),
                        ),
                        if (_activeBoxIndex >= 0 &&
                            _activeBoxIndex < _boxes.length &&
                            _boxes[_activeBoxIndex].isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => _undoBoxStroke(_activeBoxIndex),
                            icon: const Icon(Icons.undo_rounded, size: 18),
                            label: Text(c.t('study.undo_stroke')),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
