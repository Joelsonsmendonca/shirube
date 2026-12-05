import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app_version.dart';

void main() {
  test('app version constant matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$',
            multiLine: true)
        .firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml must declare X.Y.Z+N');

    expect(appVersion, match!.group(1));
  });
}
