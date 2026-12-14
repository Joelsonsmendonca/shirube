import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/kanjivg_glyph_view.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/recording_canvas.dart';

const _fixturePath = 'test/fixtures/kanjivg_glyph_calls.txt';
const _sizes = <double>[109, 218];
const _animationSteps = <Duration>[
  Duration.zero,
  Duration(milliseconds: 700),
  Duration(milliseconds: 800),
  Duration(milliseconds: 1100),
];

const _glyphFiles = <String, String>{
  'a': '03042.svg',
  'ga': '0304c.svg',
  'gaku': '05b66.svg',
};

KanjiVgGlyph _load(String file) => KanjiVgParser.parseSvg(
    File('../core/assets/kanjivg/$file').readAsStringSync());

Widget _host(
  KanjiVgGlyph glyph, {
  required bool animate,
  required bool showStrokeOrder,
  int replayToken = 0,
  double strokeWidthFactor = 1.0,
}) =>
    MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: Scaffold(
        body: Center(
          child: KanjiVgGlyphView(
            glyph: glyph,
            fallbackSymbol: '?',
            animate: animate,
            showStrokeOrder: showStrokeOrder,
            replayToken: replayToken,
            strokeWidthFactor: strokeWidthFactor,
          ),
        ),
      ),
    );

void _capture(
  WidgetTester tester,
  Map<String, List<String>> recorded,
  String label,
) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(KanjiVgGlyphView),
      matching: find.byType(CustomPaint),
    ),
  );
  final painter = paint.painter;
  expect(painter, isNotNull, reason: label);
  for (final size in _sizes) {
    final canvas = RecordingCanvas();
    painter!.paint(canvas, Size(size, size));
    recorded['$label size=${size.toInt()}'] = canvas.log;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final scenarios = PainterScenarios();

  for (final entry in _glyphFiles.entries) {
    final glyph = _load(entry.value);
    for (final showOrder in [false, true]) {
      final flags = 'order=$showOrder';

      scenarios.add('${entry.key} static $flags', (tester, recorded) async {
        await tester.pumpWidget(
          _host(glyph, animate: false, showStrokeOrder: showOrder),
        );
        _capture(tester, recorded, '${entry.key} animate=false $flags');
      });

      scenarios.add('${entry.key} animated $flags', (tester, recorded) async {
        await tester.pumpWidget(
          _host(glyph, animate: true, showStrokeOrder: showOrder),
        );
        var elapsed = Duration.zero;
        for (final step in _animationSteps) {
          await tester.pump(step);
          elapsed += step;
          _capture(
            tester,
            recorded,
            '${entry.key} animate=true $flags t=${elapsed.inMilliseconds}ms',
          );
        }
        await tester.pumpAndSettle();
        _capture(tester, recorded, '${entry.key} animate=true $flags end');
      });
    }
  }

  scenarios.add('thick stroke factor, static', (tester, recorded) async {
    await tester.pumpWidget(
      _host(
        _load(_glyphFiles['gaku']!),
        animate: false,
        showStrokeOrder: false,
        strokeWidthFactor: 1.6,
      ),
    );
    _capture(tester, recorded, 'gaku animate=false width=1.6');
  });

  scenarios.add('replay token restarts the animation',
      (tester, recorded) async {
    final glyph = _load(_glyphFiles['a']!);
    await tester.pumpWidget(
      _host(glyph, animate: true, showStrokeOrder: true),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _host(glyph, animate: true, showStrokeOrder: true, replayToken: 1),
    );
    _capture(tester, recorded, 'a replay t=0ms');
    await tester.pump(const Duration(milliseconds: 400));
    _capture(tester, recorded, 'a replay t=400ms');
    await tester.pumpAndSettle();
  });

  testWidgets('every case records at least one draw call', (tester) async {
    final recorded = await scenarios.recordAll(tester);
    expect(recorded, isNotEmpty);
    for (final entry in recorded.entries) {
      expect(entry.value, isNotEmpty, reason: entry.key);
    }
  });

  testWidgets('draw calls match the recorded snapshot', (tester) async {
    final recorded = await scenarios.recordAll(tester);
    expectMatchesFixture(
      actual: formatSnapshot(recorded),
      fixturePath: _fixturePath,
      updateEnvVar: 'UPDATE_KANJIVG_GLYPH_SNAPSHOT',
    );
  });
}
