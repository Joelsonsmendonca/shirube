import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/progress_card_renderer.dart';
import 'package:shirube_core/shirube_core.dart';

const _stats = <(String, String)>[
  ('Current streak', '12'),
  ('Reviews so far', '340'),
  ('Days studied in the last 28 days', '19'),
];

Future<(ui.Image, Uint8List)> _decode(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return (frame.image, data!.buffer.asUint8List());
}

void main() {
  testWidgets('the card is a 1080x1350 PNG with ink on paper', (tester) async {
    await tester.runAsync(() async {
      final png = await ProgressCardRenderer.toPng(
        title: 'My Japanese study',
        stats: _stats,
        footer: 'Made with Shirube',
      );

      expect(png.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
      final (image, rgba) = await _decode(png);
      expect((image.width, image.height), (1080, 1350));
      var ink = 0;
      for (var i = 0; i < rgba.length; i += 4) {
        if ((rgba[i] + rgba[i + 1] + rgba[i + 2]) / 3 < 90) ink++;
      }
      expect(ink, greaterThan(500));
    });
  });

  // The test font draws every glyph as the same block, so the values differ
  // in length rather than in digits.
  testWidgets('different numbers produce a different picture', (tester) async {
    await tester.runAsync(() async {
      final a = await ProgressCardRenderer.toPng(
          title: 'T', stats: _stats, footer: 'F');
      final b = await ProgressCardRenderer.toPng(
          title: 'T',
          stats: const <(String, String)>[
            ('Current streak', '1234567'),
            ('Reviews so far', '340'),
            ('Days studied in the last 28 days', '19'),
          ],
          footer: 'F');

      expect(a, isNot(b));
    });
  });

  testWidgets('a card with no stats is rejected', (tester) async {
    await tester.runAsync(() async {
      await expectLater(
        ProgressCardRenderer.toPng(
            title: 'T', stats: const <(String, String)>[], footer: 'F'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'PROGRESS_CARD_EMPTY')),
      );
    });
  });
}
