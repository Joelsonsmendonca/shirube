import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/placement/placement_intro_view.dart';
import '../widgets/placement/placement_question_view.dart';
import '../widgets/placement/placement_result_view.dart';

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
    return PlacementIntroView(
      controller: c,
      palette: palette,
      scriptName: _scriptName,
      alreadyMastered: alreadyMastered,
      onStart: _startQuiz,
      onMarkDirectly: _markDirectly,
      onUndo: _undoMastered,
    );
  }

  Widget _buildQuestion(AppController c, ShirubePalette palette) {
    return PlacementQuestionView(
      controller: c,
      palette: palette,
      quiz: _quiz!,
      index: _index,
      selectedOptionId: _selectedOptionId,
      confirmed: _confirmed,
      wasRight: _wasRight,
      onSelect: _selectOption,
      onConfirm: _confirmOption,
      onContinue: _continueQuestion,
    );
  }

  Widget _buildResult(AppController c, ShirubePalette palette) {
    final total = _quiz!.questions.length;
    return PlacementResultView(
      controller: c,
      palette: palette,
      scriptName: _scriptName,
      correct: _correct,
      total: total,
      passed: PlacementQuiz.passed(correct: _correct, total: total),
      onMarkDirectly: _markDirectly,
    );
  }
}
