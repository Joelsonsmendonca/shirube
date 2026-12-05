@TestOn('linux')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shirube_app/src/services/linux_self_update.dart';
import 'package:shirube_core/shirube_core.dart';

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

Future<void> _writeBundle(Directory dir, String version) async {
  await Directory(p.join(dir.path, 'lib')).create(recursive: true);
  await File(p.join(dir.path, 'shirube_app')).writeAsString(version);
  await File(p.join(dir.path, 'lib', 'libapp.so')).writeAsString(version);
}

Future<String> _tarball(Directory root, Directory bundle) async {
  final out = p.join(root.path, 'shirube-0.2.0-linux-x64.tar.gz');
  final res =
      await Process.run('tar', <String>['-C', bundle.path, '-czf', out, '.']);
  expect(res.exitCode, 0, reason: '${res.stderr}');
  return out;
}

void main() {
  late Directory root;
  late Directory install;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('shirube_swap_');
    install = Directory(p.join(root.path, 'shirube'));
    await _writeBundle(install, '0.1.0');
  });
  tearDown(() => root.delete(recursive: true));

  test('swaps the install folder and keeps the old one until next launch',
      () async {
    final next = Directory(p.join(root.path, 'build'));
    await _writeBundle(next, '0.2.0');
    final tar = await _tarball(root, next);

    final exe = await LinuxSelfUpdate(install).swapFromTarball(tar);

    expect(exe, p.join(install.path, 'shirube_app'));
    expect(File(exe).readAsStringSync(), '0.2.0');
    expect(
        File(p.join('${install.path}.old', 'shirube_app')).readAsStringSync(),
        '0.1.0');
    expect(Directory('${install.path}.new').existsSync(), isFalse);

    await LinuxSelfUpdate(install).cleanupPreviousInstall();
    expect(Directory('${install.path}.old').existsSync(), isFalse);
  });

  test('a tarball without the app leaves the install untouched', () async {
    final broken = Directory(p.join(root.path, 'build'));
    await broken.create();
    await File(p.join(broken.path, 'README')).writeAsString('nothing');
    final tar = await _tarball(root, broken);

    await expectLater(LinuxSelfUpdate(install).swapFromTarball(tar),
        _domainError('UPDATE_INSTALL_FAILED'));
    expect(
        File(p.join(install.path, 'shirube_app')).readAsStringSync(), '0.1.0');
    expect(Directory('${install.path}.new').existsSync(), isFalse);
  });

  test('a corrupt archive leaves the install untouched', () async {
    final tar = p.join(root.path, 'corrupt.tar.gz');
    await File(tar).writeAsString('not a tarball');

    await expectLater(LinuxSelfUpdate(install).swapFromTarball(tar),
        _domainError('UPDATE_INSTALL_FAILED'));
    expect(
        File(p.join(install.path, 'shirube_app')).readAsStringSync(), '0.1.0');
    expect(Directory('${install.path}.new').existsSync(), isFalse);
  });

  test('a user-owned folder can be swapped, a system one cannot', () async {
    expect(await LinuxSelfUpdate(install).canSwap(), isTrue);
    expect(await LinuxSelfUpdate(Directory('/usr/lib/shirube')).canSwap(),
        isFalse);
  });
}
