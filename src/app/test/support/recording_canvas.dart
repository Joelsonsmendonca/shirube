import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

double _r(num v) {
  final rounded = double.parse(v.toStringAsFixed(3));
  return rounded == 0 ? 0 : rounded;
}

String _hex(ui.Color c) => c.toARGB32().toRadixString(16).padLeft(8, '0');

String describeValue(Object? v) {
  if (v == null) return 'null';
  if (v is num) return _r(v).toString();
  if (v is ui.Offset) return 'Offset(${_r(v.dx)},${_r(v.dy)})';
  if (v is ui.Size) return 'Size(${_r(v.width)},${_r(v.height)})';
  if (v is ui.Rect) {
    return 'Rect(${_r(v.left)},${_r(v.top)},${_r(v.right)},${_r(v.bottom)})';
  }
  if (v is ui.Paint) {
    return 'Paint(color=${_hex(v.color)},style=${v.style.name},'
        'strokeWidth=${_r(v.strokeWidth)},cap=${v.strokeCap.name},'
        'join=${v.strokeJoin.name},mask=${v.maskFilter != null},'
        'shader=${v.shader != null})';
  }
  if (v is ui.Path) {
    final metrics = v.computeMetrics().toList();
    final length = metrics.fold<double>(0, (a, m) => a + m.length);
    return 'Path(bounds=${describeValue(v.getBounds())},length=${_r(length)},'
        'contours=${metrics.length})';
  }
  if (v is ui.Paragraph) {
    return 'Paragraph(${_r(v.width)},${_r(v.height)},${_r(v.longestLine)})';
  }
  if (v is Iterable) return '[${v.map(describeValue).join(',')}]';
  if (v is Enum) return v.name;
  return v.toString();
}

class RecordingCanvas implements ui.Canvas {
  final List<String> log = <String>[];

  @override
  int getSaveCount() => 1;

  @override
  ui.Rect getLocalClipBounds() => ui.Rect.zero;

  @override
  ui.Rect getDestinationClipBounds() => ui.Rect.zero;

  @override
  Float64List getTransform() => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName
        .toString()
        .replaceFirst('Symbol("', '')
        .replaceFirst('")', '');
    final args = invocation.positionalArguments.map(describeValue).join(' ');
    final named = invocation.namedArguments.entries
        .map((e) =>
            '${e.key.toString().replaceAll(RegExp(r'Symbol\("|"\)'), '')}'
            '=${describeValue(e.value)}')
        .join(' ');
    log.add([name, args, named].where((s) => s.isNotEmpty).join(' '));
    return null;
  }
}

String formatSnapshot(Map<String, List<String>> calls) {
  final buffer = StringBuffer();
  calls.forEach((header, lines) {
    buffer.writeln(header);
    for (final line in lines) {
      buffer.writeln('  $line');
    }
  });
  return buffer.toString();
}

/// Rewrites the fixture when [updateEnvVar] is "1"; otherwise fails at the
/// first differing line so a drawing change is easy to locate.
void expectMatchesFixture({
  required String actual,
  required String fixturePath,
  required String updateEnvVar,
}) {
  final fixture = File(fixturePath);

  if (Platform.environment[updateEnvVar] == '1') {
    fixture.createSync(recursive: true);
    fixture.writeAsStringSync(actual);
    return;
  }

  final expectedLines = fixture.readAsLinesSync();
  final actualLines = actual.split('\n');
  if (actualLines.isNotEmpty && actualLines.last.isEmpty) {
    actualLines.removeLast();
  }
  final common = expectedLines.length < actualLines.length
      ? expectedLines.length
      : actualLines.length;
  for (var i = 0; i < common; i++) {
    if (expectedLines[i] != actualLines[i]) {
      fail('Snapshot differs at line ${i + 1}\n'
          '  expected: ${expectedLines[i]}\n'
          '  actual:   ${actualLines[i]}');
    }
  }
  if (expectedLines.length != actualLines.length) {
    fail('Snapshot length differs: expected ${expectedLines.length} lines, '
        'got ${actualLines.length}; first extra line is ${common + 1}');
  }
}

typedef PaintScenario = Future<void> Function(
    WidgetTester tester, Map<String, List<String>> recorded);

class PainterScenarios {
  final _scenarios = <PaintScenario>[];

  void add(String name, PaintScenario scenario) {
    _scenarios.add(scenario);
    testWidgets(name, (tester) async {
      final recorded = <String, List<String>>{};
      await scenario(tester, recorded);
      expect(recorded, isNotEmpty, reason: name);
    });
  }

  // Fixture order follows declaration order even when tests run in isolation
  // or the runner shuffles them. Each scenario starts with fresh widget state.
  Future<Map<String, List<String>>> recordAll(WidgetTester tester) async {
    final recorded = <String, List<String>>{};
    for (final scenario in _scenarios) {
      await tester.pumpWidget(const SizedBox.shrink());
      await scenario(tester, recorded);
    }
    return recorded;
  }
}
