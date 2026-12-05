import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shirube_core/shirube_core.dart';

/// Replaces a user-owned Linux install (the extracted .tar.gz) with a verified
/// release. Folders owned by root, such as the .deb install in /opt, cannot be
/// swapped and keep the manual "open the downloaded file" path.
class LinuxSelfUpdate {
  LinuxSelfUpdate(this.installDir);

  factory LinuxSelfUpdate.forRunningApp() =>
      LinuxSelfUpdate(Directory(p.dirname(Platform.resolvedExecutable)));

  static const String executableName = 'shirube_app';
  static const List<String> _requiredFiles = <String>[
    executableName,
    'lib/libapp.so',
  ];
  static const Duration _extractTimeout = Duration(seconds: 90);

  final Directory installDir;

  Directory get _staging => Directory('${installDir.path}.new');

  /// Kept until the new version has opened once, so a release that cannot
  /// start can still be restored by hand.
  Directory get _previous => Directory('${installDir.path}.old');

  /// The swap renames the install folder itself, so its parent must be
  /// writable too, not only the folder.
  Future<bool> canSwap() async {
    if (!await installDir.exists()) return false;
    return await _isWritable(installDir) &&
        await _isWritable(installDir.parent);
  }

  Future<String> swapFromTarball(String tarballPath) async {
    final staging = _staging;
    if (await staging.exists()) await staging.delete(recursive: true);
    await staging.create();
    try {
      await _extract(tarballPath, staging);
      for (final required in _requiredFiles) {
        if (!await File(p.join(staging.path, required)).exists()) {
          throw DomainError('UPDATE_INSTALL_FAILED',
              <String, Object?>{'step': 'verify', 'missing': required});
        }
      }
    } catch (_) {
      await staging.delete(recursive: true);
      rethrow;
    }

    final previous = _previous;
    if (await previous.exists()) await previous.delete(recursive: true);
    await installDir.rename(previous.path);
    try {
      await staging.rename(installDir.path);
    } on FileSystemException {
      await previous.rename(installDir.path);
      if (await staging.exists()) await staging.delete(recursive: true);
      throw const DomainError(
          'UPDATE_INSTALL_FAILED', <String, Object?>{'step': 'swap'});
    }
    return p.join(installDir.path, executableName);
  }

  Future<void> cleanupPreviousInstall() async {
    final previous = _previous;
    if (await previous.exists()) await previous.delete(recursive: true);
  }

  static Future<void> _extract(String tarballPath, Directory into) async {
    final ProcessResult result;
    try {
      result = await Process.run('tar', <String>[
        '-xzf',
        tarballPath,
        '-C',
        into.path,
        '--no-same-owner',
      ]).timeout(_extractTimeout);
    } on ProcessException {
      throw const DomainError(
          'UPDATE_INSTALL_FAILED', <String, Object?>{'step': 'tar_missing'});
    } on TimeoutException {
      throw const DomainError('UPDATE_INSTALL_FAILED',
          <String, Object?>{'step': 'extract_timeout'});
    }
    if (result.exitCode != 0) {
      throw DomainError('UPDATE_INSTALL_FAILED',
          <String, Object?>{'step': 'extract', 'exitCode': result.exitCode});
    }
  }

  static Future<bool> _isWritable(Directory dir) async {
    final probe = File(p.join(dir.path, '.shirube-write-probe-$pid'));
    try {
      await probe.writeAsString('');
      await probe.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }
}
