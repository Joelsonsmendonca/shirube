import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

import 'jlpt/n5_coverage.dart';

/// Prints what the Tanos N5 lists hold that the app does not teach yet.
///
/// Usage (from src/core):
///   dart run tool/n5_coverage.dart
void main() {
  final indexJson = File(StudyContent.indexAsset).readAsStringSync();
  final content = StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in StudyContentCodec.parseIndex(indexJson).files)
        path: File('${StudyContent.catalogDir}/$path').readAsStringSync(),
    },
  );
  final gaps = n5Gaps(content);
  stdout
    ..writeln('grammar ${gaps.grammar.length}: ${gaps.grammar.join('  ')}')
    ..writeln('kanji ${gaps.kanji.length}: ${gaps.kanji.join()}')
    ..writeln('vocab ${gaps.vocab.length}: ${gaps.vocab.join('  ')}');
}
