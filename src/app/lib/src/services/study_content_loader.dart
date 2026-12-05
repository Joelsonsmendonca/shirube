import 'package:flutter/services.dart';
import 'package:shirube_core/shirube_core.dart';

/// The files ship inside the shirube_core package, so Flutter serves them
/// under its packages/ prefix rather than at the asset path itself.
Future<StudyContent> loadStudyContent(AssetBundle bundle) async {
  Future<String> read(String path) =>
      bundle.loadString('packages/shirube_core/$path');
  final indexJson = await read(StudyContent.indexAsset);
  return StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in StudyContentCodec.parseIndex(indexJson).files)
        path: await read('${StudyContent.catalogDir}/$path'),
    },
  );
}
