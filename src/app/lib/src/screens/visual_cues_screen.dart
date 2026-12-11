import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/kanjivg_glyph_view.dart';
import '../widgets/mnemonic_visual_overlay.dart';
import 'kana_sprint_screen.dart';

/// Dedicated full-stage screen for browsing, flipping (illustration <-> plain
/// kana), listening to, and customizing visual hints for every Kana.
class VisualCuesScreen extends StatefulWidget {
  const VisualCuesScreen({
    super.key,
    required this.controller,
    this.initialScript = 'hiragana',
    this.initialItemId,
    this.initialBatch,
  });

  final AppController controller;
  final String initialScript;
  final String? initialItemId;
  final StudyBatch? initialBatch;

  @override
  State<VisualCuesScreen> createState() => _VisualCuesScreenState();
}

class _VisualCuesScreenState extends State<VisualCuesScreen> {
  late String _script;
  bool _studiedOnly = false;
  int _selectedIndex = 0;
  bool _showIllustration = true;
  int _replayToken = 0;
  KanjiVgGlyph? _glyph;
  String? _loadedItemId;

  @override
  void initState() {
    super.initState();
    _script = widget.initialBatch?.script ?? widget.initialScript;
    final studied = _studiedItemsFor(_script);
    _studiedOnly = widget.initialBatch == null &&
        widget.initialItemId == null &&
        studied.isNotEmpty;
    final items = _visibleItems();
    if (widget.initialItemId != null) {
      final idx = items.indexWhere((i) => i.id == widget.initialItemId);
      if (idx != -1) _selectedIndex = idx;
    }
    if (items.isNotEmpty) {
      unawaited(_loadGlyph(items[_selectedIndex], playAudio: false));
    }
  }

  List<StudyItem> _allBasicFor(String script) => widget.controller.catalog.items
      .where((i) =>
          i.script == script &&
          MnemonicVisualOverlay.hasCustomIllustration(i.symbol))
      .toList();

  List<StudyItem> _studiedItemsFor(String script) {
    final studiedIds =
        widget.controller.studiedKanaItems.map((i) => i.id).toSet();
    return _allBasicFor(script)
        .where((i) => studiedIds.contains(i.id))
        .toList();
  }

  List<StudyItem> _visibleItems() {
    if (widget.initialBatch != null) {
      return widget.controller.itemsForBatch(widget.initialBatch!);
    }
    return _studiedOnly ? _studiedItemsFor(_script) : _allBasicFor(_script);
  }

  Future<void> _loadGlyph(StudyItem item, {required bool playAudio}) async {
    _loadedItemId = item.id;
    final loaded = await widget.controller.loadGlyphForItem(item);
    if (!mounted || _loadedItemId != item.id) return;
    setState(() => _glyph = loaded);
    if (playAudio) {
      await widget.controller.playItemAudio(item);
    }
  }

  void _selectIndex(int index, List<StudyItem> items) {
    if (items.isEmpty) return;
    final clamped = index.clamp(0, items.length - 1);
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _selectedIndex = clamped;
      _showIllustration = true;
      _replayToken += 1;
    });
    unawaited(_loadGlyph(items[clamped], playAudio: true));
  }

  Future<void> _editHint(StudyItem item) async {
    final c = widget.controller;
    final ctrl = TextEditingController(text: c.mnemonicForItem(item));
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${c.t('mnemonic.edit_title')} (${item.symbol})'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: c.t('mnemonic.edit_hint'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(c.t('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(c.t('mnemonic.save')),
          ),
        ],
      ),
    );
    if (saved == true && ctrl.text.trim().isNotEmpty) {
      await c.saveCustomMnemonic(itemId: item.id, text: ctrl.text);
      if (mounted) setState(() {});
    }
    ctrl.dispose();
  }

  void _openSprint() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => KanaSprintScreen(
          controller: widget.controller,
          initialScope: _script == 'katakana'
              ? KanaSprintScope.katakana
              : KanaSprintScope.hiragana,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final items = _visibleItems();
    final allCount = _allBasicFor(_script).length;
    final safeIdx =
        items.isEmpty ? 0 : _selectedIndex.clamp(0, items.length - 1);
    final current = items.isEmpty ? null : items[safeIdx];
    final screenSize = MediaQuery.sizeOf(context);
    final compactAppBar =
        screenSize.height < 520 && screenSize.width > screenSize.height;

    if (current != null && _loadedItemId != current.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadGlyph(current, playAudio: false));
      });
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
        title: Text(
          widget.initialBatch != null
              ? widget.initialBatch!.titleFor(c.uiLocale)
              : c.t('cues.title'),
        ),
        actions: <Widget>[
          TextButton.icon(
            onPressed: _openSprint,
            icon: const Icon(Icons.menu_book_rounded, size: 18),
            label: Text(c.t('sprint.short')),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxHeight < 520 &&
                constraints.maxWidth > constraints.maxHeight;
            final filterRow = widget.initialBatch != null
                ? const SizedBox.shrink()
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: <ButtonSegment<String>>[
                          ButtonSegment<String>(
                            value: 'hiragana',
                            label: Text(c.t('home.hiragana')),
                          ),
                          ButtonSegment<String>(
                            value: 'katakana',
                            label: Text(c.t('home.katakana')),
                          ),
                        ],
                        selected: <String>{_script},
                        onSelectionChanged: (next) {
                          setState(() {
                            _script = next.first;
                            _selectedIndex = 0;
                            _loadedItemId = null;
                          });
                        },
                      ),
                      ChoiceChip(
                        label: Text(c.t('cues.studied_only')),
                        selected: _studiedOnly,
                        onSelected: (_) => setState(() {
                          _studiedOnly = true;
                          _selectedIndex = 0;
                          _loadedItemId = null;
                        }),
                      ),
                      ChoiceChip(
                        label: Text(c.t('cues.all_script',
                            <String, Object>{'count': allCount})),
                        selected: !_studiedOnly,
                        onSelected: (_) => setState(() {
                          _studiedOnly = false;
                          _selectedIndex = 0;
                          _loadedItemId = null;
                        }),
                      ),
                    ],
                  );

            if (current == null) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    filterRow,
                    const Spacer(),
                    Icon(
                      Icons.auto_stories_rounded,
                      size: 48,
                      color: palette.inkSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      c.t('cues.empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: FilledButton(
                        onPressed: () => setState(() {
                          _studiedOnly = false;
                          _selectedIndex = 0;
                          _loadedItemId = null;
                        }),
                        child: Text(c.t('cues.all_script',
                            <String, Object>{'count': allCount})),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              );
            }

            final stageSize = isLandscape
                ? math
                    .min(constraints.maxHeight - 104,
                        constraints.maxWidth * 0.36)
                    .clamp(124.0, 196.0)
                : math
                    .min(constraints.maxWidth - 72, 236.0)
                    .clamp(168.0, 236.0);

            final stageCard = Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                GestureDetector(
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    setState(() => _showIllustration = !_showIllustration);
                  },
                  child: Container(
                    width: stageSize,
                    height: stageSize,
                    decoration: BoxDecoration(
                      color: palette.sheetSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _showIllustration
                            ? palette.accentIndigo.withValues(alpha: 0.55)
                            : palette.hairline,
                        width: _showIllustration ? 1.5 : 1,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        MnemonicVisualOverlay(
                          symbol: current.symbol,
                          size: stageSize * 0.82,
                          visible: _showIllustration,
                        ),
                        KanjiVgGlyphView(
                          glyph: _glyph,
                          fallbackSymbol: current.symbol,
                          size: stageSize * 0.82,
                          replayToken: _replayToken,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  c.t('cues.tap_to_flip'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.inkSecondary,
                  ),
                ),
              ],
            );

            final detailBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: palette.accentIndigo.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        current.reading,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: c.t('study.replay_audio'),
                      onPressed: () => c.playItemAudio(current),
                      icon: const Icon(Icons.volume_up_rounded, size: 20),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: () => setState(
                          () => _showIllustration = !_showIllustration),
                      icon: Icon(
                        _showIllustration
                            ? Icons.visibility_off_rounded
                            : Icons.brush_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _showIllustration
                            ? c.t('study.cue_toggle_hide')
                            : c.t('study.cue_toggle_show'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.sheetSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          c.mnemonicForItem(current),
                          style: TextStyle(
                            fontSize: 15.5,
                            height: 1.48,
                            color: palette.inkPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: c.t('mnemonic.edit_title'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _editHint(current),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: safeIdx > 0
                            ? () => _selectIndex(safeIdx - 1, items)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        label: Text(c.t('lesson.back')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${safeIdx + 1}/${items.length}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: safeIdx + 1 < items.length
                            ? () => _selectIndex(safeIdx + 1, items)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        label: Text(c.t('study.next_step')),
                      ),
                    ),
                  ],
                ),
              ],
            );

            final strip = SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = index == safeIdx;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _selectIndex(index, items),
                    child: Container(
                      width: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.accentIndigo.withValues(alpha: 0.22)
                            : palette.sheetSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? palette.accentIndigo
                              : palette.hairline,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        item.symbol,
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 22,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );

            if (isLandscape) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          Center(child: stageCard),
                          const SizedBox(width: 16),
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  filterRow,
                                  if (widget.initialBatch == null)
                                    const SizedBox(height: 10),
                                  detailBlock,
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    strip,
                  ],
                ),
              );
            }

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            filterRow,
                            if (widget.initialBatch == null)
                              const SizedBox(height: 14),
                            Center(child: stageCard),
                            const SizedBox(height: 16),
                            detailBlock,
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                      decoration: BoxDecoration(
                        color: palette.sheetSurface,
                        border:
                            Border(top: BorderSide(color: palette.hairline)),
                      ),
                      child: strip,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
