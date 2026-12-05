import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/calligraphy_canvas.dart';

class MiniWordsScreen extends StatefulWidget {
  const MiniWordsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<MiniWordsScreen> createState() => _MiniWordsScreenState();
}

class _MiniWordsScreenState extends State<MiniWordsScreen> {
  String? _practicingWordId;
  List<List<StrokePoint>> _strokes = <List<StrokePoint>>[];
  bool _isDrawing = false;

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
                final expanded = _practicingWordId == word.id;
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
                            )
                          else
                            IconButton(
                              tooltip: c.t('words.read'),
                              onPressed: () => c.markWordRead(word.id),
                              icon: const Icon(
                                  Icons.check_circle_outline_rounded),
                            ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _practicingWordId = expanded ? null : word.id;
                                _strokes = <List<StrokePoint>>[];
                              });
                            },
                            icon: Icon(
                              expanded
                                  ? Icons.close_rounded
                                  : Icons.edit_rounded,
                            ),
                          ),
                        ],
                      ),
                      if (expanded) ...<Widget>[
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
