import '../errors/domain_error.dart';
import 'bundles/en.dart';
import 'bundles/es.dart';
import 'bundles/pt_br.dart';

/// Open BCP-47 locale registry without a closed enum of languages.
class LocaleRegistry {
  LocaleRegistry({
    this.fallbackLocale = 'en',
    Map<String, Map<String, String>>? initialBundles,
  }) : _bundles = <String, Map<String, String>>{} {
    if (initialBundles != null) {
      for (final entry in initialBundles.entries) {
        registerLocale(entry.key, entry.value);
      }
    }
  }

  factory LocaleRegistry.withBuiltInLocales() {
    return LocaleRegistry(
      fallbackLocale: 'en',
      initialBundles: const <String, Map<String, String>>{
        'en': enBundle,
        'pt-BR': ptBrBundle,
        'es': esBundle,
      },
    );
  }

  final String fallbackLocale;
  final Map<String, Map<String, String>> _bundles;

  static final RegExp _placeholderPattern = RegExp(r'\{([a-zA-Z0-9_]+)\}');

  Set<String> get registeredLocales => Set<String>.unmodifiable(_bundles.keys);

  Map<String, Map<String, String>> get allBundles =>
      Map<String, Map<String, String>>.unmodifiable(
        _bundles.map(
          (key, value) => MapEntry<String, Map<String, String>>(
            key,
            Map<String, String>.unmodifiable(value),
          ),
        ),
      );

  void registerLocale(String bcp47Tag, Map<String, String> entries) {
    final normalized = normalizeLocaleTag(bcp47Tag);
    if (normalized.isEmpty) {
      throw const DomainError('I18N_INVALID_LOCALE');
    }
    _bundles[normalized] = Map<String, String>.from(entries);
  }

  String t(
    String locale,
    String key, [
    Map<String, Object> params = const <String, Object>{},
  ]) {
    final template = _resolveTemplate(locale, key);
    if (template == null) {
      throw DomainError('I18N_KEY_NOT_FOUND', <String, Object?>{
        'locale': locale,
        'key': key,
      });
    }
    return template.replaceAllMapped(_placeholderPattern, (match) {
      final name = match.group(1)!;
      if (!params.containsKey(name)) {
        throw DomainError('I18N_MISSING_PARAM', <String, Object?>{
          'key': key,
          'param': name,
        });
      }
      return params[name].toString();
    });
  }

  /// Codes without a dedicated `error.<CODE>` entry still surface through
  /// `error.generic`, so a new domain code never crashes the UI with
  /// I18N_KEY_NOT_FOUND before its message is written.
  String errorMessage(String locale, String code) {
    final key = 'error.$code';
    if (_resolveTemplate(locale, key) != null) {
      return t(locale, key);
    }
    return t(locale, 'error.generic', <String, Object>{'code': code});
  }

  String? _resolveTemplate(String locale, String key) {
    for (final candidate in fallbackChain(locale, fallbackLocale)) {
      final bundle = _bundles[candidate];
      if (bundle != null && bundle.containsKey(key)) {
        return bundle[key];
      }
    }
    return null;
  }

  static String normalizeLocaleTag(String raw) {
    final trimmed = raw.trim().replaceAll('_', '-');
    if (trimmed.isEmpty) {
      return '';
    }
    final parts = trimmed.split('-').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) {
      return '';
    }
    final normalized = <String>[parts.first.toLowerCase()];
    for (var i = 1; i < parts.length; i++) {
      final subtag = parts[i];
      if (subtag.length == 2) {
        normalized.add(subtag.toUpperCase());
      } else if (subtag.length == 4) {
        normalized.add(
          subtag[0].toUpperCase() + subtag.substring(1).toLowerCase(),
        );
      } else {
        normalized.add(subtag.toLowerCase());
      }
    }
    return normalized.join('-');
  }

  static List<String> fallbackChain(String locale, String fallbackLocale) {
    final normalized = normalizeLocaleTag(locale);
    final chain = <String>[];
    if (normalized.isNotEmpty) {
      final parts = normalized.split('-');
      for (var i = parts.length; i >= 1; i--) {
        chain.add(parts.sublist(0, i).join('-'));
      }
    }
    final normalizedFallback = normalizeLocaleTag(fallbackLocale);
    if (normalizedFallback.isNotEmpty && !chain.contains(normalizedFallback)) {
      chain.add(normalizedFallback);
    }
    return chain;
  }

  /// Resolves an open-locale value map (used by mnemonics, grammar, and words).
  static String resolveLocalizedMap(
    Map<String, String> values,
    String locale, {
    String fallbackLocale = 'en',
  }) {
    if (values.isEmpty) {
      return '';
    }
    final normalizedMap = <String, String>{
      for (final entry in values.entries)
        normalizeLocaleTag(entry.key): entry.value,
    };
    for (final candidate in fallbackChain(locale, fallbackLocale)) {
      final hit = normalizedMap[candidate];
      if (hit != null && hit.isNotEmpty) {
        return hit;
      }
    }
    return values.values.first;
  }
}
