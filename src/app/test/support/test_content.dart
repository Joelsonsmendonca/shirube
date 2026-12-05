import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

/// The same JSON files the app loads from the shirube_core package assets.
StudyContent testContent() {
  String read(String path) => File('../core/$path').readAsStringSync();
  final indexJson = read(StudyContent.indexAsset);
  return StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in StudyContentCodec.parseIndex(indexJson).files)
        path: read('${StudyContent.catalogDir}/$path'),
    },
  );
}
