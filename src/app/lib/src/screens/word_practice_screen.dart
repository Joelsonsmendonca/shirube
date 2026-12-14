import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/kana_mora_bar.dart';
import '../widgets/word_drill_view.dart';
import '../widgets/word_visual_badge.dart';

/// Dedicated, spoiler-free practice player for one word (4-step cycle) or a
/// 5-word interleaved quick session. Marks a word completed in FSRS only when
/// every scheduled step for that word — including retries — has been passed.
class WordPracticeScreen extends StatefulWidget {
  const WordPracticeScreen({
    super.key,
    required this.controller,
    required this.session,
    this.title,
  });

  final AppController controller;
  final WordPracticeSession session;
  final String? title;

  @override
  State<WordPracticeScreen> createState() => _WordPracticeScreenState();
}

class _WordPracticeScreenState extends State<WordPracticeScreen> {
  WordPracticeSession get _session => widget.session;

  bool get _shouldConfirmExit => !_session.finished && _session.position > 0;

  @override
  void initState() {
    super.initState();
    _playAudioForCurrentStep();
  }

  void _playAudioForCurrentStep() {
    if (_session.finished) return;
    final step = _session.current;
    final c = widget.controller;
    switch (step) {
      case WordExploreStep(:final word):
        unawaited(c.playWordAudio(word.id));
      case WordDrillStep(:final word, :final drill):
        if (drill.kind == WordDrillKind.listen) {
          unawaited(c.playWordAudio(word.id));
        } else if (drill.kind == WordDrillKind.context &&
            word.example != null) {
          unawaited(c.playSentenceAudio(word.example!.audio));
        }
    }
  }

  Future<void> _answer(bool correct) async {
    if (correct) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
    setState(() {
      _session.answer(correct: correct);
    });
    final completed = _session.justCompletedWord;
    if (completed != null) {
      await widget.controller.recordWordPracticeCompleted(
        completed,
        hadMistake: _session.hadMistakeForWord(completed.id),
      );
    }
  }

  void _advance() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.next();
    });
    _playAudioForCurrentStep();
  }

  void _goBack() {
    if (!_session.canGoBack) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _session.previous();
    });
  }

  void _replayAudio() {
    if (_session.finished) return;
    final step = _session.current;
    final c = widget.controller;
    switch (step) {
      case WordExploreStep(:final word):
        unawaited(c.playWordAudio(word.id));
      case WordDrillStep(:final word, :final drill):
        if (drill.kind == WordDrillKind.context && word.example != null) {
          unawaited(c.playSentenceAudio(word.example!.audio));
        } else if (drill.kind != WordDrillKind.read) {
          unawaited(c.playWordAudio(word.id));
        }
    }
  }

  Future<void> _requestExit() async {
    if (!_shouldConfirmExit) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final c = widget.controller;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.t('words.leave_title')),
        content: Text(c.t('words.leave_body')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(c.t('lesson.stay')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(c.t('words.back_to_words')),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;

    if (_session.finished) {
      return _finishedScreen(c, palette);
    }

    final step = _session.current;
    final answered = _session.answered;
    final progress =
        _session.total == 0 ? 1.0 : (_session.position + 1) / _session.total;

    return PopScope(
      canPop: !_shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _goBack,
          const SingleActivator(LogicalKeyboardKey.keyR): _replayAudio,
          const SingleActivator(LogicalKeyboardKey.enter): () {
            if (step is WordExploreStep || answered != null) {
              _advance();
            }
          },
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: c.t('common.back'),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _requestExit,
              ),
              title: Text(
                widget.title != null
                    ? '${widget.title!} · ${_session.position + 1}/${_session.total}'
                    : c.t('lesson.progress', <String, Object>{
                        'n': _session.position + 1,
                        'total': _session.total,
                      }),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => setState(() {
                    unawaited(c.setAudioSlow(!c.audioSlow));
                  }),
                  child: Text(c.audioSlow ? '0.75x' : '1.0x'),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(end: progress),
                  builder: (_, value, __) => LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    color: palette.inkPrimary,
                    backgroundColor: palette.hairline,
                  ),
                ),
              ),
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                        child: switch (step) {
                          WordExploreStep(:final word) =>
                            _exploreBody(c, palette, word),
                          WordDrillStep(:final word, :final drill) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                if (_session.canGoBack)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: _goBack,
                                      icon: const Icon(Icons.arrow_back_rounded,
                                          size: 16),
                                      label: Text(c.t('lesson.back')),
                                    ),
                                  ),
                                if (_session.isRetry) ...<Widget>[
                                  Text(
                                    c.t('lesson.retry'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: palette.accentIndigo,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                WordDrillView(
                                  key: ValueKey<int>(_session.position),
                                  controller: c,
                                  word: word,
                                  drill: drill,
                                  answered: answered,
                                  onAnswer: _answer,
                                ),
                              ],
                            ),
                        },
                      ),
                    ),
                    if (step is WordExploreStep)
                      _bottomBar(
                        palette,
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: _advance,
                          child: Text(
                            _session.nextStepIsExplore
                                ? c.t('words.next_word')
                                : c.t('words.start_drills'),
                          ),
                        ),
                      )
                    else if (step is WordDrillStep && answered != null)
                      _bottomBar(
                        palette,
                        WordDrillFeedback(
                          controller: c,
                          word: step.word,
                          drill: step.drill,
                          answered: answered,
                          onNext: _advance,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _exploreBody(AppController c, ShirubePalette palette, WordEntry word) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          c.t('words.explore_title'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: palette.inkSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            children: <Widget>[
              WordVisualBadge(word: word, size: 70),
              const SizedBox(height: 14),
              KanaMoraBar(
                controller: c,
                wordText: word.text,
                fontSize: 38,
                showReadingSublabel: true,
                alignment: WrapAlignment.center,
              ),
              const SizedBox(height: 12),
              Text(
                c.t('words.tap_kana_hint'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
              ),
              const SizedBox(height: 18),
              Text(
                word.translationFor(c.uiLocale),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                word.reading,
                style: TextStyle(fontSize: 14, color: palette.inkSecondary),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => c.playWordAudio(word.id),
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: Text(c.t('study.replay_audio')),
              ),
            ],
          ),
        ),
        if (word.example case final example?) ...<Widget>[
          const SizedBox(height: 14),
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
                        example.sentence,
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 20,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        example.reading,
                        style: TextStyle(
                            fontSize: 13, color: palette.inkSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        example.translationFor(c.uiLocale),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: c.t('lesson.listen'),
                  onPressed: () => c.playSentenceAudio(example.audio),
                  icon: const Icon(Icons.volume_up_rounded),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _bottomBar(ShirubePalette palette, Widget child) => Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
        decoration: BoxDecoration(
          color: palette.sheetSurface,
          border: Border(top: BorderSide(color: palette.hairline)),
        ),
        child: child,
      );

  Widget _finishedScreen(AppController c, ShirubePalette palette) => Scaffold(
        appBar: AppBar(title: Text(c.t('words.practice_title'))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 56,
                    color: palette.strokeOverlayMatch,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    c.t('words.practice_finished'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.t('lesson.finished_score', <String, Object>{
                      'right': _session.firstTryRight,
                      'total': _session.totalOriginalDrills,
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: palette.inkPrimary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.t('words.practice_finished_body', <String, Object>{
                      'count': _session.completedWordIds.length,
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(c.t('words.back_to_words')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
