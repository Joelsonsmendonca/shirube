import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('KanjiVG 0..109 parser against all 228 real Kana and Kanji SVGs', () {
    test(
        'parses every embedded Kana SVG cleanly within 0..109 coordinate bounds',
        () {
      final dir = Directory('assets/kanjivg');
      expect(dir.existsSync(), isTrue, reason: 'assets/kanjivg must exist');

      final svgFiles = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.svg'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      // 92 basic kana, 50 with dakuten or handakuten, 6 small ya/yu/yo and 80
      // first-grade kanji.
      expect(svgFiles.length, equals(228));

      for (final file in svgFiles) {
        final content = file.readAsStringSync();
        final glyph = KanjiVgParser.parseSvg(content);
        expect(
          glyph.strokes,
          isNotEmpty,
          reason: 'Expected >= 1 stroke in ${file.path}',
        );
        for (final stroke in glyph.strokes) {
          expect(
            stroke.points.length,
            greaterThanOrEqualTo(2),
            reason: 'Expected sampled polyline in ${file.path}',
          );
          for (final point in stroke.points) {
            expect(point.x.isFinite, isTrue);
            expect(point.y.isFinite, isTrue);
            expect(point.x, inInclusiveRange(-5.0, 114.0));
            expect(point.y, inInclusiveRange(-5.0, 114.0));
          }
        }
      }
    });

    test('throws explicit DomainError on malformed SVG input', () {
      expect(
        () => KanjiVgParser.parseSvg('<not-valid-xml'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'KANJIVG_INVALID_SVG')),
      );
    });
  });

  group('Gentle stroke validation and palm-tap protection', () {
    const validator = StrokeValidator();
    final referenceStroke = StrokePolyline(<StrokePoint>[
      const StrokePoint(20, 30),
      const StrokePoint(50, 30),
      const StrokePoint(85, 30),
    ]);

    test(
        'ignores accidental palm taps, empty strokes, and single-point touches without NaN',
        () {
      final emptyResult = validator.validateGuided(
        drawnPoints: const <StrokePoint>[],
        reference: referenceStroke,
        canvasSize: 300,
      );
      expect(emptyResult.status, equals(GuidedStrokeStatus.ignored));
      expect(emptyResult.meanDeviationRatio.isFinite, isTrue);

      final singlePoint = validator.validateGuided(
        drawnPoints: const <StrokePoint>[StrokePoint(100, 100)],
        reference: referenceStroke,
        canvasSize: 300,
      );
      expect(singlePoint.status, equals(GuidedStrokeStatus.ignored));

      final microTap = validator.validateGuided(
        drawnPoints: const <StrokePoint>[
          StrokePoint(100, 100),
          StrokePoint(101, 101),
        ],
        reference: referenceStroke,
        canvasSize: 300,
      );
      expect(microTap.status, equals(GuidedStrokeStatus.ignored));
    });

    test(
        'accepts guided stroke within ~18% margin when start and direction match',
        () {
      // Canvas size 218 => scale factor 0.5 into 0..109 space.
      // Slight +10 unit vertical offset (~9.2% of 109) is well within ~18%.
      final drawn = <StrokePoint>[
        const StrokePoint(44, 80), // (22, 40)
        const StrokePoint(104, 82), // (52, 41)
        const StrokePoint(172, 78), // (86, 39)
      ];

      final result = validator.validateGuided(
        drawnPoints: drawn,
        reference: referenceStroke,
        canvasSize: 218,
      );

      expect(result.status, equals(GuidedStrokeStatus.accepted));
      expect(result.meanDeviationRatio, lessThanOrEqualTo(0.18));
    });

    test('rejects guided stroke drawn in reverse direction', () {
      final reversed = <StrokePoint>[
        const StrokePoint(170, 60), // (85, 30)
        const StrokePoint(100, 60), // (50, 30)
        const StrokePoint(40, 60), // (20, 30)
      ];

      final result = validator.validateGuided(
        drawnPoints: reversed,
        reference: referenceStroke,
        canvasSize: 218,
      );

      expect(result.status, equals(GuidedStrokeStatus.wrongDirection));
    });

    test('rejects guided stroke far outside the ~18% tolerance margin', () {
      final farAway = <StrokePoint>[
        const StrokePoint(40, 180), // (20, 90)
        const StrokePoint(100, 180), // (50, 90)
        const StrokePoint(170, 180), // (85, 90)
      ];

      final result = validator.validateGuided(
        drawnPoints: farAway,
        reference: referenceStroke,
        canvasSize: 218,
      );

      expect(result.status, equals(GuidedStrokeStatus.offPath));
    });

    test(
        'evaluates freehand recall non-punitively with overlay comparison metrics',
        () {
      final freehand = validator.compareFreehand(
        drawnStrokes: <List<StrokePoint>>[
          const <StrokePoint>[
            StrokePoint(42, 64),
            StrokePoint(102, 62),
            StrokePoint(168, 60),
          ],
        ],
        referenceStrokes: <StrokePolyline>[referenceStroke],
        canvasSize: 218,
      );

      expect(freehand.normalizedDrawnStrokes.length, equals(1));
      expect(freehand.strokeCountMatched, isTrue);
      expect(freehand.overallSimilarity, greaterThan(0.75));
    });
  });
}
