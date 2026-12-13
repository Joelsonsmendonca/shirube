import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

import 'story_site/story_site.dart';

const String siteDir = '../../docs/site';

/// Regenerates the static story sample under `docs/site/stories/` from the
/// same catalog files the app ships. `test/story_site_test.dart` fails while
/// the committed pages differ from this output.
///
/// Usage (from src/core):
///   dart run tool/build_story_site.dart
void main() {
  final indexFile = File(StudyContent.indexAsset);
  if (!indexFile.existsSync()) {
    stderr.writeln('Run from src/core (missing ${StudyContent.indexAsset}).');
    exitCode = 2;
    return;
  }
  final build = buildStorySite();

  // The folder holds only generated output, so a clean rebuild drops pages and
  // assets of stories that left the sample.
  final out = Directory('$siteDir/stories');
  if (out.existsSync()) out.deleteSync(recursive: true);

  for (final entry in build.files.entries) {
    File('$siteDir/${entry.key}')
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
  for (final entry in build.copies.entries) {
    final target = File('$siteDir/${entry.key}')..createSync(recursive: true);
    File(entry.value).copySync(target.path);
  }
  stdout.writeln(
    'OK: ${build.files.length} files and ${build.copies.length} assets '
    'written to $siteDir/stories.',
  );
}

StorySiteBuild buildStorySite() {
  final indexJson = File(StudyContent.indexAsset).readAsStringSync();
  final content = StudyContent.parse(
    indexJson: indexJson,
    files: <String, String>{
      for (final path in StudyContentCodec.parseIndex(indexJson).files)
        path: File('${StudyContent.catalogDir}/$path').readAsStringSync(),
    },
  );
  return StorySite(
    content: content,
    i18n: LocaleRegistry.withBuiltInLocales(),
    readAsset: (path) {
      final file = File(path);
      return file.existsSync() ? file.readAsBytesSync() : null;
    },
  ).build();
}
