import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('Pure Dart FIPS 180-4 SHA-256', () {
    test('matches official NIST test vectors', () {
      expect(
        Sha256.hexOfString(''),
        equals(
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', // pragma: allowlist secret -- public NIST FIPS 180-4 test vector
        ),
      );
      expect(
        Sha256.hexOfString('abc'),
        equals(
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', // pragma: allowlist secret -- public NIST FIPS 180-4 test vector
        ),
      );
      expect(
        Sha256.hexOfString(
            'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
        equals(
          '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1', // pragma: allowlist secret -- public NIST FIPS 180-4 test vector
        ),
      );
    });
  });

  group('Strict BackupContract validation', () {
    test('round-trips a valid backup cleanly', () {
      final backup = ShirubeBackup(
        schemaVersion: ShirubeBackup.currentSchemaVersion,
        exportedAtUtc: DateTime.utc(2026, 12, 5, 6, 0),
        uiLocale: 'pt-BR',
        unlockedBatchIds: const <String>[
          'ja:hiragana:row_a',
          'ja:hiragana:row_k',
          'ja:hiragana:row_s',
        ],
        completedBatchIds: const <String>[
          'ja:hiragana:row_a',
          'ja:hiragana:row_k',
        ],
        masteredScripts: const <String>['katakana'],
        customMnemonics: const <String, Map<String, String>>{
          'ja:hiragana:a': <String, String>{'pt-BR': 'Uma antena'},
        },
        reviews: <ReviewEvent>[
          ReviewEvent(
            reviewId: '44444444-4444-4444-8444-444444444444',
            itemId: 'ja:hiragana:a',
            rating: FsrsRating.good,
            localDate: CivilDate(2026, 12, 5),
            recordedAtUtc: DateTime.utc(2026, 12, 5, 5, 0),
            deviceId: 'phone-s25',
          ),
        ],
      );

      final encoded = BackupCodec.encode(backup);
      final decoded = BackupCodec.decode(encoded);

      expect(decoded.schemaVersion, equals(ShirubeBackup.currentSchemaVersion));
      expect(decoded.uiLocale, equals('pt-BR'));
      expect(
        decoded.completedBatchIds,
        equals(const <String>['ja:hiragana:row_a', 'ja:hiragana:row_k']),
      );
      expect(decoded.masteredScripts, equals(const <String>['katakana']));
      expect(decoded.reviews.length, equals(1));
      expect(decoded.reviews.first.reviewId,
          equals('44444444-4444-4444-8444-444444444444'));
    });

    test(
        'decodes legacy v1 backup and infers completed batches from unlocked chain and reviews',
        () {
      final catalog = JapaneseKanaCatalog.build();
      final first = catalog.batches[0];
      final second = catalog.batches[1];
      final third = catalog.batches[2];
      final legacyV1 = jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'exportedAtUtc': '2026-12-10T12:00:00.000Z',
        'uiLocale': 'pt-BR',
        'unlockedBatchIds': <String>[first.id, second.id, third.id],
        'customMnemonics': <String, Object?>{},
        'reviews': <Object?>[],
      });

      final decoded = BackupCodec.decode(legacyV1);
      expect(decoded.schemaVersion, equals(1));
      expect(decoded.completedBatchIds, isEmpty);

      final inferred = decoded.inferLegacyCompletedBatchIds(catalog);
      expect(inferred, equals(<String>{first.id, second.id}));
    });

    test(
        'rejects unknown fields, corrupt JSON, and unsupported future schema versions',
        () {
      expect(
        () => BackupCodec.decode('{not valid json'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'BACKUP_CORRUPT_JSON')),
      );

      final futureVersion = jsonEncode(<String, Object?>{
        'schemaVersion': 99,
        'exportedAtUtc': '2026-12-05T06:00:00.000Z',
        'uiLocale': 'en',
        'unlockedBatchIds': <String>[],
        'customMnemonics': <String, Object?>{},
        'reviews': <Object?>[],
      });
      expect(
        () => BackupCodec.decode(futureVersion),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'BACKUP_UNSUPPORTED_VERSION')),
      );

      final unknownField = jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'exportedAtUtc': '2026-12-05T06:00:00.000Z',
        'uiLocale': 'en',
        'unlockedBatchIds': <String>[],
        'customMnemonics': <String, Object?>{},
        'reviews': <Object?>[],
        'injectedField': 'bad',
      });
      expect(
        () => BackupCodec.decode(unknownField),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'BACKUP_UNKNOWN_FIELD')),
      );
    });
  });

  group('Serverless AutoUpdateContract (GitHub Releases + SHA-256)', () {
    test('detects newer version, selects platform asset, and verifies SHA-256',
        () {
      final payloadBytes = utf8.encode('signed-apk-binary-stub');
      final digest = Sha256.hexOfBytes(payloadBytes);

      final manifestJson = jsonEncode(<String, Object?>{
        'version': '0.2.0',
        'publishedAtUtc': '2026-12-05T06:00:00.000Z',
        'notesUrl': 'https://github.com/example/shirube/releases/tag/v0.2.0',
        'assets': <String, Object?>{
          'android-arm64': <String, Object?>{
            'url':
                'https://github.com/example/shirube/releases/download/v0.2.0/shirube.apk',
            'sha256': digest,
            'sizeBytes': payloadBytes.length,
            'minOsVersion': 26,
          },
        },
      });

      final manifest = AutoUpdateManifest.parseJson(manifestJson);
      final check = AutoUpdateEvaluator.evaluate(
        currentVersion: '0.1.0',
        manifest: manifest,
        platformKey: 'android-arm64',
        osVersion: 35,
      );

      expect(check.updateAvailable, isTrue);
      expect(check.asset, isNotNull);
      expect(
        AutoUpdateEvaluator.verifyDownloadedBytes(
          bytes: payloadBytes,
          expectedAsset: check.asset!,
        ),
        isTrue,
      );
      expect(
        AutoUpdateEvaluator.verifyDownloadedBytes(
          bytes: utf8.encode('corrupted-truncated'),
          expectedAsset: check.asset!,
        ),
        isFalse,
      );
    });

    test('rejects incompatible OS version and unknown manifest fields', () {
      final manifestJson = jsonEncode(<String, Object?>{
        'version': '0.2.0',
        'publishedAtUtc': '2026-12-05T06:00:00.000Z',
        'notesUrl': 'https://github.com/example/shirube/releases/tag/v0.2.0',
        'assets': <String, Object?>{
          'android-arm64': <String, Object?>{
            'url':
                'https://github.com/example/shirube/releases/download/v0.2.0/shirube.apk',
            'sha256': 'a' * 64,
            'sizeBytes': 100,
            'minOsVersion': 34,
          },
        },
      });

      final manifest = AutoUpdateManifest.parseJson(manifestJson);
      final check = AutoUpdateEvaluator.evaluate(
        currentVersion: '0.1.0',
        manifest: manifest,
        platformKey: 'android-arm64',
        osVersion: 29,
      );
      expect(check.updateAvailable, isFalse);
      expect(check.incompatibilityCode, equals('UPDATE_OS_UNSUPPORTED'));

      final withExtra = jsonEncode(<String, Object?>{
        'version': '0.2.0',
        'publishedAtUtc': '2026-12-05T06:00:00.000Z',
        'notesUrl': 'https://github.com/example/shirube/releases/tag/v0.2.0',
        'assets': <String, Object?>{},
        'extra': true,
      });
      expect(
        () => AutoUpdateManifest.parseJson(withExtra),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'UPDATE_MANIFEST_UNKNOWN_FIELD')),
      );
    });
  });

  group('Optional BYOK AiTutorContract (zero-PII, secure config)', () {
    test('keeps AI disabled when unconfigured and never serializes API keys',
        () {
      const disabled = AiTutorConfig.disabled();
      expect(disabled.isEnabled, isFalse);

      const enabled = AiTutorConfig(
        provider: AiProviderKind.gemini,
        endpointUrl: 'https://generativelanguage.googleapis.com/v1beta',
        model: 'gemini-2.5-flash',
        timeout: Duration(seconds: 15),
        hasStoredApiKey: true,
      );
      expect(enabled.isEnabled, isTrue);
      final serialized = jsonEncode(enabled.toPublicJson());
      expect(serialized, isNot(contains('apiKey')));
      expect(serialized, isNot(contains('secret')));
    });

    test('builds zero-PII prompt context constrained to learner known symbols',
        () {
      final request = TutorContextBuilder.buildQuestion(
        uiLocale: 'pt-BR',
        targetLanguage: 'ja',
        userQuestion: 'Qual a diferença entre は e が?',
        lessonContext: 'は marca o tópico; が marca o sujeito específico.',
        knownSymbols: const <String>{'あ', 'い', 'う', 'え', 'お', 'は', 'が'},
        weakItemIds: const <String>['ja:grammar:wa_vs_ga'],
        currentLessonId: 'ja:grammar:wa_vs_ga',
      );

      expect(request.uiLocale, equals('pt-BR'));
      expect(request.knownSymbols, containsAll(<String>['あ', 'は', 'が']));
      expect(request.weakItemIds, contains('ja:grammar:wa_vs_ga'));
      expect(request.lessonContext, contains('marca o tópico'));
    });

    test('bounds lesson context before it reaches an AI provider', () {
      final request = TutorContextBuilder.buildQuestion(
        uiLocale: 'pt-BR',
        targetLanguage: 'ja',
        userQuestion: 'Explique esta lição',
        lessonContext: List<String>.filled(5000, 'x').join(),
        knownSymbols: const <String>{'は'},
        weakItemIds: const <String>[],
      );

      expect(request.lessonContext.length, equals(4000));
    });

    test('validates structured AI tutor response strictly', () {
      final valid = AiTutorResponse.parseJson(
        jsonEncode(<String, Object?>{
          'explanation': 'は marca o tópico; が marca o sujeito específico.',
          'examples': <Object?>[
            <String, Object?>{
              'targetText': 'わたし は がくせい です',
              'translation': 'Eu sou estudante',
            },
          ],
        }),
      );
      expect(valid.examples.length, equals(1));

      expect(
        () => AiTutorResponse.parseJson(
          jsonEncode(<String, Object?>{
            'explanation': 'ok',
            'examples': <Object?>[],
            'unexpected': 123,
          }),
        ),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'AI_RESPONSE_UNKNOWN_FIELD')),
      );
    });
  });

  test('a manifest with the new Linux tarball key still updates .deb clients',
      () {
    Map<String, Object?> asset(String file) => <String, Object?>{
          'url':
              'https://github.com/example/shirube/releases/download/v0.2.0/$file',
          'sha256': Sha256.hexOfBytes(utf8.encode(file)),
          'sizeBytes': 10,
          'minOsVersion': 0,
        };
    final manifest = AutoUpdateManifest.parseJson(jsonEncode(<String, Object?>{
      'version': '0.2.0',
      'publishedAtUtc': '2026-12-05T06:00:00.000Z',
      'notesUrl': 'https://github.com/example/shirube/releases/tag/v0.2.0',
      'assets': <String, Object?>{
        'linux-x64': asset('shirube_0.2.0_amd64.deb'),
        'linux-x64-tarball': asset('shirube-0.2.0-linux-x64.tar.gz'),
      },
    }));
    for (final key in <String>['linux-x64', 'linux-x64-tarball']) {
      final check = AutoUpdateEvaluator.evaluate(
        currentVersion: '0.1.0',
        manifest: manifest,
        platformKey: key,
        osVersion: 0,
      );
      expect(check.updateAvailable, isTrue, reason: key);
    }
  });
}
