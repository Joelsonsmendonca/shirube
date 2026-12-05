import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';
import '../widgets/word_drill_view.dart';

class MiniWordsScreen extends StatefulWidget {
  const MiniWordsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MiniWordsScreen> createState() => _MiniWordsScreenState();
}

enum _Open { practice, draw }

class _MiniWordsScreenState extends State<MiniWordsScreen> {
  String? _openWordId;
  _Open? _open;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _isDrawing = false;
  WordDrill? _drill;
  bool? _answered;
  int _drillCount = 0;

  void _toggle(WordEntry word, _Open open) => setState(() {
        final closing = _openWordId == word.id && _open == open;
        _openWordId = closing ? null : word.id;
        _open = closing ? null : open;
        _strokes = <List<StrokePoint>>[];
        _answered = null;
        _drill = open == _Open.practice && !closing
            ? widget.controller.wordDrill(word)
            : null;
        _drillCount++;
        if (_drill?.kind == WordDrillKind.listen) {
          widget.controller.playWordAudio(word.id);
        }
      });

  Future<void> _answer(WordEntry word, bool correct) async {
    setState(() => _answered = correct);
    await widget.controller.recordWordAnswer(word, correct: correct);
  }

  void _nextDrill(WordEntry word) => setState(() {
        _answered = null;
        _drill = widget.controller.wordDrill(word);
        _drillCount++;
        if (_drill!.kind == WordDrillKind.listen) {
          widget.controller.playWordAudio(word.id);
        }
      });

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final readIds = c.readWordIds;
    final words = c.unlockedMiniWords;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          physics: _isDrawing
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            Text(
              c.t('study.mini_words_title'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 16),
            if (words.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: palette.sheetSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  c.t('study.mini_words_empty'),
                  style: TextStyle(fontSize: 15, color: palette.inkSecondary),
                ),
              )
            else
              ...words.map((word) {
                final open = _openWordId == word.id ? _open : null;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: palette.sheetSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            word.text,
                            style: TextStyle(
                              fontFamily: 'NotoSerifJP',
                              fontSize: 28,
                              color: palette.inkPrimary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  word.translationFor(c.uiLocale),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: palette.inkPrimary,
                                  ),
                                ),
                                Text(
                                  word.reading,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: palette.inkSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => c.playWordAudio(word.id),
                            icon: const Icon(Icons.volume_up_rounded),
                          ),
                          if (readIds.contains(word.id))
                            Tooltip(
                              message: c.t('words.read_done'),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(Icons.check_circle_rounded,
                                    color: palette.strokeOverlayMatch),
                              ),
                            ),
                          IconButton(
                            tooltip: c.t('words.practice'),
                            onPressed: () => _toggle(word, _Open.practice),
                            icon: Icon(open == _Open.practice
                                ? Icons.close_rounded
                                : Icons.quiz_outlined),
                          ),
                          IconButton(
                            tooltip: c.t('words.draw'),
                            onPressed: () => _toggle(word, _Open.draw),
                            icon: Icon(open == _Open.draw
                                ? Icons.close_rounded
                                : Icons.edit_rounded),
                          ),
                        ],
                      ),
                      if (word.example case final example?) ...<Widget>[
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    example.sentence,
                                    style: TextStyle(
                                      fontFamily: 'NotoSerifJP',
                                      fontSize: 18,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    example.reading,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: palette.inkSecondary),
                                  ),
                                  Text(
                                    example.translationFor(c.uiLocale),
                                    style: TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                        color: palette.inkSecondary),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: c.t('lesson.listen'),
                              onPressed: () =>
                                  c.playSentenceAudio(example.audio),
                              icon: Icon(Icons.record_voice_over_outlined,
                                  size: 20, color: palette.inkSecondary),
                            ),
                          ],
                        ),
                      ],
                      if (open == _Open.practice && _drill != null) ...<Widget>[
                        const SizedBox(height: 16),
                        WordDrillView(
                          key: ValueKey<int>(_drillCount),
                          controller: c,
                          word: word,
                          drill: _drill!,
                          answered: _answered,
                          onAnswer: (right) => _answer(word, right),
                        ),
                        if (_answered != null) ...<Widget>[
                          const SizedBox(height: 16),
                          WordDrillFeedback(
                            controller: c,
                            word: word,
                            drill: _drill!,
                            answered: _answered!,
                            onNext: () => _nextDrill(word),
                          ),
                        ],
                      ],
                      if (open == _Open.draw) ...<Widget>[
                        const SizedBox(height: 12),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: CalligraphyCanvas(
                              strokesNormalized: _strokes,
                              onStrokeCompleted: (s) => setState(() =>
                                  _strokes = <List<StrokePoint>>[
                                    ..._strokes,
                                    s
                                  ]),
                              stylusOnly: c.stylusOnly,
                              onStylusDetected: () => c.setStylusOnly(true),
                              onDrawingChanged: (d) =>
                                  setState(() => _isDrawing = d),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton(
                            onPressed: () => setState(
                                () => _strokes = <List<StrokePoint>>[]),
                            child: Text(c.t('study.clear_canvas')),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
