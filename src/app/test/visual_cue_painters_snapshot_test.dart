import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/visual_cue_painters.dart';

const _fixturePath = 'test/fixtures/visual_cue_calls.txt';
const _sizes = <double>[109, 218];

double _r(num v) {
  final rounded = double.parse(v.toStringAsFixed(3));
  return rounded == 0 ? 0 : rounded;
}

String _hex(ui.Color c) => c.toARGB32().toRadixString(16).padLeft(8, '0');

String _describe(Object? v) {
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
    return 'Path(bounds=${_describe(v.getBounds())},length=${_r(length)},'
        'contours=${metrics.length})';
  }
  if (v is ui.Paragraph) {
    return 'Paragraph(${_r(v.width)},${_r(v.height)},${_r(v.longestLine)})';
  }
  if (v is Iterable) return '[${v.map(_describe).join(',')}]';
  if (v is Enum) return v.name;
  return v.toString();
}

class _RecordingCanvas implements ui.Canvas {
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
    final args = invocation.positionalArguments.map(_describe).join(' ');
    final named = invocation.namedArguments.entries
        .map((e) =>
            '${e.key.toString().replaceAll(RegExp(r'Symbol\("|"\)'), '')}'
            '=${_describe(e.value)}')
        .join(' ');
    log.add([name, args, named].where((s) => s.isNotEmpty).join(' '));
    return null;
  }
}

String _snapshot(Map<String, List<String>> calls) {
  final buffer = StringBuffer();
  calls.forEach((header, lines) {
    buffer.writeln(header);
    for (final line in lines) {
      buffer.writeln('  $line');
    }
  });
  return buffer.toString();
}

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
          final canvas = _RecordingCanvas();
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
    final actual = _snapshot(recorded);
    final fixture = File(_fixturePath);

    if (Platform.environment['UPDATE_VISUAL_CUE_SNAPSHOT'] == '1') {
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
  });
}
