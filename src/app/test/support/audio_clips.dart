import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

final AudioManifest bundledAudio = AudioManifest.fromJson(
  jsonDecode(File('assets/audio/manifest.json').readAsStringSync())
      as Map<String, Object?>,
);

bool hasClip(String key) {
  final path = bundledAudio.pathFor(key);
  if (path == null) return false;
  final file = File('assets/audio/$path');
  return file.existsSync() && file.lengthSync() > 0;
}
