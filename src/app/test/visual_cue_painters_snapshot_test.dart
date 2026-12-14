import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/visual_cue_painters.dart';

import 'support/recording_canvas.dart';

const _fixturePath = 'test/fixtures/visual_cue_calls.txt';
const _sizes = <double>[109, 218];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final symbols = visualCueSupportedSymbols.toList()..sort();
  final palettes = <String, ShirubePalette>{
    'sumiOled': ShirubePalette.sumiOled,
    'washi': ShirubePalette.washi,
  };

  late Map<String, List<String>> recorded;

  setUpAll(() {
    recorded = <String, List<String>>{};
    for (final entry in palettes.entries) {
      for (final size in _sizes) {
        for (final symbol in symbols) {
          final canvas = RecordingCanvas();
          VisualCueCanvasPainter(symbol: symbol, palette: entry.value)
              .paint(canvas, Size(size, size));
          recorded['${entry.key} ${size.toInt()} $symbol'] = canvas.log;
        }
      }
    }
  });

  test('every supported symbol produces at least one draw call', () {
    expect(symbols, hasLength(92));
    for (final entry in recorded.entries) {
      expect(entry.value, isNotEmpty, reason: entry.key);
    }
  });

  test('draw calls match the recorded snapshot', () {
    final actual = formatSnapshot(recorded);
    expectMatchesFixture(
      actual: actual,
      fixturePath: _fixturePath,
      updateEnvVar: 'UPDATE_VISUAL_CUE_SNAPSHOT',
    );
  });
}
