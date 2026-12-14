import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/kanjivg_glyph_view.dart';
import '../widgets/mnemonic_visual_overlay.dart';

/// Calm sight-reading practice (kana <-> sound) over studied characters, with
/// explicit Confirm -> Continue controls so audio never overlaps and mistakes
/// requeue smoothly inside the session.
class KanaSprintScreen extends StatefulWidget {
  const KanaSprintScreen({
    super.key,
    required this.controller,
    this.initialScope = KanaSprintScope.allStudied,
  });

  final AppController controller;
  final KanaSprintScope initialScope;

  @override
  State<KanaSprintScreen> createState() => _KanaSprintScreenState();
}

class _KanaSprintScreenState extends State<KanaSprintScreen> {
  late KanaSprintScope _scope;
  late KanaSprintSession _session;
  StudyItem? _selectedOption;
  bool _confirmed = false;
  bool? _wasRight;
  bool _hintVisible = false;
  bool _usedHintOnCurrent = false;
  bool _fallbackVowels = false;
  KanjiVgGlyph? _glyph;
  String? _glyphItemId;

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope;
    _buildSession();
  }

  void _buildSession({bool fallbackToFirstRow = false}) {
    _fallbackVowels = fallbackToFirstRow;
    _session = widget.controller.createKanaSprint(
      scope: _scope,
      fallbackToFirstRow: fallbackToFirstRow,
    );
    _prepareCurrent();
  }

  Future<void> _prepareCurrent() async {
    final current = _session.current;
    setState(() {
      _selectedOption = null;
      _confirmed = false;
      _wasRight = null;
      _hintVisible = false;
      _usedHintOnCurrent = false;
      _glyph = null;
      _glyphItemId = null;
    });
    if (current == null) return;
    if (current.audioPrompt) {
      await widget.controller.playItemAudio(current.item);
    }
  }

  Future<void> _toggleHint() async {
    final current = _session.current;
    if (current == null) return;
    unawaited(HapticFeedback.selectionClick());
    final show = !_hintVisible;
    setState(() {
      _hintVisible = show;
      if (show) _usedHintOnCurrent = true;
    });
    if (show && _glyphItemId != current.item.id) {
      _glyphItemId = current.item.id;
      final loaded = await widget.controller.loadGlyphForItem(current.item);
      if (mounted && _glyphItemId == current.item.id) {
        setState(() => _glyph = loaded);
      }
    }
  }

  void _selectOption(StudyItem option) {
    if (_confirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selectedOption = option);
  }

  Future<void> _confirmSelection() async {
    final current = _session.current;
    final option = _selectedOption;
    if (current == null || option == null || _confirmed) return;

    final correct = option.id == current.item.id;
    unawaited(
      correct ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
    );
    setState(() {
      _confirmed = true;
      _wasRight = correct;
      if (!correct) _hintVisible = true;
    });
    if (!correct && _glyphItemId != current.item.id) {
      _glyphItemId = current.item.id;
      final loaded = await widget.controller.loadGlyphForItem(current.item);
      if (mounted && _glyphItemId == current.item.id) {
        setState(() => _glyph = loaded);
      }
    }
    unawaited(widget.controller.playItemAudio(current.item));

    if (!_fallbackVowels) {
      final rating = !correct
          ? FsrsRating.again
          : (_usedHintOnCurrent ? FsrsRating.hard : FsrsRating.good);
      await widget.controller.recordReview(
        itemId: current.item.id,
        rating: rating,
      );
    }
  }

  bool get _shouldConfirmExit =>
      !_session.isComplete &&
      (_session.completedCount > 0 || _session.mistakeCount > 0 || _confirmed);

  Future<void> _requestExit() async {
    if (!_shouldConfirmExit) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final c = widget.controller;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.t('study.leave_session_title')),
        content: Text(c.t('study.leave_session_body')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(c.t('lesson.stay')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(c.t('study.leave_batch_confirm')),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _continueNext() {
    if (!_confirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.recordAnswer(
        correct: _wasRight == true,
        usedHint: _usedHintOnCurrent,
      );
    });
    unawaited(_prepareCurrent());
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final screenSize = MediaQuery.sizeOf(context);
    final compactAppBar =
        screenSize.height < 520 && screenSize.width > screenSize.height;

    final scopeChips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final (scope, key) in <(KanaSprintScope, String)>[
            (KanaSprintScope.allStudied, 'sprint.scope_all'),
            (KanaSprintScope.hiragana, 'sprint.scope_hiragana'),
            (KanaSprintScope.katakana, 'sprint.scope_katakana'),
            (KanaSprintScope.weakPoints, 'sprint.scope_weak'),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c.t(key)),
                selected: _scope == scope,
                onSelected: (_) {
                  if (_scope == scope) return;
                  setState(() {
                    _scope = scope;
                    _buildSession();
                  });
                },
              ),
            ),
        ],
      ),
    );

    if (_session.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
          title: Text(c.t('sprint.title')),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    scopeChips,
                    const Spacer(),
                    Icon(Icons.menu_book_rounded,
                        size: 50, color: palette.accentIndigo),
                    const SizedBox(height: 12),
                    Text(
                      c.t('sprint.empty_title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      c.t('sprint.empty_body'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => setState(
                          () => _buildSession(fallbackToFirstRow: true)),
                      child: Text(c.t('sprint.start_first_row')),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_session.isComplete) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
          title: Text(c.t('sprint.title')),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(Icons.verified_rounded,
                        size: 54, color: palette.strokeOverlayMatch),
                    const SizedBox(height: 14),
                    Text(
                      c.t('sprint.done_title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      c.t('sprint.done_body', <String, Object>{
                        'total': _session.completedCount,
                        'mistakes': _session.mistakeCount,
                        'hints': _session.usedHintCount,
                      }),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.45,
                        color: palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: () => setState(() =>
                          _buildSession(fallbackToFirstRow: _fallbackVowels)),
                      child: Text(c.t('sprint.again')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(c.t('nav.home')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final q = _session.current!;
    final progress = _session.totalCount == 0
        ? 1.0
        : (_session.completedCount / _session.totalCount).clamp(0.05, 1.0);

    return PopScope(
      canPop: !_shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: compactAppBar ? 44 : kToolbarHeight,
          leading: IconButton(
            tooltip: c.t('common.back'),
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _requestExit,
          ),
          title: Text(
            '${c.t('sprint.title')} · ${_session.completedCount + 1}/${_session.totalCount}',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => c.setAudioSlow(!c.audioSlow),
              child: Text(c.audioSlow ? '0.75x' : '1.0x'),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              color: palette.accentIndigo,
              backgroundColor: palette.hairline,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          scopeChips,
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(
                              color: palette.sheetSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: palette.hairline),
                            ),
                            child: Column(
                              children: <Widget>[
                                Text(
                                  q.audioPrompt
                                      ? c.t('review.recognition_listen')
                                      : c.t('review.recognition_read'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: palette.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (q.audioPrompt)
                                  FilledButton.tonalIcon(
                                    onPressed: () => c.playItemAudio(q.item),
                                    icon: const Icon(Icons.volume_up_rounded,
                                        size: 22),
                                    label: Text(
                                      q.item.reading,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                else
                                  Stack(
                                    alignment: Alignment.center,
                                    children: <Widget>[
                                      if (_hintVisible)
                                        MnemonicVisualOverlay(
                                          symbol: q.item.symbol,
                                          size: 112,
                                        ),
                                      if (_hintVisible && _glyph != null)
                                        KanjiVgGlyphView(
                                          glyph: _glyph,
                                          fallbackSymbol: q.item.symbol,
                                          size: 112,
                                        )
                                      else
                                        Text(
                                          q.item.symbol,
                                          style: TextStyle(
                                            fontFamily: 'NotoSerifJP',
                                            fontSize: 64,
                                            height: 1.05,
                                            color: palette.inkPrimary,
                                          ),
                                        ),
                                    ],
                                  ),
                                const SizedBox(height: 8),
                                if (_hintVisible) ...<Widget>[
                                  if (q.audioPrompt &&
                                      _glyph != null) ...<Widget>[
                                    SizedBox(
                                      width: 112,
                                      height: 112,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: <Widget>[
                                          MnemonicVisualOverlay(
                                            symbol: q.item.symbol,
                                            size: 108,
                                          ),
                                          KanjiVgGlyphView(
                                            glyph: _glyph,
                                            fallbackSymbol: q.item.symbol,
                                            size: 108,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Text(
                                    c.mnemonicForItem(q.item),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.42,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                if (!_confirmed)
                                  TextButton.icon(
                                    onPressed: _toggleHint,
                                    icon: Icon(
                                      _hintVisible
                                          ? Icons.visibility_off_outlined
                                          : Icons.lightbulb_outline_rounded,
                                      size: 17,
                                    ),
                                    label: Text(
                                      _hintVisible
                                          ? c.t('sprint.hide_hint')
                                          : c.t('sprint.hint_button'),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 2.35,
                            children: q.choices.map((opt) {
                              final isTarget = opt.id == q.item.id;
                              final isSelected = _selectedOption?.id == opt.id;
                              Color border = palette.hairline;
                              Color? fill;
                              double width = 1;
                              if (_confirmed) {
                                if (isTarget) {
                                  border = palette.strokeOverlayMatch;
                                  fill = palette.strokeOverlayMatch
                                      .withValues(alpha: 0.16);
                                  width = 2;
                                } else if (isSelected) {
                                  border = palette.hankoSeal;
                                  fill =
                                      palette.hankoSeal.withValues(alpha: 0.16);
                                  width = 2;
                                }
                              } else if (isSelected) {
                                border = palette.accentIndigo;
                                fill = palette.accentIndigo
                                    .withValues(alpha: 0.16);
                                width = 2;
                              }
                              return Material(
                                color: fill ?? palette.sheetSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: border, width: width),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: _confirmed
                                      ? null
                                      : () => _selectOption(opt),
                                  child: Center(
                                    child: Text(
                                      q.audioPrompt ? opt.symbol : opt.reading,
                                      style: TextStyle(
                                        fontFamily: q.audioPrompt
                                            ? 'NotoSerifJP'
                                            : null,
                                        fontSize: q.audioPrompt ? 38 : 22,
                                        fontWeight: FontWeight.w600,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    decoration: BoxDecoration(
                      color: palette.sheetSurface,
                      border: Border(top: BorderSide(color: palette.hairline)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (_confirmed) ...<Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(
                                _wasRight == true
                                    ? Icons.check_circle_rounded
                                    : Icons.info_outline_rounded,
                                size: 18,
                                color: _wasRight == true
                                    ? palette.strokeOverlayMatch
                                    : palette.hankoSeal,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _wasRight == true
                                      ? '${c.t('review.recognition_right')} ${q.item.symbol} (${q.item.reading})'
                                      : c.t(
                                          'review.recognition_wrong',
                                          <String, Object>{
                                              'answer':
                                                  '${q.item.symbol} (${q.item.reading})',
                                            }),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: _wasRight == true
                                        ? palette.strokeOverlayMatch
                                        : palette.hankoSeal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                            ),
                            onPressed: _continueNext,
                            child: Text(c.t('lesson.next')),
                          ),
                        ] else
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                            ),
                            onPressed: _selectedOption == null
                                ? null
                                : _confirmSelection,
                            child: Text(c.t('lesson.check')),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
