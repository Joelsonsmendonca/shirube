import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every catalog story illustration resolves to a localized asset', () {
    final directory = Directory('../core/assets/catalog/reading');
    final readingFiles = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'));
    final imagePaths = <String>[];

    for (final file in readingFiles) {
      final root = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final reading = root['reading'];
      if (reading is! Map<String, Object?>) continue;
      final scenes = reading['scenes'];
      if (scenes is! List<Object?>) continue;
      for (final scene in scenes.whereType<Map<String, Object?>>()) {
        final image = scene['image'];
        if (image is! String) continue;
        imagePaths.add(image);
        expect(File(image).existsSync(), isTrue, reason: image);
        expect(scene['alt'], isA<Map<String, Object?>>());
        final alt = scene['alt']! as Map<String, Object?>;
        expect(alt.keys, containsAll(<String>['pt-BR', 'en', 'es']));
        expect(alt.values.every((value) => value is String && value.isNotEmpty),
            isTrue);
      }
    }

    expect(imagePaths, hasLength(21));
    expect(imagePaths.toSet(), hasLength(imagePaths.length));
  });
}
