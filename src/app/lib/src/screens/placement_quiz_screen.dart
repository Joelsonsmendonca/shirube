import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

/// Quick 10-question placement check (or direct reversible skip) for learners
/// who already know Hiragana or Katakana and want Kanji unlocked immediately.
class PlacementQuizScreen extends StatefulWidget {
  const PlacementQuizScreen({
    super.key,
    required this.controller,
    required this.script,
  });

  final AppController controller;
  final String script;

  @override
  State<PlacementQuizScreen> createState() => _PlacementQuizScreenState();
}

class _PlacementQuizScreenState extends State<PlacementQuizScreen> {
  PlacementQuiz? _quiz;
  int _index = 0;
  int _correct = 0;
  String? _selectedOptionId;
  bool _confirmed = false;
  bool? _wasRight;
  bool _finished = false;

  String get _scriptName => widget.script == 'katakana'
      ? widget.controller.t('home.katakana')
      : widget.controller.t('home.hiragana');

  void _startQuiz() {
    final quiz = widget.controller.createPlacementQuiz(widget.script);
    setState(() {
      _quiz = quiz;
      _index = 0;
      _correct = 0;
      _selectedOptionId = null;
      _confirmed = false;
      _wasRight = null;
      _finished = quiz.questions.isEmpty;
    });
    if (quiz.questions.isNotEmpty && quiz.questions.first.audioPrompt) {
      unawaited(widget.controller.playItemAudio(quiz.questions.first.target));
    }
  }

  void _selectOption(StudyItem option) {
    if (_confirmed) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selectedOptionId = option.id);
  }

  void _confirmOption() {
    final quiz = _quiz;
    if (quiz == null || _selectedOptionId == null || _confirmed) return;
    final question = quiz.questions[_index];
    final isRight = _selectedOptionId == question.target.id;
    unawaited(
      isRight ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
    );
    unawaited(widget.controller.playItemAudio(question.target));
    setState(() {
      _confirmed = true;
      _wasRight = isRight;
      if (isRight) _correct += 1;
    });
  }

  Future<void> _continueQuestion() async {
    final quiz = _quiz;
    if (quiz == null || !_confirmed) return;
    unawaited(HapticFeedback.selectionClick());
    if (_index + 1 < quiz.questions.length) {
      setState(() {
        _index += 1;
        _selectedOptionId = null;
        _confirmed = false;
        _wasRight = null;
      });
      final next = quiz.questions[_index];
      if (next.audioPrompt) {
        unawaited(widget.controller.playItemAudio(next.target));
      }
      return;
    }

    final passed = PlacementQuiz.passed(
      correct: _correct,
      total: quiz.questions.length,
    );
    if (passed) {
      await widget.controller.markScriptMastered(widget.script);
    }
    if (!mounted) return;
    setState(() => _finished = true);
  }

  Future<void> _markDirectly() async {
    await widget.controller.markScriptMastered(widget.script);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _undoMastered() async {
    await widget.controller.unmarkScriptMastered(widget.script);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final alreadyMastered = c.isScriptMastered(widget.script);

    return Scaffold(
      appBar: AppBar(
        title: Text(c.t('placement.title', <String, Object>{
          'script': _scriptName,
        })),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: _quiz == null
                  ? _buildIntro(c, palette, alreadyMastered)
                  : _finished
                      ? _buildResult(c, palette)
                      : _buildQuestion(c, palette),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro(
    AppController c,
    ShirubePalette palette,
    bool alreadyMastered,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                c.t('placement.title', <String, Object>{'script': _scriptName}),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                c.t('placement.subtitle'),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: palette.inkSecondary,
                ),
              ),
              if (alreadyMastered) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.strokeOverlayMatch.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    c.t('placement.known_badge'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.strokeOverlayMatch,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _startQuiz,
          child: Text(c.t('placement.start_quiz')),
        ),
        const SizedBox(height: 10),
        if (!alreadyMastered)
          OutlinedButton(
            onPressed: _markDirectly,
            child: Text(c.t('placement.mark_known', <String, Object>{
              'script': _scriptName,
            })),
          )
        else
          OutlinedButton(
            onPressed: _undoMastered,
            child: Text(c.t('placement.undo_known', <String, Object>{
              'script': _scriptName,
            })),
          ),
      ],
    );
  }

  Widget _buildQuestion(AppController c, ShirubePalette palette) {
    final quiz = _quiz!;
    final q = quiz.questions[_index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          c.t('placement.progress', <String, Object>{
            'current': _index + 1,
            'total': quiz.questions.length,
          }),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: palette.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (_index + 1) / quiz.questions.length,
          minHeight: 4,
          color: palette.accentIndigo,
          backgroundColor: palette.hairline,
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            children: <Widget>[
              Text(
                q.audioPrompt
                    ? c.t('fixation.listen_pick')
                    : c.t('fixation.read_pick'),
                style: TextStyle(fontSize: 14, color: palette.inkSecondary),
              ),
              const SizedBox(height: 16),
              if (q.audioPrompt)
                FilledButton.tonalIcon(
                  onPressed: () => c.playItemAudio(q.target),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(c.t('study.replay_audio')),
                )
              else
                Text(
                  q.target.symbol,
                  style: TextStyle(
                    fontFamily: 'NotoSerifJP',
                    fontSize: 72,
                    color: palette.inkPrimary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.85,
          children: q.options.map((opt) {
            final isSelected = _selectedOptionId == opt.id;
            final isTarget = opt.id == q.target.id;
            Color? bg;
            Color border = palette.hairline;
            double width = 1.5;
            if (_confirmed) {
              if (isTarget) {
                bg = palette.strokeOverlayMatch.withValues(alpha: 0.2);
                border = palette.strokeOverlayMatch;
                width = 2;
              } else if (isSelected) {
                bg = palette.hankoSeal.withValues(alpha: 0.2);
                border = palette.hankoSeal;
                width = 2;
              }
            } else if (isSelected) {
              bg = palette.accentIndigo.withValues(alpha: 0.18);
              border = palette.accentIndigo;
              width = 2;
            }
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _confirmed ? null : () => _selectOption(opt),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: bg ?? palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: width),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    q.audioPrompt ? opt.symbol : opt.reading,
                    style: TextStyle(
                      fontFamily: q.audioPrompt ? 'NotoSerifJP' : null,
                      fontSize: q.audioPrompt ? 30 : 20,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        if (_confirmed) ...<Widget>[
          Text(
            _wasRight == true
                ? '${c.t('review.recognition_right')} ${q.target.symbol} (${q.target.reading})'
                : c.t('review.recognition_wrong', <String, Object>{
                    'answer': '${q.target.symbol} (${q.target.reading})',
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
          const SizedBox(height: 10),
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            onPressed: _continueQuestion,
            child: Text(c.t('lesson.next')),
          ),
        ] else
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            onPressed: _selectedOptionId == null ? null : _confirmOption,
            child: Text(c.t('lesson.check')),
          ),
      ],
    );
  }

  Widget _buildResult(AppController c, ShirubePalette palette) {
    final total = _quiz!.questions.length;
    final passed = PlacementQuiz.passed(correct: _correct, total: total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.sheetSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: passed ? palette.strokeOverlayMatch : palette.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                passed
                    ? c.t('placement.passed_title',
                        <String, Object>{'script': _scriptName})
                    : c.t('placement.failed_title', <String, Object>{
                        'correct': _correct,
                        'total': total,
                      }),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                passed
                    ? c.t('placement.passed_body', <String, Object>{
                        'correct': _correct,
                        'total': total,
                      })
                    : c.t('placement.failed_body'),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: palette.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!passed) ...<Widget>[
          OutlinedButton(
            onPressed: _markDirectly,
            child: Text(c.t('placement.mark_known', <String, Object>{
              'script': _scriptName,
            })),
          ),
          const SizedBox(height: 10),
        ],
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(c.t('placement.done')),
        ),
      ],
    );
  }
}
