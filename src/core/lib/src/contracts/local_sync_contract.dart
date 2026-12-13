import 'dart:convert';
import 'dart:math';

import 'package:meta/meta.dart';

import '../errors/domain_error.dart';
import '../srs/civil_date.dart';
import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import '../srs/saved_words.dart';

/// Ephemeral 6-digit PIN guard with lockout and idle expiration for local sync sessions.
class PinGuard {
  PinGuard._(
    this.pin, {
    required DateTime Function() nowUtc,
    required this.ttl,
    required this.maxAttempts,
  })  : _nowUtc = nowUtc,
        _createdAtUtc = nowUtc();

  factory PinGuard.create({
    DateTime Function()? nowUtc,
    Duration ttl = const Duration(minutes: 5),
    int maxAttempts = 5,
    Random? random,
  }) {
    final rng = random ?? Random.secure();
    final digits = rng.nextInt(1000000).toString().padLeft(6, '0');
    return PinGuard._(
      digits,
      nowUtc: nowUtc ?? () => DateTime.now().toUtc(),
      ttl: ttl,
      maxAttempts: maxAttempts,
    );
  }

  factory PinGuard.withPin(
    String pin, {
    DateTime Function()? nowUtc,
    Duration ttl = const Duration(minutes: 5),
    int maxAttempts = 5,
  }) {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw const DomainError('SYNC_PIN_INVALID');
    }
    return PinGuard._(
      pin,
      nowUtc: nowUtc ?? () => DateTime.now().toUtc(),
      ttl: ttl,
      maxAttempts: maxAttempts,
    );
  }

  final String pin;
  final Duration ttl;
  final int maxAttempts;
  final DateTime Function() _nowUtc;
  final DateTime _createdAtUtc;

  int _failedAttempts = 0;
  bool _locked = false;

  bool get isLocked => _locked;
  bool get isExpired => _nowUtc().difference(_createdAtUtc) > ttl;

  bool verify(String candidate) {
    if (_locked) {
      throw const DomainError('SYNC_PIN_LOCKED');
    }
    if (isExpired) {
      throw const DomainError('SYNC_PIN_EXPIRED');
    }

    final matched = _constantTimeEquals(pin, candidate.trim());
    if (matched) {
      return true;
    }

    _failedAttempts += 1;
    if (_failedAttempts >= maxAttempts) {
      _locked = true;
      throw const DomainError('SYNC_PIN_LOCKED');
    }
    return false;
  }

  static bool _constantTimeEquals(String a, String b) {
    final maxLen = a.length > b.length ? a.length : b.length;
    var diff = a.length ^ b.length;
    for (var i = 0; i < maxLen; i++) {
      final ca = i < a.length ? a.codeUnitAt(i) : 0;
      final cb = i < b.length ? b.codeUnitAt(i) : 0;
      diff |= ca ^ cb;
    }
    return diff == 0;
  }
}

@immutable
class CustomMnemonicEntry {
  const CustomMnemonicEntry({
    required this.itemId,
    required this.locale,
    required this.text,
    required this.updatedAtUtc,
  });

  final String itemId;
  final String locale;
  final String text;
  final DateTime updatedAtUtc;

  Map<String, Object?> toJson() => <String, Object?>{
        'itemId': itemId,
        'locale': locale,
        'text': text,
        'updatedAtUtc': updatedAtUtc.toUtc().toIso8601String(),
      };
}

@immutable
class LocalSyncPayload {
  LocalSyncPayload({
    required this.protocolVersion,
    required this.deviceId,
    required this.sentAtUtc,
    required List<String> unlockedBatchIds,
    required List<String> completedBatchIds,
    required List<ReviewEvent> reviews,
    required List<CustomMnemonicEntry> customMnemonics,
    List<SavedWordEntry> savedWords = const <SavedWordEntry>[],
  })  : unlockedBatchIds = List<String>.unmodifiable(unlockedBatchIds),
        completedBatchIds = List<String>.unmodifiable(completedBatchIds),
        reviews = List<ReviewEvent>.unmodifiable(reviews),
        customMnemonics =
            List<CustomMnemonicEntry>.unmodifiable(customMnemonics),
        savedWords = List<SavedWordEntry>.unmodifiable(savedWords);

  static const int currentProtocolVersion = 2;
  static const int defaultPort = 45821;
  static const Duration defaultTimeout = Duration(seconds: 8);

  /// Fixed SPP UUID used by direct Bluetooth RFCOMM sync on Android and Linux.
  static const String bluetoothSppUuid = '7d8b5b2a-4c31-4f88-9b70-9c42e81a50b1';

  static const Set<String> _allowedRootKeys = <String>{
    'protocolVersion',
    'deviceId',
    'sentAtUtc',
    'unlockedBatchIds',
    'completedBatchIds',
    'reviews',
    'customMnemonics',
    'savedWords',
  };

  static const Set<String> _allowedReviewKeys = <String>{
    'reviewId',
    'itemId',
    'rating',
    'localDate',
    'recordedAtUtc',
    'deviceId',
  };

  static const Set<String> _allowedMnemonicKeys = <String>{
    'itemId',
    'locale',
    'text',
    'updatedAtUtc',
  };

  final int protocolVersion;
  final String deviceId;
  final DateTime sentAtUtc;
  final List<String> unlockedBatchIds;
  final List<String> completedBatchIds;
  final List<ReviewEvent> reviews;
  final List<CustomMnemonicEntry> customMnemonics;
  final List<SavedWordEntry> savedWords;

  String encodeJson() {
    return jsonEncode(<String, Object?>{
      'protocolVersion': protocolVersion,
      'deviceId': deviceId,
      'sentAtUtc': sentAtUtc.toUtc().toIso8601String(),
      'unlockedBatchIds': unlockedBatchIds,
      'completedBatchIds': completedBatchIds,
      'reviews': reviews.map((r) => r.toJson()).toList(),
      'customMnemonics': customMnemonics.map((m) => m.toJson()).toList(),
      if (protocolVersion >= 2)
        'savedWords': savedWords.map((s) => s.toJson()).toList(),
    });
  }

  static LocalSyncPayload decodeJson(String rawJson) {
    final Object? parsed;
    try {
      parsed = jsonDecode(rawJson);
    } on FormatException {
      throw const DomainError('SYNC_CORRUPT_JSON');
    }

    if (parsed is! Map<String, Object?>) {
      throw const DomainError('SYNC_CORRUPT_JSON');
    }

    for (final key in parsed.keys) {
      if (!_allowedRootKeys.contains(key)) {
        throw DomainError(
            'SYNC_UNKNOWN_FIELD', <String, Object?>{'field': key});
      }
    }

    final version = parsed['protocolVersion'];
    if (version is! int) {
      throw const DomainError(
          'SYNC_INVALID_FIELD', <String, Object?>{'field': 'protocolVersion'});
    }
    if (version < 1 || version > currentProtocolVersion) {
      throw DomainError(
          'SYNC_UNSUPPORTED_VERSION', <String, Object?>{'version': version});
    }

    final deviceId = parsed['deviceId'];
    final sentAtRaw = parsed['sentAtUtc'];
    final sentAt = sentAtRaw is String ? DateTime.tryParse(sentAtRaw) : null;
    if (deviceId is! String || deviceId.trim().isEmpty || sentAt == null) {
      throw const DomainError('SYNC_INVALID_FIELD');
    }

    final unlockedRaw = parsed['unlockedBatchIds'];
    final completedRaw = parsed['completedBatchIds'];
    if (unlockedRaw is! List<Object?> ||
        unlockedRaw.any((e) => e is! String) ||
        completedRaw is! List<Object?> ||
        completedRaw.any((e) => e is! String)) {
      throw const DomainError('SYNC_INVALID_FIELD');
    }

    final reviewsRaw = parsed['reviews'];
    final mnemonicsRaw = parsed['customMnemonics'];
    if (reviewsRaw is! List<Object?> || mnemonicsRaw is! List<Object?>) {
      throw const DomainError('SYNC_INVALID_FIELD');
    }

    final reviews = <ReviewEvent>[
      for (final raw in reviewsRaw) _parseReview(raw),
    ];
    final mnemonics = <CustomMnemonicEntry>[
      for (final raw in mnemonicsRaw) _parseMnemonic(raw),
    ];
    final savedRaw = parsed['savedWords'];
    final savedWords = <SavedWordEntry>[];
    if (version == 2 && savedRaw is! List<Object?>) {
      throw const DomainError(
          'SYNC_INVALID_FIELD', <String, Object?>{'field': 'savedWords'});
    }
    if (savedRaw != null) {
      if (version < 2 || savedRaw is! List<Object?>) {
        throw const DomainError(
            'SYNC_INVALID_FIELD', <String, Object?>{'field': 'savedWords'});
      }
      for (final raw in savedRaw) {
        savedWords.add(_parseSavedWord(raw));
      }
    }

    return LocalSyncPayload(
      protocolVersion: version,
      deviceId: deviceId,
      sentAtUtc: sentAt.toUtc(),
      unlockedBatchIds: unlockedRaw.cast<String>(),
      completedBatchIds: completedRaw.cast<String>(),
      reviews: reviews,
      customMnemonics: mnemonics,
      savedWords: savedWords,
    );
  }

  static SavedWordEntry _parseSavedWord(Object? raw) =>
      SavedWordEntry.parseJson(
        raw,
        unknownFieldCode: 'SYNC_UNKNOWN_FIELD',
        invalidFieldCode: 'SYNC_INVALID_FIELD',
      );

  static ReviewEvent _parseReview(Object? raw) {
    if (raw is! Map<String, Object?>) {
      throw const DomainError(
          'SYNC_INVALID_FIELD', <String, Object?>{'field': 'reviews'});
    }
    for (final key in raw.keys) {
      if (!_allowedReviewKeys.contains(key)) {
        throw DomainError(
            'SYNC_UNKNOWN_FIELD', <String, Object?>{'field': 'reviews.$key'});
      }
    }

    final reviewId = raw['reviewId'];
    final itemId = raw['itemId'];
    final ratingRaw = raw['rating'];
    final localDateRaw = raw['localDate'];
    final recordedAtRaw = raw['recordedAtUtc'];
    final deviceId = raw['deviceId'];
    final recordedAt =
        recordedAtRaw is String ? DateTime.tryParse(recordedAtRaw) : null;

    if (reviewId is! String ||
        reviewId.trim().isEmpty ||
        itemId is! String ||
        itemId.trim().isEmpty ||
        ratingRaw is! int ||
        ratingRaw < 1 ||
        ratingRaw > 4 ||
        localDateRaw is! String ||
        recordedAt == null ||
        deviceId is! String ||
        deviceId.trim().isEmpty) {
      throw const DomainError(
          'SYNC_INVALID_FIELD', <String, Object?>{'field': 'reviews'});
    }

    return ReviewEvent(
      reviewId: reviewId,
      itemId: itemId,
      rating: FsrsRating.fromValue(ratingRaw),
      localDate: CivilDate.parse(localDateRaw),
      recordedAtUtc: recordedAt.toUtc(),
      deviceId: deviceId,
    );
  }

  static CustomMnemonicEntry _parseMnemonic(Object? raw) {
    if (raw is! Map<String, Object?>) {
      throw const DomainError(
          'SYNC_INVALID_FIELD', <String, Object?>{'field': 'customMnemonics'});
    }
    for (final key in raw.keys) {
      if (!_allowedMnemonicKeys.contains(key)) {
        throw DomainError('SYNC_UNKNOWN_FIELD',
            <String, Object?>{'field': 'customMnemonics.$key'});
      }
    }

    final itemId = raw['itemId'];
    final locale = raw['locale'];
    final text = raw['text'];
    final updatedAtRaw = raw['updatedAtUtc'];
    final updatedAt =
        updatedAtRaw is String ? DateTime.tryParse(updatedAtRaw) : null;

    if (itemId is! String ||
        itemId.trim().isEmpty ||
        locale is! String ||
        locale.trim().isEmpty ||
        text is! String ||
        text.trim().isEmpty ||
        updatedAt == null) {
      throw const DomainError(
          'SYNC_INVALID_FIELD', <String, Object?>{'field': 'customMnemonics'});
    }

    return CustomMnemonicEntry(
      itemId: itemId,
      locale: locale,
      text: text,
      updatedAtUtc: updatedAt.toUtc(),
    );
  }
}

/// Deterministic bidirectional merger for peer-to-peer local sync (Wi-Fi, USB, Bluetooth).
class LocalSyncEngine {
  static LocalSyncPayload merge(
    LocalSyncPayload local,
    LocalSyncPayload remote, {
    DateTime? mergedAtUtc,
  }) {
    final mergedReviews = SyncReducer.mergeLogs(local.reviews, remote.reviews);

    final completed = <String>{
      ...local.completedBatchIds,
      ...remote.completedBatchIds,
    }.toList()
      ..sort();
    final unlocked = <String>{
      ...local.unlockedBatchIds,
      ...remote.unlockedBatchIds,
      ...completed,
    }.toList()
      ..sort();

    final mnemonicsByKey = <String, CustomMnemonicEntry>{};
    for (final entry in <CustomMnemonicEntry>[
      ...local.customMnemonics,
      ...remote.customMnemonics,
    ]) {
      final key = '${entry.itemId}|${entry.locale}';
      final existing = mnemonicsByKey[key];
      if (existing == null ||
          entry.updatedAtUtc.isAfter(existing.updatedAtUtc)) {
        mnemonicsByKey[key] = entry;
      } else if (entry.updatedAtUtc.isAtSameMomentAs(existing.updatedAtUtc) &&
          entry.text.compareTo(existing.text) > 0) {
        // Deterministic tie-breaker so merge(a, b) == merge(b, a).
        mnemonicsByKey[key] = entry;
      }
    }
    final mergedMnemonics = mnemonicsByKey.values.toList()
      ..sort((a, b) =>
          '${a.itemId}|${a.locale}'.compareTo('${b.itemId}|${b.locale}'));

    final mergedSavedWords =
        SavedWordsMerger.merge(local.savedWords, remote.savedWords);
    return LocalSyncPayload(
      protocolVersion: LocalSyncPayload.currentProtocolVersion,
      deviceId: local.deviceId,
      sentAtUtc: (mergedAtUtc ?? DateTime.now()).toUtc(),
      unlockedBatchIds: unlocked,
      completedBatchIds: completed,
      reviews: mergedReviews,
      customMnemonics: mergedMnemonics,
      savedWords: mergedSavedWords,
    );
  }
}
