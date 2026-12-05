import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shirube_core/shirube_core.dart';

/// Reads the study catalog the app ships, straight from its folder.
StudyContent loadCatalog(String dir) {
  String read(String path) {
    final file = File(p.join(dir, path));
    if (!file.existsSync()) {
      throw DomainError('MCP_CATALOG_NOT_FOUND', <String, Object?>{
        'file': path,
      });
    }
    return file.readAsStringSync();
  }

  final indexJson = read('index.json');
  return StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in StudyContentCodec.parseIndex(indexJson).files)
        path: read(path),
    },
  );
}

/// shirube-mcp ships in an mcp/bin folder inside the app install, and the
/// catalog sits in the app's Flutter assets, whose place differs per desktop
/// bundle layout. Run from source, it falls back to the core package folder.
String? findCatalogDir({String? executable, Uri? script}) {
  const tail = 'flutter_assets/packages/shirube_core/assets/catalog';
  final exeDir = p.dirname(executable ?? Platform.resolvedExecutable);
  final scriptUri = script ?? Platform.script;
  final candidates = <String>[
    // Linux bundle and Windows Release folder: <app>/mcp/bin.
    p.join(exeDir, '..', '..', 'data', tail),
    // macOS: Shirube.app/Contents/Helpers/mcp/bin, where signed helper code goes.
    p.join(
      exeDir,
      '..',
      '..',
      '..',
      'Frameworks',
      'App.framework',
      'Resources',
      tail,
    ),
    if (scriptUri.scheme == 'file')
      p.join(
        p.dirname(p.fromUri(scriptUri)),
        '..',
        '..',
        'core',
        'assets',
        'catalog',
      ),
  ];
  for (final dir in candidates.map(p.normalize)) {
    if (File(p.join(dir, 'index.json')).existsSync()) return dir;
  }
  return null;
}
