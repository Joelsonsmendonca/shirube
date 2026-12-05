import 'package:meta/meta.dart';

@immutable
class LocaleParityReport {
  const LocaleParityReport({
    required this.missingKeys,
    required this.extraKeys,
    required this.placeholderMismatches,
  });

  final Map<String, Set<String>> missingKeys;
  final Map<String, Set<String>> extraKeys;
  final Map<String, Set<String>> placeholderMismatches;

  bool get isValid =>
      missingKeys.values.every((s) => s.isEmpty) &&
      extraKeys.values.every((s) => s.isEmpty) &&
      placeholderMismatches.values.every((s) => s.isEmpty);

  String describeIssues() {
    if (isValid) {
      return 'All locales have 100% key and placeholder parity.';
    }
    final buffer = StringBuffer();
    for (final entry in missingKeys.entries) {
      if (entry.value.isNotEmpty) {
        buffer
            .writeln('[${entry.key}] missing keys: ${entry.value.join(', ')}');
      }
    }
    for (final entry in extraKeys.entries) {
      if (entry.value.isNotEmpty) {
        buffer.writeln('[${entry.key}] extra keys: ${entry.value.join(', ')}');
      }
    }
    for (final entry in placeholderMismatches.entries) {
      if (entry.value.isNotEmpty) {
        buffer.writeln(
          '[${entry.key}] placeholder mismatches: ${entry.value.join(', ')}',
        );
      }
    }
    return buffer.toString().trim();
  }
}

class LocaleParityChecker {
  static final RegExp _placeholderPattern = RegExp(r'\{([a-zA-Z0-9_]+)\}');

  static LocaleParityReport check({
    required String baseLocale,
    required Map<String, Map<String, String>> bundles,
  }) {
    final base = bundles[baseLocale];
    if (base == null) {
      return LocaleParityReport(
        missingKeys: <String, Set<String>>{
          baseLocale: <String>{'<BASE_LOCALE_MISSING>'},
        },
        extraKeys: const <String, Set<String>>{},
        placeholderMismatches: const <String, Set<String>>{},
      );
    }

    final baseKeys = base.keys.toSet();
    final missingKeys = <String, Set<String>>{};
    final extraKeys = <String, Set<String>>{};
    final placeholderMismatches = <String, Set<String>>{};

    for (final entry in bundles.entries) {
      if (entry.key == baseLocale) {
        continue;
      }
      final localeKeys = entry.value.keys.toSet();
      missingKeys[entry.key] = baseKeys.difference(localeKeys);
      extraKeys[entry.key] = localeKeys.difference(baseKeys);

      final mismatched = <String>{};
      for (final sharedKey in baseKeys.intersection(localeKeys)) {
        final expectedPlaceholders = _extractPlaceholders(base[sharedKey]!);
        final actualPlaceholders =
            _extractPlaceholders(entry.value[sharedKey]!);
        if (expectedPlaceholders.length != actualPlaceholders.length ||
            !expectedPlaceholders.containsAll(actualPlaceholders)) {
          mismatched.add(sharedKey);
        }
      }
      placeholderMismatches[entry.key] = mismatched;
    }

    return LocaleParityReport(
      missingKeys: missingKeys,
      extraKeys: extraKeys,
      placeholderMismatches: placeholderMismatches,
    );
  }

  static Set<String> _extractPlaceholders(String template) {
    return _placeholderPattern
        .allMatches(template)
        .map((match) => match.group(1)!)
        .toSet();
  }
}
