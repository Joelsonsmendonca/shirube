import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

/// CLI validator for contributors authoring reading stories.
///
/// Usage:
///   dart run tool/validate_readings.dart
void main() {
  final indexFile = File(StudyContent.indexAsset);
  if (!indexFile.existsSync()) {
    stderr.writeln('Run from src/core (missing ${StudyContent.indexAsset}).');
    exitCode = 2;
    return;
  }
  final indexJson = indexFile.readAsStringSync();
  final index = StudyContentCodec.parseIndex(indexJson);
  final files = <String, String>{
    for (final path in index.files)
      path: File('${StudyContent.catalogDir}/$path').readAsStringSync(),
  };
  try {
    final content = StudyContent.parse(indexJson: indexJson, files: files);
    stdout.writeln(
      'OK: ${content.readings.length} readings, '
      '${content.readingVocab.length} shared vocab entries validated.',
    );
  } on DomainError catch (e) {
    stderr.writeln('INVALID: ${e.code} ${e.params}');
    exitCode = 1;
  }
}
