import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_core/shirube_core.dart';

final _payload = utf8.encode('shirube-release-binary-0.2.0-' * 40);

ReleaseAsset _asset(List<int> bytes) => ReleaseAsset(
      url: 'https://example.invalid/shirube.apk',
      sha256: Sha256.hexOfBytes(bytes),
      sizeBytes: bytes.length,
      minOsVersion: 23,
    );

List<List<int>> _chunks(List<int> bytes, int parts) {
  final size = (bytes.length / parts).ceil();
  return <List<int>>[
    for (var i = 0; i < bytes.length; i += size)
      bytes.sublist(i, i + size > bytes.length ? bytes.length : i + size),
  ];
}

ServerlessUpdateService _updater(Stream<List<int>> Function() body,
        {int status = 200}) =>
    ServerlessUpdateService(
      currentVersion: '0.1.0',
      downloadIdleTimeout: const Duration(milliseconds: 80),
      httpClient: MockClient.streaming(
          (_, __) async => http.StreamedResponse(body(), status)),
    );

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

void main() {
  test('reports progress against the manifest size and returns verified bytes',
      () async {
    final updater = _updater(() => Stream.fromIterable(_chunks(_payload, 4)));
    final progress = <double>[];
    final bytes = await updater.downloadVerifiedBytes(
      _asset(_payload),
      onProgress: (received, total) => progress.add(received / total),
    );
    expect(bytes, _payload);
    expect(progress.length, 4);
    expect(progress.last, 1.0);
    expect(progress, orderedEquals(List<double>.of(progress)..sort()));
  });

  test('a slow but steady download is not cut by a total time limit', () async {
    final updater = _updater(() => Stream.periodic(
          const Duration(milliseconds: 40),
          (i) => _chunks(_payload, 6)[i],
        ).take(6));
    final bytes = await updater.downloadVerifiedBytes(_asset(_payload));
    expect(bytes, _payload);
  });

  test('a download that stops sending data times out', () {
    final stalled = StreamController<List<int>>();
    addTearDown(stalled.close);
    stalled.add(_chunks(_payload, 4).first);
    final updater = _updater(() => stalled.stream);
    expect(updater.downloadVerifiedBytes(_asset(_payload)),
        _domainError('UPDATE_DOWNLOAD_TIMEOUT'));
  });

  test('a connection dropped mid-download is reported as offline', () {
    final updater = _updater(() async* {
      yield _chunks(_payload, 4).first;
      throw http.ClientException('connection reset');
    });
    expect(updater.downloadVerifiedBytes(_asset(_payload)),
        _domainError('UPDATE_OFFLINE'));
  });

  test('tampered bytes are rejected', () {
    final tampered = List<int>.of(_payload)..[10] ^= 0xff;
    final updater = _updater(() => Stream.value(tampered));
    expect(updater.downloadVerifiedBytes(_asset(_payload)),
        _domainError('UPDATE_HASH_MISMATCH'));
  });

  test('a missing release file is a failed download', () {
    final updater =
        _updater(() => Stream.value(utf8.encode('Not Found')), status: 404);
    expect(updater.downloadVerifiedBytes(_asset(_payload)),
        _domainError('UPDATE_DOWNLOAD_FAILED'));
  });
}
