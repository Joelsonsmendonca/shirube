import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

StudyContent loadTestContent() {
  final indexJson = File(StudyContent.indexAsset).readAsStringSync();
  return StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in StudyContentCodec.parseIndex(indexJson).files)
        path: File('${StudyContent.catalogDir}/$path').readAsStringSync(),
    },
  );
}
