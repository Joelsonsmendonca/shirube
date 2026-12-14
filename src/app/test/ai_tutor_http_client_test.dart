import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_core/shirube_core.dart';

class _BrokenStorage extends FlutterSecureStorage {
  const _BrokenStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) =>
      throw PlatformException(code: 'keystore_locked');
}

void main() {
  test('a secure storage failure is reported, not read as a missing key',
      () async {
    await expectLater(
      OsSecureVault(storage: const _BrokenStorage()).readApiKey(),
      throwsA(isA<DomainError>()
          .having((e) => e.code, 'code', 'AI_SECURE_STORAGE_UNAVAILABLE')),
    );
  });

  test('Ollama receives bounded lesson context and strict JSON instructions',
      () async {
    Map<String, Object?>? sentBody;
    final client = ByokAiTutorHttpClient(
      config: const AiTutorConfig(
        provider: AiProviderKind.ollama,
        endpointUrl: 'http://127.0.0.1:11434',
        model: 'qwen3:8b',
        timeout: Duration(seconds: 90),
        hasStoredApiKey: false,
      ),
      vault: MemorySecureVault(),
      httpClient: MockClient((request) async {
        sentBody = jsonDecode(request.body) as Map<String, Object?>;
        expect(request.url.path, equals('/api/chat'));
        return http.Response.bytes(
          utf8.encode(jsonEncode(<String, Object?>{
            'message': <String, Object?>{
              'content': jsonEncode(<String, Object?>{
                'explanation': 'は marca o tópico da frase.',
                'examples': <Object?>[
                  <String, Object?>{
                    'targetText': 'わたし は がくせい です',
                    'translation': 'Eu sou estudante.',
                  },
                ],
              }),
            },
          })),
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      }),
    );

    final response = await client.ask(
      TutorContextBuilder.buildQuestion(
        uiLocale: 'pt-BR',
        targetLanguage: 'ja',
        userQuestion: 'O que significa は?',
        lessonContext: 'Lição: tópico com は. Exemplo: わたし は がくせい です.',
        knownSymbols: const <String>{'わ', 'た', 'し', 'は', 'が', 'く', 'せ', 'い'},
        weakItemIds: const <String>['ja:grammar:wa_vs_ga'],
        currentLessonId: 'ja:grammar:wa_vs_ga',
      ),
    );

    final options = sentBody!['options']! as Map<String, Object?>;
    expect(options['num_ctx'], equals(4096));
    if (const bool.fromEnvironment('SHIRUBE_LOCAL_QWEN_GPU')) {
      expect(options['num_batch'], 64);
      expect(options['num_gpu'], 99);
    } else {
      expect(options.containsKey('num_gpu'), isFalse);
    }

    final messages = sentBody!['messages']! as List<Object?>;
    final system = (messages[0] as Map<String, Object?>)['content'] as String;
    final user = (messages[1] as Map<String, Object?>)['content'] as String;
    expect(system, contains('Do not invent lesson rules'));
    expect(user, contains('Lição: tópico com は'));
    expect(response.explanation, contains('tópico'));
    expect(response.examples.single.targetText, contains('わたし'));
  });

  for (final (endpoint, model) in [
    ('http://127.0.0.1:11434', 'another-model'),
    ('https://ollama.example.org', 'qwen3:8b'),
  ]) {
    test('GPU tuning stays off for $model on $endpoint', () async {
      final client = ByokAiTutorHttpClient(
        config: AiTutorConfig(
          provider: AiProviderKind.ollama,
          endpointUrl: endpoint,
          model: model,
          timeout: const Duration(seconds: 90),
          hasStoredApiKey: false,
        ),
        vault: MemorySecureVault(),
        httpClient: MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          expect(body['options'], {'num_ctx': 4096});
          return http.Response('[]', 200);
        }),
      );
      await expectLater(
        client.ask(TutorContextBuilder.buildQuestion(
          uiLocale: 'en',
          targetLanguage: 'ja',
          userQuestion: 'How do I pronounce this?',
          knownSymbols: const {'あ'},
          weakItemIds: const [],
          currentLessonId: null,
        )),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'AI_RESPONSE_INVALID_JSON')),
      );
    });
  }

  group('failures reach the learner as structured codes', () {
    ByokAiTutorHttpClient clientFor(MockClientHandler handler) =>
        ByokAiTutorHttpClient(
          config: const AiTutorConfig(
            provider: AiProviderKind.ollama,
            endpointUrl: 'http://127.0.0.1:11434',
            model: 'qwen3:8b',
            timeout: Duration(seconds: 90),
            hasStoredApiKey: false,
          ),
          vault: MemorySecureVault(),
          httpClient: MockClient(handler),
        );

    AiTutorRequest question() => TutorContextBuilder.buildQuestion(
          uiLocale: 'pt-BR',
          targetLanguage: 'ja',
          userQuestion: 'O que significa は?',
          knownSymbols: const <String>{'は'},
          weakItemIds: const <String>[],
          currentLessonId: null,
        );

    Future<void> expectCode(ByokAiTutorHttpClient client, String code) async {
      await expectLater(
        client.ask(question()),
        throwsA(isA<DomainError>().having((e) => e.code, 'code', code)),
      );
    }

    test('a body that is not JSON', () async {
      await expectCode(
        clientFor((_) async => http.Response('<html>proxy</html>', 200)),
        'AI_RESPONSE_INVALID_JSON',
      );
    });

    test('a JSON body with an unexpected shape', () async {
      await expectCode(
        clientFor((_) async => http.Response('[]', 200)),
        'AI_RESPONSE_INVALID_JSON',
      );
    });

    test('a connection that the HTTP client reports as a ClientException',
        () async {
      await expectCode(
        clientFor((_) async => throw http.ClientException('refused')),
        'AI_OFFLINE',
      );
    });
  });
}
