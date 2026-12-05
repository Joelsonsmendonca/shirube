import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shirube_core/shirube_core.dart';

abstract interface class SecureVault {
  Future<String?> readApiKey();
  Future<void> writeApiKey(String? key);
}

class MemorySecureVault implements SecureVault {
  String? _key;

  @override
  Future<String?> readApiKey() async => _key;

  @override
  Future<void> writeApiKey(String? key) async {
    _key = (key == null || key.trim().isEmpty) ? null : key.trim();
  }
}

class OsSecureVault implements SecureVault {
  static const String _aiKeyName = 'shirube_byok_ai_api_key';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<String?> readApiKey() async {
    try {
      return await _storage.read(key: _aiKeyName);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeApiKey(String? key) async {
    if (key == null || key.trim().isEmpty) {
      await _storage.delete(key: _aiKeyName);
      return;
    }
    await _storage.write(key: _aiKeyName, value: key.trim());
  }
}

/// Optional BYOK HTTP adapter (Gemini, OpenAI-compatible, or local Ollama) with strict timeout.
class ByokAiTutorHttpClient implements AiTutorClient {
  ByokAiTutorHttpClient({
    required this.config,
    required this.vault,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final AiTutorConfig config;
  final SecureVault vault;
  final http.Client _client;

  @override
  Future<AiTutorResponse> ask(AiTutorRequest request) async {
    if (!config.isEnabled) {
      throw const DomainError('AI_TUTOR_DISABLED');
    }
    final apiKey = await vault.readApiKey();
    if (config.provider != AiProviderKind.ollama &&
        (apiKey == null || apiKey.trim().isEmpty)) {
      throw const DomainError('AI_API_KEY_MISSING');
    }

    final systemPrompt =
        'You are Shirube, a calm Japanese language tutor. Reply ONLY with strict JSON '
        'matching {"explanation": "...", "examples": [{"targetText": "...", "translation": "..."}]}. '
        'Explain in locale "${request.uiLocale}". Constrain Japanese examples to these known symbols '
        'whenever possible: ${request.knownSymbols.join()}.';

    final userPrompt = 'Lesson: ${request.currentLessonId ?? "general"}\n'
        'Weak items: ${request.weakItemIds.join(", ")}\n'
        'Question: ${request.userQuestion}';

    try {
      final rawText = switch (config.provider) {
        AiProviderKind.gemini =>
          await _callGemini(apiKey!, systemPrompt, userPrompt),
        AiProviderKind.openaiCompatible =>
          await _callOpenAiCompatible(apiKey!, systemPrompt, userPrompt),
        AiProviderKind.ollama => await _callOllama(systemPrompt, userPrompt),
        AiProviderKind.none => throw const DomainError('AI_TUTOR_DISABLED'),
      };
      return AiTutorResponse.parseJson(_extractJsonObject(rawText));
    } on TimeoutException {
      throw const DomainError('AI_TIMEOUT');
    } on SocketException {
      throw const DomainError('AI_OFFLINE');
    }
  }

  Future<String> _callGemini(String apiKey, String system, String user) async {
    final base = config.endpointUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/models/${config.model}:generateContent');
    final resp = await _client
        .post(
          uri,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode(<String, Object?>{
            'systemInstruction': <String, Object?>{
              'parts': <Object?>[
                <String, Object?>{'text': system},
              ],
            },
            'contents': <Object?>[
              <String, Object?>{
                'role': 'user',
                'parts': <Object?>[
                  <String, Object?>{'text': user},
                ],
              },
            ],
            'generationConfig': <String, Object?>{
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(config.timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw DomainError(
          'AI_HTTP_ERROR', <String, Object?>{'status': resp.statusCode});
    }
    final decoded = jsonDecode(resp.body) as Map<String, Object?>;
    final candidates = decoded['candidates'] as List<Object?>?;
    final first = candidates?.firstOrNull as Map<String, Object?>?;
    final content = first?['content'] as Map<String, Object?>?;
    final parts = content?['parts'] as List<Object?>?;
    final text = (parts?.firstOrNull as Map<String, Object?>?)?['text'];
    if (text is! String) {
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
    return text;
  }

  Future<String> _callOpenAiCompatible(
      String apiKey, String system, String user) async {
    final base = config.endpointUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/chat/completions');
    final resp = await _client
        .post(
          uri,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode(<String, Object?>{
            'model': config.model,
            'response_format': <String, Object?>{'type': 'json_object'},
            'messages': <Object?>[
              <String, Object?>{'role': 'system', 'content': system},
              <String, Object?>{'role': 'user', 'content': user},
            ],
          }),
        )
        .timeout(config.timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw DomainError(
          'AI_HTTP_ERROR', <String, Object?>{'status': resp.statusCode});
    }
    final decoded = jsonDecode(resp.body) as Map<String, Object?>;
    final choices = decoded['choices'] as List<Object?>?;
    final first = choices?.firstOrNull as Map<String, Object?>?;
    final message = first?['message'] as Map<String, Object?>?;
    final content = message?['content'];
    if (content is! String) {
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
    return content;
  }

  Future<String> _callOllama(String system, String user) async {
    final base = config.endpointUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/api/chat');
    final resp = await _client
        .post(
          uri,
          headers: const <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, Object?>{
            'model': config.model,
            'stream': false,
            'format': 'json',
            'messages': <Object?>[
              <String, Object?>{'role': 'system', 'content': system},
              <String, Object?>{'role': 'user', 'content': user},
            ],
          }),
        )
        .timeout(config.timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw DomainError(
          'AI_HTTP_ERROR', <String, Object?>{'status': resp.statusCode});
    }
    final decoded = jsonDecode(resp.body) as Map<String, Object?>;
    final message = decoded['message'] as Map<String, Object?>?;
    final content = message?['content'];
    if (content is! String) {
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
    return content;
  }

  static String _extractJsonObject(String raw) {
    final trimmed = raw.trim();
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      return trimmed;
    }
    return trimmed.substring(start, end + 1);
  }
}

/// Serverless GitHub Releases update checker with 5-second timeout and silent offline failure.
class ServerlessUpdateService {
  ServerlessUpdateService({
    this.manifestUrl =
        'https://github.com/shirube-app/shirube/releases/latest/download/latest.json',
    this.currentVersion = '0.1.0',
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final String manifestUrl;
  final String currentVersion;
  final http.Client _client;

  Future<AutoUpdateEvaluation?> checkQuietly() async {
    try {
      final resp = await _client
          .get(Uri.parse(manifestUrl))
          .timeout(AutoUpdateManifest.defaultCheckTimeout);
      if (resp.statusCode != 200) {
        return null;
      }
      final manifest = AutoUpdateManifest.parseJson(resp.body);
      return AutoUpdateEvaluator.evaluate(
        currentVersion: currentVersion,
        manifest: manifest,
        platformKey: _currentPlatformKey(),
        osVersion: 35,
      );
    } on Object {
      // Airplane mode or unreachable GitHub never blocks offline usage.
      return null;
    }
  }

  static String _currentPlatformKey() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android-arm64';
    if (Platform.isLinux) return 'linux-x64';
    if (Platform.isWindows) return 'windows-x64';
    if (Platform.isMacOS) return 'macos-universal';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }
}
