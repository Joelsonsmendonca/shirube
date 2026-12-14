import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/word_drill_view.dart';
import '../widgets/word_practice/word_explore_view.dart';
import '../widgets/word_practice/word_practice_bottom_bar.dart';
import '../widgets/word_practice/word_practice_finished_view.dart';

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
      return WordPracticeFinishedView(
        controller: c,
        firstTryRight: _session.firstTryRight,
        totalOriginalDrills: _session.totalOriginalDrills,
        completedCount: _session.completedWordIds.length,
        onBack: () => Navigator.of(context).pop(),
      );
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
                            WordExploreView(controller: c, word: word),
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
                      WordPracticeBottomBar(
                        child: FilledButton(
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
                      WordPracticeBottomBar(
                        child: WordDrillFeedback(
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
}
