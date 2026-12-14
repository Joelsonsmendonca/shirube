import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ollama_model_lister.dart';
import 'package:shirube_core/shirube_core.dart';

OllamaModelLister _lister(MockClientHandler handler) =>
    OllamaModelLister(httpClient: MockClient(handler));

Future<void> _expectCode(Future<Object?> call, String code) => expectLater(
      call,
      throwsA(isA<DomainError>().having((e) => e.code, 'code', code)),
    );

void main() {
  test('lists installed model names from /api/tags', () async {
    Uri? requested;
    final models = await _lister((request) async {
      requested = request.url;
      return http.Response(
        jsonEncode(<String, Object?>{
          'models': <Object?>[
            <String, Object?>{'name': 'qwen3:8b', 'size': 5200000000},
            <String, Object?>{'name': 'llama3.2:3b'},
          ],
        }),
        200,
      );
    }).listModels('http://127.0.0.1:11434/');

    expect(requested.toString(), 'http://127.0.0.1:11434/api/tags');
    expect(models, <String>['qwen3:8b', 'llama3.2:3b']);
  });

  test('a reachable server with no models returns an empty list', () async {
    final models = await _lister(
      (_) async => http.Response('{"models": []}', 200),
    ).listModels('http://127.0.0.1:11434');

    expect(models, isEmpty);
  });

  test('a body that is not JSON is rejected', () async {
    await _expectCode(
      _lister((_) async => http.Response('<html></html>', 200))
          .listModels('http://127.0.0.1:11434'),
      'AI_RESPONSE_INVALID_JSON',
    );
  });

  test('an entry without a model name is rejected', () async {
    await _expectCode(
      _lister((_) async => http.Response('{"models": [{"size": 1}]}', 200))
          .listModels('http://127.0.0.1:11434'),
      'AI_RESPONSE_INVALID_JSON',
    );
  });

  test('an unexpected status reports the code', () async {
    await _expectCode(
      _lister((_) async => http.Response('nope', 500))
          .listModels('http://127.0.0.1:11434'),
      'AI_HTTP_ERROR',
    );
  });

  test('a server that is not running reads as offline', () async {
    await _expectCode(
      _lister((_) async => throw http.ClientException('refused'))
          .listModels('http://127.0.0.1:11434'),
      'AI_OFFLINE',
    );
  });

  test('a server that never answers times out', () async {
    final lister = OllamaModelLister(
      timeout: const Duration(milliseconds: 20),
      httpClient: MockClient((_) => Future<http.Response>.delayed(
            const Duration(seconds: 2),
            () => http.Response('{"models": []}', 200),
          )),
    );

    await _expectCode(
        lister.listModels('http://127.0.0.1:11434'), 'AI_TIMEOUT');
  });

  test('an empty endpoint is rejected before any request', () async {
    var calls = 0;
    await _expectCode(
      _lister((_) async {
        calls++;
        return http.Response('{}', 200);
      }).listModels('  '),
      'AI_ENDPOINT_MISSING',
    );
    expect(calls, 0);
  });
}
