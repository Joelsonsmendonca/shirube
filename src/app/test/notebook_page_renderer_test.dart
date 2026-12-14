import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notebook_page_renderer.dart';
import 'package:shirube_core/shirube_core.dart';

SavedNotebookPage _page(List<List<List<StrokePoint>>> boxes) =>
    SavedNotebookPage(
      id: 'nb-1',
      title: 'Page',
      savedAtUtc: DateTime.utc(2026, 12, 1),
      boxes: boxes,
    );

List<StrokePoint> _diagonal() => <StrokePoint>[
      for (var i = 0; i <= 10; i++) StrokePoint(10.0 * i + 5, 10.0 * i + 5),
    ];

Future<(ui.Image, Uint8List)> _decode(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return (frame.image, data!.buffer.asUint8List());
}

int _inkPixels(Uint8List rgba) {
  var ink = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    final luminance = (rgba[i] + rgba[i + 1] + rgba[i + 2]) / 3;
    if (luminance < 90) ink++;
  }
  return ink;
}

void main() {
  testWidgets('a page with strokes becomes a PNG with ink on it',
      (tester) async {
    await tester.runAsync(() async {
      final png =
          await NotebookPageRenderer.toPng(_page(<List<List<StrokePoint>>>[
        <List<StrokePoint>>[_diagonal()],
        <List<StrokePoint>>[],
      ]));

      expect(png.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
      final (image, rgba) = await _decode(png);
      expect(image.width, greaterThan(0));
      expect(_inkPixels(rgba), greaterThan(50));
    });
  });

  testWidgets('an empty page is a valid image with no ink', (tester) async {
    await tester.runAsync(() async {
      final png = await NotebookPageRenderer.toPng(
          _page(<List<List<StrokePoint>>>[<List<StrokePoint>>[]]));

      final (_, rgba) = await _decode(png);
      expect(_inkPixels(rgba), 0);
    });
  });

  testWidgets('a page with no boxes at all is rejected, not rendered blank',
      (tester) async {
    await tester.runAsync(() async {
      await expectLater(
        NotebookPageRenderer.toPng(_page(<List<List<StrokePoint>>>[])),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'NOTEBOOK_PAGE_EMPTY')),
      );
    });
  });

  testWidgets('points outside the glyph box do not paint into other boxes',
      (tester) async {
    await tester.runAsync(() async {
      final far = <StrokePoint>[
        const StrokePoint(-500, -500),
        const StrokePoint(900, 900),
      ];
      final png =
          await NotebookPageRenderer.toPng(_page(<List<List<StrokePoint>>>[
        <List<StrokePoint>>[far],
        <List<StrokePoint>>[],
      ]));

      final (image, rgba) = await _decode(png);
      // The second box holds no stroke; whatever the first one drew must stay
      // inside its own cell, so the right half of the image keeps its paper.
      final rightHalfInk = <int>[
        for (var y = 0; y < image.height; y++)
          for (var x = image.width ~/ 2 + 8; x < image.width; x++)
            (rgba[(y * image.width + x) * 4] +
                    rgba[(y * image.width + x) * 4 + 1] +
                    rgba[(y * image.width + x) * 4 + 2]) ~/
                3,
      ].where((l) => l < 90).length;
      expect(rightHalfInk, 0);
    });
  });
}
