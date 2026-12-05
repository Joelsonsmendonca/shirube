import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

/// Fast, calm 2-minute drill targeting classic look-alike Hiragana & Katakana pairs.
class ConfusablePairsScreen extends StatefulWidget {
  const ConfusablePairsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ConfusablePairsScreen> createState() => _ConfusablePairsScreenState();
}

class _ConfusablePairsScreenState extends State<ConfusablePairsScreen> {
  late List<ConfusableDrillQuestion> _questions;
  int _index = 0;
  int _correctCount = 0;
  StudyItem? _selected;
  int _roundSeed = 1;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  void _startRound() {
    _roundSeed = DateTime.now().millisecondsSinceEpoch;
    _questions = ConfusablePairsDrill.buildRound(
      catalog: widget.controller.catalog,
      maxQuestions: 10,
      seed: _roundSeed,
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

    if (_questions.isEmpty || _index >= _questions.length) {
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
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(22),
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
              const SizedBox(height: 20),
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
                      padding: const EdgeInsets.symmetric(horizontal: 6),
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
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Column(
                              children: <Widget>[
                                Text(
                                  opt.symbol,
                                  style: TextStyle(
                                    fontFamily: 'NotoSerifJP',
                                    fontSize: 52,
                                    color: palette.inkPrimary,
                                  ),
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
                          'target': '${q.target.symbol} (${q.target.reading})',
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
    );
  }
}
