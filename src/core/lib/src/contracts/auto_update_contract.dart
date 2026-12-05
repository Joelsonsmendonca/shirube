import 'dart:convert';

import 'package:meta/meta.dart';

import '../errors/domain_error.dart';
import '../srs/civil_date.dart';
import 'sha256.dart';

@immutable
class ReleaseAsset {
  const ReleaseAsset({
    required this.url,
    required this.sha256,
    required this.sizeBytes,
    required this.minOsVersion,
  });

  final String url;
  final String sha256;
  final int sizeBytes;
  final int minOsVersion;
}

@immutable
class AutoUpdateManifest {
  AutoUpdateManifest({
    required this.version,
    required this.publishedAtUtc,
    required this.notesUrl,
    required Map<String, ReleaseAsset> assets,
  }) : assets = Map<String, ReleaseAsset>.unmodifiable(assets);

  static const Duration defaultCheckTimeout = Duration(seconds: 5);

  static const Set<String> _allowedRootKeys = <String>{
    'version',
    'publishedAtUtc',
    'notesUrl',
    'assets',
  };

  static const Set<String> _allowedAssetKeys = <String>{
    'url',
    'sha256',
    'sizeBytes',
    'minOsVersion',
  };

  static final RegExp _sha256Pattern = RegExp(r'^[a-fA-F0-9]{64}$');

  final String version;
  final DateTime publishedAtUtc;
  final String notesUrl;
  final Map<String, ReleaseAsset> assets;

  static AutoUpdateManifest parseJson(String rawJson) {
    final Object? parsed;
    try {
      parsed = jsonDecode(rawJson);
    } on FormatException {
      throw const DomainError('UPDATE_MANIFEST_INVALID_JSON');
    }
    if (parsed is! Map<String, Object?>) {
      throw const DomainError('UPDATE_MANIFEST_INVALID_JSON');
    }

    for (final key in parsed.keys) {
      if (!_allowedRootKeys.contains(key)) {
        throw DomainError(
            'UPDATE_MANIFEST_UNKNOWN_FIELD', <String, Object?>{'field': key});
      }
    }

    final version = parsed['version'];
    final publishedRaw = parsed['publishedAtUtc'];
    final notesUrl = parsed['notesUrl'];
    final assetsRaw = parsed['assets'];

    if (version is! String || _parseSemver(version) == null) {
      throw const DomainError('UPDATE_MANIFEST_INVALID_FIELD',
          <String, Object?>{'field': 'version'});
    }
    final published =
        publishedRaw is String ? DateTime.tryParse(publishedRaw) : null;
    if (published == null) {
      throw const DomainError('UPDATE_MANIFEST_INVALID_FIELD',
          <String, Object?>{'field': 'publishedAtUtc'});
    }
    if (notesUrl is! String || !notesUrl.startsWith('https://')) {
      throw const DomainError('UPDATE_MANIFEST_INVALID_FIELD',
          <String, Object?>{'field': 'notesUrl'});
    }
    if (assetsRaw is! Map<String, Object?>) {
      throw const DomainError('UPDATE_MANIFEST_INVALID_FIELD',
          <String, Object?>{'field': 'assets'});
    }

    final assets = <String, ReleaseAsset>{};
    for (final entry in assetsRaw.entries) {
      final raw = entry.value;
      if (raw is! Map<String, Object?>) {
        throw const DomainError('UPDATE_MANIFEST_INVALID_FIELD',
            <String, Object?>{'field': 'assets'});
      }
      for (final key in raw.keys) {
        if (!_allowedAssetKeys.contains(key)) {
          throw DomainError('UPDATE_MANIFEST_UNKNOWN_FIELD',
              <String, Object?>{'field': 'assets.$key'});
        }
      }
      final url = raw['url'];
      final sha = raw['sha256'];
      final sizeBytes = raw['sizeBytes'];
      final minOsVersion = raw['minOsVersion'];
      if (url is! String ||
          !url.startsWith('https://') ||
          sha is! String ||
          !_sha256Pattern.hasMatch(sha) ||
          sizeBytes is! int ||
          sizeBytes <= 0 ||
          minOsVersion is! int ||
          minOsVersion < 0) {
        throw const DomainError('UPDATE_MANIFEST_INVALID_FIELD',
            <String, Object?>{'field': 'assets'});
      }
      assets[entry.key] = ReleaseAsset(
        url: url,
        sha256: sha.toLowerCase(),
        sizeBytes: sizeBytes,
        minOsVersion: minOsVersion,
      );
    }

    return AutoUpdateManifest(
      version: version,
      publishedAtUtc: published.toUtc(),
      notesUrl: notesUrl,
      assets: assets,
    );
  }

  static List<int>? _parseSemver(String raw) {
    final parts = raw.trim().split('.');
    if (parts.length != 3) return null;
    final nums = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value < 0) return null;
      nums.add(value);
    }
    return nums;
  }
}

@immutable
class AutoUpdateEvaluation {
  const AutoUpdateEvaluation({
    required this.updateAvailable,
    required this.asset,
    required this.incompatibilityCode,
  });

  final bool updateAvailable;
  final ReleaseAsset? asset;
  final String? incompatibilityCode;
}

class AutoUpdateEvaluator {
  static AutoUpdateEvaluation evaluate({
    required String currentVersion,
    required AutoUpdateManifest manifest,
    required String platformKey,
    required int osVersion,
  }) {
    if (_compareSemver(manifest.version, currentVersion) <= 0) {
      return const AutoUpdateEvaluation(
        updateAvailable: false,
        asset: null,
        incompatibilityCode: null,
      );
    }

    final asset = manifest.assets[platformKey];
    if (asset == null) {
      return const AutoUpdateEvaluation(
        updateAvailable: false,
        asset: null,
        incompatibilityCode: 'UPDATE_PLATFORM_ASSET_MISSING',
      );
    }

    if (osVersion < asset.minOsVersion) {
      return const AutoUpdateEvaluation(
        updateAvailable: false,
        asset: null,
        incompatibilityCode: 'UPDATE_OS_UNSUPPORTED',
      );
    }

    return AutoUpdateEvaluation(
      updateAvailable: true,
      asset: asset,
      incompatibilityCode: null,
    );
  }

  static bool verifyDownloadedBytes({
    required List<int> bytes,
    required ReleaseAsset expectedAsset,
  }) {
    if (bytes.length != expectedAsset.sizeBytes) {
      return false;
    }
    return Sha256.hexOfBytes(bytes) == expectedAsset.sha256.toLowerCase();
  }

  static int _compareSemver(String a, String b) {
    final pa = AutoUpdateManifest._parseSemver(a);
    final pb = AutoUpdateManifest._parseSemver(b);
    if (pa == null || pb == null) {
      throw const DomainError('UPDATE_INVALID_VERSION');
    }
    for (var i = 0; i < 3; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return 0;
  }
}

class AutoUpdateCheckSchedule {
  /// Compares local civil dates only: a clock moved back must not trigger a
  /// second check, so a stored date later than today counts as already checked.
  static bool isDue(
      {required CivilDate? lastCheckedOn, required CivilDate today}) {
    if (lastCheckedOn == null) return true;
    return lastCheckedOn.compareTo(today) < 0;
  }
}
