import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_core/shirube_core.dart';

void main() {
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
    final messages = sentBody!['messages']! as List<Object?>;
    final system = (messages[0] as Map<String, Object?>)['content'] as String;
    final user = (messages[1] as Map<String, Object?>)['content'] as String;
    expect(system, contains('Do not invent lesson rules'));
    expect(user, contains('Lição: tópico com は'));
    expect(response.explanation, contains('tópico'));
    expect(response.examples.single.targetText, contains('わたし'));
  });
}
