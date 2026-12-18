import '../errors/domain_error.dart';

class AudioManifest {
  AudioManifest._(this.clips);

  static const int _schemaVersion = 1;
  static const String _format = 'm4a';
  static final RegExp _libraryPath = RegExp(r'^library/[0-9a-f]{16}\.m4a$');

  final Map<String, String> clips;

  factory AudioManifest.fromJson(Map<String, Object?> json) {
    const allowed = {'schemaVersion', 'format', 'clips'};
    if (json.keys.any((k) => !allowed.contains(k))) {
      throw const DomainError('AUDIO_MANIFEST_INVALID');
    }
    if (json['schemaVersion'] != _schemaVersion || json['format'] != _format) {
      throw const DomainError('AUDIO_MANIFEST_UNSUPPORTED');
    }
    final raw = json['clips'];
    if (raw is! Map) throw const DomainError('AUDIO_MANIFEST_INVALID');
    final clips = <String, String>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      final path = entry.value;
      if (key is! String || path is! String || !_libraryPath.hasMatch(path)) {
        throw const DomainError('AUDIO_MANIFEST_INVALID');
      }
      clips[key] = path;
    }
    return AudioManifest._(Map.unmodifiable(clips));
  }

  /// Null for an unknown key: a missing clip must not fall back to a guessed name.
  String? pathFor(String key) => clips[key];
}
