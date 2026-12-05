import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_core/shirube_core.dart';

ServerlessUpdateService _updater(MockClientHandler handler) =>
    ServerlessUpdateService(
      currentVersion: '0.1.0',
      httpClient: MockClient(handler),
    );

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

void main() {
  group('manual update check never reports "up to date" on failure', () {
    test('no connection is reported as UPDATE_OFFLINE', () {
      final updater =
          _updater((_) async => throw http.ClientException('offline'));
      expect(updater.checkWithManifest(), _domainError('UPDATE_OFFLINE'));
    });

    test('a missing manifest is reported as UPDATE_CHECK_FAILED', () {
      final updater = _updater((_) async => http.Response('Not Found', 404));
      expect(updater.checkWithManifest(), _domainError('UPDATE_CHECK_FAILED'));
    });

    test('a slow server is reported as UPDATE_CHECK_FAILED', () {
      final updater =
          _updater((_) async => throw TimeoutException('slow server'));
      expect(updater.checkWithManifest(), _domainError('UPDATE_CHECK_FAILED'));
    });

    test('a corrupt manifest keeps its own code', () {
      final updater = _updater((_) async => http.Response('{not json', 200));
      expect(updater.checkWithManifest(),
          _domainError('UPDATE_MANIFEST_INVALID_JSON'));
    });
  });

  test('the automatic check stays silent when offline', () async {
    final updater =
        _updater((_) async => throw http.ClientException('offline'));
    expect(await updater.checkQuietly(), isNull);
  });
}
