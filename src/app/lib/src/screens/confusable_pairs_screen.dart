import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/mnemonic_visual_overlay.dart';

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
    final palette = context.palette;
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
      return Scaffold(
        appBar: AppBar(title: Text(c.t('confusable.title'))),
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
                    filterBar,
                    const Spacer(),
                    Icon(Icons.compare_arrows_rounded,
                        size: 48, color: palette.accentIndigo),
                    const SizedBox(height: 12),
                    Text(
                      c.t('confusable.empty_title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      c.t('confusable.empty_body',
                          <String, Object>{'script': scriptLabel}),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => setState(() {
                        _includeAll = true;
                        _startRound();
                      }),
                      child: Text(c.t('confusable.include_all')),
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

    if (_index >= _questions.length) {
      return Scaffold(
        appBar: AppBar(title: Text(c.t('confusable.title'))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 52,
                    color: palette.streakGold,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    c.t('confusable.score', <String, Object>{
                      'correct': _correctCount,
                      'total': _questions.length,
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => setState(_startRound),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: Text(c.t('confusable.play_again')),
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
      );
    }

    final q = _questions[_index];
    final answered = _selected != null;
    final wasCorrect = answered && _selected!.id == q.target.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${c.t('confusable.title')} (${_index + 1}/${_questions.length})',
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              children: <Widget>[
                filterBar,
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.sheetSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        q.groupHint,
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 16,
                          color: palette.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        c.t('confusable.prompt',
                            <String, Object>{'reading': q.target.reading}),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () => c.playKanaAudio(q.target.reading),
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: Text(c.t('study.replay_audio')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: q.options.map((opt) {
                    final isTarget = opt.id == q.target.id;
                    final isChosen = _selected?.id == opt.id;
                    Color borderColor = palette.hairline;
                    if (answered && isTarget) {
                      borderColor = palette.strokeOverlayMatch;
                    } else if (answered && isChosen && !isTarget) {
                      borderColor = palette.hankoSeal;
                    }
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Material(
                          color: palette.sheetSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: borderColor,
                              width: answered && (isTarget || isChosen) ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: answered ? null : () => _pick(opt),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 22),
                              child: Column(
                                children: <Widget>[
                                  Stack(
                                    alignment: Alignment.center,
                                    children: <Widget>[
                                      if (answered && isTarget)
                                        MnemonicVisualOverlay(
                                          symbol: opt.symbol,
                                          size: 64,
                                        ),
                                      Text(
                                        opt.symbol,
                                        style: TextStyle(
                                          fontFamily: 'NotoSerifJP',
                                          fontSize: 50,
                                          color: palette.inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (answered) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Text(
                                      opt.reading,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isTarget
                                            ? palette.strokeOverlayMatch
                                            : palette.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (answered) ...<Widget>[
                  const SizedBox(height: 18),
                  Text(
                    wasCorrect
                        ? c.t('confusable.correct')
                        : c.t('confusable.wrong', <String, Object>{
                            'chosen': _selected!.symbol,
                            'chosenReading': _selected!.reading,
                            'target':
                                '${q.target.symbol} (${q.target.reading})',
                          }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: wasCorrect
                          ? palette.strokeOverlayMatch
                          : palette.hankoSeal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.mnemonicForItem(q.target),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: palette.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _next,
                    child: Text(c.t('study.next_step')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
