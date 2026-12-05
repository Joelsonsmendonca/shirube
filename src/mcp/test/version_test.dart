import 'dart:io';

import 'package:shirube_mcp/shirube_mcp.dart';
import 'package:test/test.dart';

void main() {
  test('shirube-mcp reports the version of the app it ships with', () {
    final app = File('../app/lib/src/app_version.dart').readAsStringSync();
    expect(app, contains("appVersion = '$shirubeMcpVersion'"));
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: $shirubeMcpVersion'),
    );
  });
}
