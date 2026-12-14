import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shirube_core/shirube_core.dart';

/// Reads the models an Ollama server has installed, so the learner can pick
/// one instead of typing a name that only fails later as a timeout.
class OllamaModelLister {
  OllamaModelLister({
    this.timeout = const Duration(seconds: 5),
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final Duration timeout;
  final http.Client _client;

  Future<List<String>> listModels(String endpointUrl) async {
    final base = endpointUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      throw const DomainError('AI_ENDPOINT_MISSING');
    }
    try {
      final resp =
          await _client.get(Uri.parse('$base/api/tags')).timeout(timeout);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw DomainError(
            'AI_HTTP_ERROR', <String, Object?>{'status': resp.statusCode});
      }
      return _parse(resp.body);
    } on TimeoutException {
      throw const DomainError('AI_TIMEOUT');
    } on SocketException {
      throw const DomainError('AI_OFFLINE');
    } on http.ClientException {
      throw const DomainError('AI_OFFLINE');
    } on FormatException {
      // Uri.parse on a malformed endpoint also lands here.
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
  }

  static List<String> _parse(String body) {
    final decoded = jsonDecode(body);
    final models = decoded is Map<String, Object?> ? decoded['models'] : null;
    if (models is! List<Object?>) {
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
    return <String>[
      for (final entry in models)
        if (entry is Map<String, Object?> &&
            entry['name'] is String &&
            (entry['name']! as String).isNotEmpty)
          entry['name']! as String
        else
          throw const DomainError('AI_RESPONSE_INVALID_JSON'),
    ];
  }
}
