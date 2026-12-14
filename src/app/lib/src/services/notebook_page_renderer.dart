import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:shirube_core/shirube_core.dart';

import 'local_store.dart';

/// Draws a saved notebook page as a PNG so it can leave the app: the page
/// only exists as stroke coordinates, which nothing else can open.
class NotebookPageRenderer {
  static const int _maxColumns = 4;

  static Future<Uint8List> toPng(SavedNotebookPage page) async {
    if (page.boxes.isEmpty) {
      throw DomainError('NOTEBOOK_PAGE_EMPTY', <String, Object?>{
        'pageId': page.id,
      });
    }
    final count = page.boxes.length;
    final columns = math.min(_maxColumns, count);
    final rows = (count / columns).ceil();
    // A free-writing page has a single large box; a practice sheet has many
    // small ones, so the cell grows when there is only one.
    final cell = count == 1 ? 800.0 : 200.0;
    final width = (columns * cell).round();
    final height = (rows * cell).round();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFF5F0E6),
    );
    final grid = ui.Paint()
      ..color = const ui.Color(0xFFBDB5A6)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2;
    final ink = ui.Paint()
      ..color = const ui.Color(0xFF1B1B1F)
      ..style = ui.PaintingStyle.stroke
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeWidth = cell * 0.04;
    final dot = ui.Paint()..color = ink.color;
    final scale = cell / KanjiVgGlyph.coordinateSize;

    for (var i = 0; i < count; i++) {
      final origin = ui.Offset((i % columns) * cell, (i ~/ columns) * cell);
      final bounds = origin & ui.Size(cell, cell);
      canvas.save();
      canvas.clipRect(bounds);
      for (final stroke in page.boxes[i]) {
        ui.Offset at(StrokePoint p) =>
            origin + ui.Offset(p.x * scale, p.y * scale);
        if (stroke.length == 1) {
          canvas.drawCircle(at(stroke.first), cell * 0.025, dot);
        } else if (stroke.length > 1) {
          final path = ui.Path()
            ..moveTo(at(stroke.first).dx, at(stroke.first).dy);
          for (final point in stroke.skip(1)) {
            path.lineTo(at(point).dx, at(point).dy);
          }
          canvas.drawPath(path, ink);
        }
      }
      canvas.restore();
      canvas.drawRect(bounds.deflate(1), grid);
    }

    final image = await recorder.endRecording().toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) {
      throw const DomainError('NOTEBOOK_PAGE_RENDER_FAILED');
    }
    return data.buffer.asUint8List();
  }
}
