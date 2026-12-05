import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';

final _notes = jsonEncode(<String, Object?>{
  'version': '0.2.0',
  'notes': <String, Object?>{
    'en': <String>['Review always visible.'],
    'pt-BR': <String>['Revisão sempre visível.'],
  },
});

void main() {
  test('fetches the notes published next to that version', () async {
    Uri? asked;
    final updater = ServerlessUpdateService(
      httpClient: MockClient((req) async {
        asked = req.url;
        return http.Response.bytes(utf8.encode(_notes), 200);
      }),
    );
    final notes = await updater.fetchReleaseNotes('0.2.0');
    expect(asked.toString(), endsWith('/releases/download/v0.2.0/notes.json'));
    expect(notes?.linesFor('pt-BR'), <String>['Revisão sempre visível.']);
  });

  test('falls back to no notes offline, slow, missing or invalid', () async {
    for (final handler in <MockClientHandler>[
      (_) async => throw http.ClientException('offline'),
      (_) async => throw TimeoutException('slow'),
      (_) async => http.Response('Not Found', 404),
      (_) async => http.Response('{"version":"0.2.0"}', 200),
    ]) {
      final updater = ServerlessUpdateService(httpClient: MockClient(handler));
      expect(await updater.fetchReleaseNotes('0.2.0'), isNull);
    }
  });
}
