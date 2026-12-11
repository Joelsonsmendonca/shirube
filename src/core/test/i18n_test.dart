import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('Open BCP-47 LocaleRegistry', () {
    test('enforces 100% key and placeholder parity across built-in locales',
        () {
      final registry = LocaleRegistry.withBuiltInLocales();
      final report = LocaleParityChecker.check(
        baseLocale: 'en',
        bundles: registry.allBundles,
      );

      expect(report.isValid, isTrue, reason: report.describeIssues());
      expect(registry.registeredLocales,
          containsAll(<String>['en', 'pt-BR', 'es']));
    });

    test('resolves BCP-47 fallback chain (ko-KR -> ko -> en) dynamically', () {
      final registry = LocaleRegistry.withBuiltInLocales()
        ..registerLocale('ko', const <String, String>{
          'app.title': '시루베',
          'study.batch_progress': '{done}/{total} 완료',
        });

      expect(registry.t('ko-KR', 'app.title'), equals('시루베'));
      expect(
        registry.t('ko-KR', 'study.batch_progress', const <String, Object>{
          'done': 3,
          'total': 5,
        }),
        equals('3/5 완료'),
      );
      // Key missing in partial community pack falls back to English.
      expect(
        registry.t('ko-KR', 'rating.good'),
        equals(registry.t('en', 'rating.good')),
      );
      // Unknown locale falls back cleanly to English.
      expect(
        registry.t('fr-CA', 'rating.again'),
        equals(registry.t('en', 'rating.again')),
      );
    });

    test(
        'interpolates named placeholders across built-in locales without concatenation',
        () {
      final registry = LocaleRegistry.withBuiltInLocales();
      for (final locale in const <String>['en', 'pt-BR', 'es']) {
        final rendered = registry.t(
          locale,
          'study.due_summary',
          const <String, Object>{'count': 12},
        );
        expect(rendered, contains('12'));
        expect(rendered, isNot(contains('{count}')));
      }
    });

    test('detects missing keys, extra keys, and mismatched placeholders', () {
      final report = LocaleParityChecker.check(
        baseLocale: 'en',
        bundles: const <String, Map<String, String>>{
          'en': <String, String>{
            'greeting': 'Hello {name}',
            'farewell': 'Bye',
          },
          'xx': <String, String>{
            'greeting': 'Hola {user}',
            'unexpected': 'Extra',
          },
        },
      );

      expect(report.isValid, isFalse);
      expect(report.missingKeys['xx'], contains('farewell'));
      expect(report.extraKeys['xx'], contains('unexpected'));
      expect(report.placeholderMismatches['xx'], contains('greeting'));
    });

    test('throws explicit DomainError when translating an unknown key', () {
      final registry = LocaleRegistry.withBuiltInLocales();
      expect(
        () => registry.t('en', 'nonexistent.key'),
        throwsA(
          isA<DomainError>()
              .having((e) => e.code, 'code', 'I18N_KEY_NOT_FOUND'),
        ),
      );
    });
  });

  group('LocaleRegistry.errorMessage', () {
    test('uses the code-specific message when one exists', () {
      final registry =
          LocaleRegistry(initialBundles: const <String, Map<String, String>>{
        'en': <String, String>{
          'error.generic': 'Something failed ({code}).',
          'error.SYNC_PIN_INVALID': 'Wrong PIN.',
        },
      });

      expect(registry.errorMessage('en', 'SYNC_PIN_INVALID'), 'Wrong PIN.');
    });

    test('falls back to the generic message carrying the code', () {
      final registry =
          LocaleRegistry(initialBundles: const <String, Map<String, String>>{
        'en': <String, String>{'error.generic': 'Something failed ({code}).'},
      });

      expect(registry.errorMessage('en', 'KANJIVG_NO_STROKES'),
          'Something failed (KANJIVG_NO_STROKES).');
    });

    test(
        'every backup, update, Anki and AI error a user can hit has its own message',
        () {
      const userFacingCodes = <String>[
        'BACKUP_CORRUPT_JSON',
        'BACKUP_INVALID_FIELD',
        'BACKUP_UNKNOWN_FIELD',
        'BACKUP_UNSUPPORTED_VERSION',
        'UPDATE_OFFLINE',
        'UPDATE_CHECK_FAILED',
        'UPDATE_DOWNLOAD_TIMEOUT',
        'UPDATE_DOWNLOAD_FAILED',
        'UPDATE_HASH_MISMATCH',
        'UPDATE_MANIFEST_INVALID_JSON',
        'UPDATE_MANIFEST_INVALID_FIELD',
        'UPDATE_MANIFEST_UNKNOWN_FIELD',
        'UPDATE_INVALID_VERSION',
        'UPDATE_PLATFORM_ASSET_MISSING',
        'UPDATE_OS_UNSUPPORTED',
        'UPDATE_FILE_MISSING',
        'UPDATE_INSTALL_FAILED',
        'UPDATE_WEB_UNSUPPORTED',
        'ANKI_CONNECT_UNREACHABLE',
        'ANKI_CONNECT_INVALID_RESPONSE',
        'ANKI_CONNECT_ERROR',
        'ANKI_PLATFORM_UNSUPPORTED',
        'ANKI_DROID_NOT_INSTALLED',
        'ANKI_DROID_PERMISSION_DENIED',
        'ANKI_DROID_UNAVAILABLE',
        'ANKI_DROID_FAILED',
        'ANKI_DROID_EXPORT_FAILED',
        'ANKI_DROID_DECK_ERROR',
        'ANKI_DROID_MODEL_ERROR',
        'AI_TIMEOUT',
        'AI_OFFLINE',
        'AI_API_KEY_MISSING',
        'AI_EMPTY_QUESTION',
        'AI_TUTOR_DISABLED',
        'AI_HTTP_ERROR',
        'AI_RESPONSE_INVALID_JSON',
        'AI_RESPONSE_INVALID_FIELD',
        'AI_RESPONSE_UNKNOWN_FIELD',
        'PLAYLIST_INVALID_URL',
        'PLAYLIST_MISSING_LIST',
        'LINK_OPEN_FAILED',
      ];
      final registry = LocaleRegistry.withBuiltInLocales();
      for (final locale in <String>['pt-BR', 'en', 'es']) {
        for (final code in userFacingCodes) {
          expect(registry.allBundles[locale], contains('error.$code'),
              reason: '$locale is missing error.$code');
          expect(registry.errorMessage(locale, code), isNot(contains(code)),
              reason: '$locale error.$code must render without params');
        }
      }
    });

    test(
        'every sync error a user can hit has its own message in every built-in locale',
        () {
      const userFacingSyncCodes = <String>[
        'SYNC_PIN_INVALID',
        'SYNC_PIN_LOCKED',
        'SYNC_PIN_EXPIRED',
        'SYNC_TIMEOUT',
        'SYNC_UNREACHABLE',
        'SYNC_INVALID_ADDRESS',
        'SYNC_HTTP_ERROR',
        'SYNC_UNSUPPORTED_VERSION',
        'SYNC_CORRUPT_JSON',
        'SYNC_INVALID_FIELD',
        'SYNC_UNKNOWN_FIELD',
        'SYNC_FAILED',
        'SYNC_HOST_UNSUPPORTED_WEB',
        'SYNC_BT_UNREACHABLE',
        'SYNC_BT_UNSUPPORTED',
        'SYNC_BT_FAILED',
        'SYNC_BT_PERMISSION_DENIED',
        'SYNC_BT_DISABLED',
      ];
      final registry = LocaleRegistry.withBuiltInLocales();
      for (final locale in <String>['pt-BR', 'en', 'es']) {
        for (final code in userFacingSyncCodes) {
          expect(registry.allBundles[locale], contains('error.$code'),
              reason: '$locale is missing error.$code');
          expect(registry.errorMessage(locale, code), isNot(contains(code)),
              reason: '$locale shows the raw $code');
        }
      }
    });

    test(
        'built-in locales stay free of internal technical jargon in learner-facing strings',
        () {
      final registry = LocaleRegistry.withBuiltInLocales();
      final banned = RegExp(
        r'KanjiVG|BYOK|RFCOMM|Dakuten|Mnemôn|Mnemonic|Mnemotécn',
        caseSensitive: false,
      );
      for (final entry in registry.allBundles.entries) {
        for (final kv in entry.value.entries) {
          expect(
            banned.hasMatch(kv.value),
            isFalse,
            reason: '${entry.key}:${kv.key} contains jargon: "${kv.value}"',
          );
        }
        expect(
          entry.value['update.downloading'],
          isNot(contains('SHA-256')),
        );
        expect(
          entry.value['update.verified_ready'],
          isNot(contains('SHA-256')),
        );
      }
    });
  });
}
