import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/calligraphy_canvas.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/recording_canvas.dart';

const _fixturePath = 'test/fixtures/calligraphy_canvas_calls.txt';
const _sizes = <double>[109, 300];

final _glyph = KanjiVgParser.parseSvg(
    File('../core/assets/kanjivg/03042.svg').readAsStringSync());

final _literalReference = <StrokePolyline>[
  StrokePolyline(<StrokePoint>[
    StrokePoint(10, 10),
    StrokePoint(12, 10.5),
    StrokePoint(60, 20),
  ]),
  StrokePolyline(<StrokePoint>[StrokePoint(50, 50)]),
  StrokePolyline(<StrokePoint>[
    StrokePoint(80, 20),
    StrokePoint(80.5, 20.5),
    StrokePoint(80.2, 20.2),
  ]),
];

const _flatStroke = <StrokePoint>[
  StrokePoint(20, 20),
  StrokePoint(55, 40),
  StrokePoint(90, 85),
];

final _pressureStroke = <StrokePoint>[
  StrokePoint.withPressure(15, 90, 0.1),
  StrokePoint.withPressure(40, 60, 0.5),
  StrokePoint.withPressure(70, 30, 0.95),
  StrokePoint.withPressure(95, 15, 0.3),
];

final _nearFlatPressureStroke = <StrokePoint>[
  StrokePoint.withPressure(10, 50, 0.52),
  StrokePoint.withPressure(100, 55, 0.48),
];

final _justAboveThresholdStroke = <StrokePoint>[
  StrokePoint.withPressure(10, 50, 0.5),
  StrokePoint.withPressure(100, 55, 0.545),
];

final _justBelowThresholdStroke = <StrokePoint>[
  StrokePoint.withPressure(10, 50, 0.5),
  StrokePoint.withPressure(100, 55, 0.465),
];

const _singlePointStroke = <StrokePoint>[StrokePoint(54, 54)];

Widget _host({
  List<List<StrokePoint>> strokes = const <List<StrokePoint>>[],
  List<StrokePolyline> reference = const <StrokePolyline>[],
  int? activeGuide,
  bool showAllGuides = false,
  bool showGhostHint = false,
  bool showOverlayComparison = false,
  bool sheetCell = false,
  ShirubeThemeId theme = ShirubeThemeId.sumiOled,
}) =>
    MaterialApp(
      theme: ShirubeTheme.build(theme),
      home: Scaffold(
        body: Center(
          child: SizedBox.square(
            dimension: 300,
            child: CalligraphyCanvas(
              strokesNormalized: strokes,
              onStrokeCompleted: (_) {},
              stylusOnly: false,
              onStylusDetected: () {},
              referenceStrokes: reference,
              activeGuideStrokeIndex: activeGuide,
              showAllGuides: showAllGuides,
              showGhostHint: showGhostHint,
              showOverlayComparison: showOverlayComparison,
              sheetCell: sheetCell,
            ),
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
      of: find.byType(CalligraphyCanvas),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter != null,
      ),
    ),
  );
  for (final size in _sizes) {
    final canvas = RecordingCanvas();
    paint.painter!.paint(canvas, Size(size, size));
    recorded['$label size=${size.toInt()}'] = canvas.log;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final scenarios = PainterScenarios();
  final realReference = _glyph.strokes;

  final cases = <String, Widget>{
    'empty': _host(),
    'one flat stroke': _host(strokes: [_flatStroke]),
    'pressure stroke': _host(strokes: [_pressureStroke]),
    'near-flat pressure stroke': _host(strokes: [_nearFlatPressureStroke]),
    'pressure deviation 0.045 is a pressure stroke':
        _host(strokes: [_justAboveThresholdStroke]),
    'pressure deviation 0.035 is a flat polyline':
        _host(strokes: [_justBelowThresholdStroke]),
    'several strokes': _host(
      strokes: [_flatStroke, _pressureStroke, _nearFlatPressureStroke],
    ),
    'single-point stroke': _host(strokes: [_singlePointStroke]),
    'single-point among strokes':
        _host(strokes: [_singlePointStroke, _pressureStroke]),
    'reference only, no flags': _host(reference: realReference),
    'all guides, no active': _host(
      reference: realReference,
      showAllGuides: true,
    ),
    'all guides, active 0': _host(
      reference: realReference,
      showAllGuides: true,
      activeGuide: 0,
    ),
    'all guides, active last with strokes': _host(
      reference: realReference,
      showAllGuides: true,
      activeGuide: realReference.length - 1,
      strokes: [_pressureStroke],
    ),
    'all guides, active out of range': _host(
      reference: realReference,
      showAllGuides: true,
      activeGuide: realReference.length,
    ),
    'all guides, negative active': _host(
      reference: realReference,
      showAllGuides: true,
      activeGuide: -1,
    ),
    'ghost hint': _host(reference: realReference, showGhostHint: true),
    'ghost hint with all guides and active': _host(
      reference: realReference,
      showGhostHint: true,
      showAllGuides: true,
      activeGuide: 1,
    ),
    'overlay comparison': _host(
      reference: realReference,
      showOverlayComparison: true,
      strokes: [_flatStroke, _pressureStroke],
    ),
    'overlay and ghost hint': _host(
      reference: realReference,
      showOverlayComparison: true,
      showGhostHint: true,
    ),
    'overlay, all guides and active': _host(
      reference: realReference,
      showOverlayComparison: true,
      showAllGuides: true,
      activeGuide: 0,
    ),
    'literal reference, all guides, active 0': _host(
      reference: _literalReference,
      showAllGuides: true,
      activeGuide: 0,
    ),
    'literal reference, single-point active': _host(
      reference: _literalReference,
      showAllGuides: true,
      activeGuide: 1,
    ),
    'literal reference, tiny-move active': _host(
      reference: _literalReference,
      showAllGuides: true,
      activeGuide: 2,
    ),
    'empty reference with all guides':
        _host(showAllGuides: true, activeGuide: 0),
    'sheet cell': _host(
      sheetCell: true,
      reference: realReference,
      showGhostHint: true,
      strokes: [_pressureStroke],
    ),
    'washi theme': _host(
      theme: ShirubeThemeId.washi,
      reference: realReference,
      showAllGuides: true,
      activeGuide: 0,
      strokes: [_pressureStroke],
    ),
    'dark theme': _host(
      theme: ShirubeThemeId.dark,
      reference: realReference,
      showAllGuides: true,
      activeGuide: 0,
      strokes: [_pressureStroke],
    ),
    'light theme': _host(
      theme: ShirubeThemeId.light,
      reference: realReference,
      showAllGuides: true,
      activeGuide: 0,
      strokes: [_pressureStroke],
    ),
  };

  for (final entry in cases.entries) {
    scenarios.add(entry.key, (tester, recorded) async {
      await tester.pumpWidget(entry.value);
      _capture(tester, recorded, entry.key);
    });
  }

  scenarios.add('in-progress stroke is painted along with completed ones',
      (tester, recorded) async {
    await tester.pumpWidget(_host(strokes: [_flatStroke]));
    final origin = tester.getTopLeft(find.byType(CalligraphyCanvas));
    final gesture = await tester.startGesture(origin + const Offset(60, 60));
    await gesture.moveTo(origin + const Offset(120, 150));
    await gesture.moveTo(origin + const Offset(200, 90));
    await tester.pump();
    _capture(tester, recorded, 'active stroke over completed');
    await gesture.up();
    await tester.pump();
  });

  scenarios.add('active stroke with a single point is not painted',
      (tester, recorded) async {
    await tester.pumpWidget(_host());
    final origin = tester.getTopLeft(find.byType(CalligraphyCanvas));
    final gesture = await tester.startGesture(origin + const Offset(60, 60));
    await tester.pump();
    _capture(tester, recorded, 'active stroke single point');
    await gesture.up();
    await tester.pump();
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
      updateEnvVar: 'UPDATE_CALLIGRAPHY_SNAPSHOT',
    );
  });
}
