import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../widgets/confusable/confusable_empty_view.dart';
import '../widgets/confusable/confusable_question_view.dart';
import '../widgets/confusable/confusable_summary_view.dart';

/// Fast, calm 2-minute drill targeting look-alike Hiragana or Katakana pairs,
/// filtered by the current script and prioritizing studied characters first.
class ConfusablePairsScreen extends StatefulWidget {
  const ConfusablePairsScreen({
    super.key,
    required this.controller,
    this.initialScript,
  });

  final AppController controller;
  final String? initialScript;

  @override
  State<ConfusablePairsScreen> createState() => _ConfusablePairsScreenState();
}

class _ConfusablePairsScreenState extends State<ConfusablePairsScreen> {
  late String _script;
  bool _includeAll = false;
  late List<ConfusableDrillQuestion> _questions;
  int _index = 0;
  int _correctCount = 0;
  StudyItem? _selected;
  int _roundSeed = 1;

  @override
  void initState() {
    super.initState();
    _script = widget.initialScript ?? 'hiragana';
    _startRound();
  }

  void _startRound() {
    _roundSeed = DateTime.now().millisecondsSinceEpoch;
    final studied = widget.controller.studiedSymbolsForScript(_script);
    _questions = ConfusablePairsDrill.buildRound(
      catalog: widget.controller.catalog,
      maxQuestions: 10,
      seed: _roundSeed,
      scriptFilter: _script,
      studiedSymbols: studied,
      includeUnstudied: _includeAll,
    );
    _index = 0;
    _correctCount = 0;
    _selected = null;
    if (_questions.isNotEmpty) {
      widget.controller.playKanaAudio(_questions.first.target.reading);
    }
  }

  void _pick(StudyItem option) {
    if (_selected != null) return;
    final target = _questions[_index].target;
    final isCorrect = option.id == target.id;
    setState(() {
      _selected = option;
      if (isCorrect) _correctCount += 1;
    });
    widget.controller.playKanaAudio(target.reading);
  }

  void _next() {
    if (_index + 1 < _questions.length) {
      setState(() {
        _index += 1;
        _selected = null;
      });
      widget.controller.playKanaAudio(_questions[_index].target.reading);
      return;
    }
    setState(() => _index = _questions.length);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scriptLabel =
        _script == 'katakana' ? c.t('home.katakana') : c.t('home.hiragana');

    final filterBar = Wrap(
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
              _startRound();
            });
          },
        ),
        ChoiceChip(
          label: Text(c.t('confusable.studied_only')),
          selected: !_includeAll,
          onSelected: (_) => setState(() {
            _includeAll = false;
            _startRound();
          }),
        ),
        ChoiceChip(
          label: Text(c.t('confusable.include_all')),
          selected: _includeAll,
          onSelected: (_) => setState(() {
            _includeAll = true;
            _startRound();
          }),
        ),
      ],
    );

    if (_questions.isEmpty) {
      return ConfusableEmptyView(
        controller: c,
        filterBar: filterBar,
        scriptLabel: scriptLabel,
        onIncludeAll: () => setState(() {
          _includeAll = true;
          _startRound();
        }),
      );
    }

    if (_index >= _questions.length) {
      return ConfusableSummaryView(
        controller: c,
        correctCount: _correctCount,
        total: _questions.length,
        onPlayAgain: () => setState(_startRound),
      );
    }

    return ConfusableQuestionView(
      controller: c,
      filterBar: filterBar,
      question: _questions[_index],
      index: _index,
      total: _questions.length,
      selected: _selected,
      onPick: _pick,
      onNext: _next,
    );
  }
}
