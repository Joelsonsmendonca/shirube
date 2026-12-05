import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shirube_core/shirube_core.dart';

import '../app_version.dart';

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

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.evaluation,
    required this.latestVersion,
    required this.notesUrl,
  });

  final AutoUpdateEvaluation evaluation;
  final String latestVersion;
  final String notesUrl;

  bool get updateAvailable => evaluation.updateAvailable;
}

/// Serverless GitHub Releases update checker with 5s timeout, SHA-256 verification, and installer launch.
class ServerlessUpdateService {
  ServerlessUpdateService({
    this.manifestUrl =
        'https://github.com/Joelsonsmendonca/shirube/releases/latest/download/latest.json',
    this.currentVersion = appVersion,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  static const MethodChannel _platformChannel =
      MethodChannel('org.shirube.shirube_app/platform_bridge');

  final String manifestUrl;
  final String currentVersion;
  final http.Client _client;

  Future<AutoUpdateEvaluation?> checkQuietly() async {
    try {
      final detailed = await checkWithManifest();
      return detailed.evaluation;
    } on DomainError {
      // The automatic check must never interrupt study offline; the manual
      // button calls checkWithManifest and shows the error instead.
      return null;
    }
  }

  Future<UpdateCheckResult> checkWithManifest() async {
    final http.Response resp;
    try {
      resp = await _client
          .get(Uri.parse(manifestUrl))
          .timeout(AutoUpdateManifest.defaultCheckTimeout);
    } on SocketException {
      throw const DomainError('UPDATE_OFFLINE');
    } on http.ClientException {
      throw const DomainError('UPDATE_OFFLINE');
    } on TimeoutException {
      throw const DomainError('UPDATE_CHECK_FAILED');
    }
    if (resp.statusCode != 200) {
      throw DomainError(
          'UPDATE_CHECK_FAILED', <String, Object?>{'status': resp.statusCode});
    }
    final manifest = AutoUpdateManifest.parseJson(resp.body);
    final eval = AutoUpdateEvaluator.evaluate(
      currentVersion: currentVersion,
      manifest: manifest,
      platformKey: _currentPlatformKey(),
      osVersion: 35,
    );
    return UpdateCheckResult(
      evaluation: eval,
      latestVersion: manifest.version,
      notesUrl: manifest.notesUrl,
    );
  }

  /// Downloads the release asset into temp storage and enforces SHA-256 verification before install.
  Future<String> downloadAndVerify(ReleaseAsset asset) async {
    if (kIsWeb) {
      throw const DomainError('UPDATE_WEB_UNSUPPORTED');
    }
    final tempRoot = await getTemporaryDirectory();
    final updatesDir = Directory(p.join(tempRoot.path, 'shirube_updates'));
    await updatesDir.create(recursive: true);

    final fileName = Uri.parse(asset.url).pathSegments.isNotEmpty
        ? Uri.parse(asset.url).pathSegments.last
        : 'shirube-update.bin';
    final targetFile = File(p.join(updatesDir.path, fileName));

    try {
      final resp = await _client
          .get(Uri.parse(asset.url))
          .timeout(const Duration(seconds: 45));
      if (resp.statusCode != 200) {
        throw const DomainError('UPDATE_DOWNLOAD_FAILED');
      }
      final bytes = resp.bodyBytes;
      if (!AutoUpdateEvaluator.verifyDownloadedBytes(
        bytes: bytes,
        expectedAsset: asset,
      )) {
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        throw const DomainError('UPDATE_HASH_MISMATCH');
      }
      await targetFile.writeAsBytes(bytes, flush: true);
      return targetFile.path;
    } on DomainError {
      rethrow;
    } on TimeoutException {
      throw const DomainError('UPDATE_DOWNLOAD_TIMEOUT');
    } on SocketException {
      throw const DomainError('UPDATE_OFFLINE');
    }
  }

  Future<bool> launchVerifiedInstaller(String verifiedFilePath) async {
    if (kIsWeb) return false;
    if (Platform.isAndroid) {
      try {
        final ok = await _platformChannel.invokeMethod<bool>(
          'installApk',
          <String, Object?>{'filePath': verifiedFilePath},
        );
        return ok ?? false;
      } on Object {
        return false;
      }
    }
    if (Platform.isLinux) {
      await Process.start('xdg-open', <String>[p.dirname(verifiedFilePath)]);
      return true;
    }
    if (Platform.isMacOS) {
      await Process.start('open', <String>[verifiedFilePath]);
      return true;
    }
    if (Platform.isWindows) {
      await Process.start('explorer', <String>[verifiedFilePath]);
      return true;
    }
    return false;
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
