import 'dart:convert';

import '../errors/domain_error.dart';
import '../i18n/locale_registry.dart';

/// "What's new" lines published next to an installer as notes.json, one list
/// per BCP-47 locale. Kept out of latest.json on purpose: installed 0.1.0
/// clients reject unknown manifest fields and would stop updating.
class ReleaseNotes {
  const ReleaseNotes._(this.version, this._byLocale);

  static const int maxLines = 20;
  static const int maxLineLength = 300;
  static const String requiredLocale = 'en';

  factory ReleaseNotes.parseJson(
    String raw, {
    required String expectedVersion,
  }) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      throw const DomainError('RELEASE_NOTES_INVALID_JSON');
    }
    if (parsed is! Map<String, Object?>) {
      throw const DomainError('RELEASE_NOTES_INVALID_JSON');
    }
    for (final key in parsed.keys) {
      if (key != 'version' && key != 'notes') {
        throw DomainError(
            'RELEASE_NOTES_UNKNOWN_FIELD', <String, Object?>{'field': key});
      }
    }
    if (parsed['version'] != expectedVersion) {
      throw const DomainError(
          'RELEASE_NOTES_INVALID_FIELD', <String, Object?>{'field': 'version'});
    }
    final notes = parsed['notes'];
    if (notes is! Map<String, Object?> || notes.isEmpty) {
      throw const DomainError(
          'RELEASE_NOTES_INVALID_FIELD', <String, Object?>{'field': 'notes'});
    }
    final byLocale = <String, List<String>>{};
    for (final entry in notes.entries) {
      final locale = LocaleRegistry.normalizeLocaleTag(entry.key);
      final lines = entry.value;
      if (locale.isEmpty ||
          lines is! List<Object?> ||
          lines.isEmpty ||
          lines.length > maxLines ||
          !lines.every((l) =>
              l is String &&
              l.trim().isNotEmpty &&
              l.length <= maxLineLength)) {
        throw DomainError('RELEASE_NOTES_INVALID_FIELD',
            <String, Object?>{'field': 'notes.${entry.key}'});
      }
      byLocale[locale] = List<String>.unmodifiable(lines.cast<String>());
    }
    if (!byLocale.containsKey(requiredLocale)) {
      throw const DomainError('RELEASE_NOTES_INVALID_FIELD',
          <String, Object?>{'field': 'notes.$requiredLocale'});
    }
    return ReleaseNotes._(expectedVersion, byLocale);
  }

  final String version;
  final Map<String, List<String>> _byLocale;

  bool hasExactLocale(String locale) =>
      _byLocale.containsKey(LocaleRegistry.normalizeLocaleTag(locale));

  List<String> linesFor(String locale) {
    for (final candidate in LocaleRegistry.fallbackChain(
        LocaleRegistry.normalizeLocaleTag(locale), requiredLocale)) {
      final lines = _byLocale[candidate];
      if (lines != null) return lines;
    }
    return _byLocale[requiredLocale]!;
  }
}
