import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:shirube_core/shirube_core.dart';

/// Draws the shareable progress card. It only receives strings that were
/// already localised and counted, so what appears on it is exactly what the
/// caller chose to show: never a name, an email or a review history.
class ProgressCardRenderer {
  static const double _width = 1080;
  static const double _height = 1350;
  static const double _margin = 96;
  static const Color _paper = Color(0xFFF5F0E6);
  static const Color _ink = Color(0xFF1B1B1F);
  static const Color _muted = Color(0xFF6B6558);
  static const Color _accent = Color(0xFF2F4B7C);

  static Future<Uint8List> toPng({
    required String title,
    required List<(String, String)> stats,
    required String footer,
  }) async {
    if (stats.isEmpty) {
      throw const DomainError('PROGRESS_CARD_EMPTY');
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, _width, _height));
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _width, _height),
      Paint()..color = _paper,
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 18, _height),
      Paint()..color = _accent,
    );

    var y = 120.0;
    y += _draw(canvas, 'Shirube', _margin, y, 84, FontWeight.w700, _ink);
    y += 16;
    y += _draw(canvas, title, _margin, y, 40, FontWeight.w400, _muted);
    y += 90;
    for (final (label, value) in stats) {
      y += _draw(canvas, value, _margin, y, 168, FontWeight.w700, _accent);
      y += _draw(canvas, label, _margin, y, 38, FontWeight.w400, _muted);
      y += 64;
    }
    _draw(canvas, footer, _margin, _height - 130, 34, FontWeight.w400, _muted);

    final image =
        await recorder.endRecording().toImage(_width.round(), _height.round());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) {
      throw const DomainError('PROGRESS_CARD_RENDER_FAILED');
    }
    return data.buffer.asUint8List();
  }

  /// Returns the painted height so callers can stack lines.
  static double _draw(Canvas canvas, String text, double x, double y,
      double size, FontWeight weight, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'NotoSansJP',
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: 1.15,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: _width - _margin * 2);
    painter.paint(canvas, Offset(x, y));
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
