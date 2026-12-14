import 'dart:convert';

import 'package:meta/meta.dart';

import '../catalog/models.dart';
import '../errors/domain_error.dart';
import '../srs/civil_date.dart';
import '../srs/fsrs.dart';
import '../srs/review_log.dart';
import '../srs/saved_words.dart';

@immutable
class ShirubeBackup {
  ShirubeBackup({
    required this.schemaVersion,
    required this.exportedAtUtc,
    required this.uiLocale,
    required List<String> unlockedBatchIds,
    List<String> completedBatchIds = const <String>[],
    List<String> masteredScripts = const <String>[],
    required Map<String, Map<String, String>> customMnemonics,
    required List<ReviewEvent> reviews,
    List<SavedWordEntry> savedWords = const <SavedWordEntry>[],
  })  : unlockedBatchIds = List<String>.unmodifiable(unlockedBatchIds),
        completedBatchIds = List<String>.unmodifiable(completedBatchIds),
        masteredScripts = List<String>.unmodifiable(masteredScripts),
        customMnemonics = Map<String, Map<String, String>>.unmodifiable(
          customMnemonics.map(
            (key, value) => MapEntry<String, Map<String, String>>(
              key,
              Map<String, String>.unmodifiable(value),
            ),
          ),
        ),
        reviews = List<ReviewEvent>.unmodifiable(reviews),
        savedWords = List<SavedWordEntry>.unmodifiable(savedWords);

  static const int currentSchemaVersion = 3;

  final int schemaVersion;
  final DateTime exportedAtUtc;
  final String uiLocale;
  final List<String> unlockedBatchIds;
  final List<String> completedBatchIds;
  final List<String> masteredScripts;
  final Map<String, Map<String, String>> customMnemonics;
  final List<ReviewEvent> reviews;
  final List<SavedWordEntry> savedWords;

  /// Reconstructs completed batches for schema v1 backups that only persisted
  /// `unlockedBatchIds` and `reviews`: completing batch `i` unlocked `i + 1`,
  /// and reviewing every item in a batch marks it done as well.
  Set<String> inferLegacyCompletedBatchIds(StudyCatalog catalog) {
    if (completedBatchIds.isNotEmpty) {
      return completedBatchIds.toSet();
    }
    final unlocked = unlockedBatchIds.toSet();
    final reviewedItems = <String>{for (final r in reviews) r.itemId};
    final inferred = <String>{};
    for (var i = 0; i < catalog.batches.length; i++) {
      final batch = catalog.batches[i];
      final nextUnlocked = i + 1 < catalog.batches.length &&
          unlocked.contains(catalog.batches[i + 1].id);
      final allReviewed = batch.itemIds.isNotEmpty &&
          batch.itemIds.every(reviewedItems.contains);
      if ((unlocked.contains(batch.id) && nextUnlocked) || allReviewed) {
        inferred.add(batch.id);
      }
    }
    return inferred;
  }

  ShirubeBackup withCompletedBatchIds(Iterable<String> completed) =>
      ShirubeBackup(
        schemaVersion: schemaVersion,
        exportedAtUtc: exportedAtUtc,
        uiLocale: uiLocale,
        unlockedBatchIds: <String>{...unlockedBatchIds, ...completed}.toList(),
        completedBatchIds: completed.toList(),
        masteredScripts: masteredScripts,
        customMnemonics: customMnemonics,
        reviews: reviews,
        savedWords: savedWords,
      );
}

/// Strict serializer/deserializer for offline backups.
/// Rejects unknown keys, malformed fields, and unsupported schema versions before any DB write.
class BackupCodec {
  static void validateKnownSavedWords(
    ShirubeBackup backup,
    Set<String> knownWordIds,
  ) {
    for (final saved in backup.savedWords) {
      if (!knownWordIds.contains(saved.wordId)) {
        throw DomainError('BACKUP_INVALID_FIELD', <String, Object?>{
          'field': 'savedWords.wordId',
        });
      }
    }
  }

  static const Set<String> _allowedRootKeys = <String>{
    'schemaVersion',
    'exportedAtUtc',
    'uiLocale',
    'unlockedBatchIds',
    'completedBatchIds',
    'masteredScripts',
    'customMnemonics',
    'reviews',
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

  static String encode(ShirubeBackup backup) {
    return jsonEncode(<String, Object?>{
      'schemaVersion': backup.schemaVersion,
      'exportedAtUtc': backup.exportedAtUtc.toUtc().toIso8601String(),
      'uiLocale': backup.uiLocale,
      'unlockedBatchIds': backup.unlockedBatchIds,
      'completedBatchIds': backup.completedBatchIds,
      'masteredScripts': backup.masteredScripts,
      'customMnemonics': backup.customMnemonics,
      'reviews': backup.reviews.map((e) => e.toJson()).toList(),
      if (backup.schemaVersion >= 3)
        'savedWords': backup.savedWords.map((e) => e.toJson()).toList(),
    });
  }

  static ShirubeBackup decode(String rawJson) {
    final Object? parsed;
    try {
      parsed = jsonDecode(rawJson);
    } on FormatException {
      throw const DomainError('BACKUP_CORRUPT_JSON');
    }

    if (parsed is! Map<String, Object?>) {
      throw const DomainError('BACKUP_CORRUPT_JSON');
    }

    for (final key in parsed.keys) {
      if (!_allowedRootKeys.contains(key)) {
        throw DomainError(
            'BACKUP_UNKNOWN_FIELD', <String, Object?>{'field': key});
      }
    }

    final version = parsed['schemaVersion'];
    if (version is! int) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'schemaVersion'});
    }
    if (version < 1 || version > ShirubeBackup.currentSchemaVersion) {
      throw DomainError(
          'BACKUP_UNSUPPORTED_VERSION', <String, Object?>{'version': version});
    }

    final exportedAtRaw = parsed['exportedAtUtc'];
    final exportedAt =
        exportedAtRaw is String ? DateTime.tryParse(exportedAtRaw) : null;
    if (exportedAt == null) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'exportedAtUtc'});
    }

    final uiLocale = parsed['uiLocale'];
    if (uiLocale is! String || uiLocale.trim().isEmpty) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'uiLocale'});
    }

    final unlockedRaw = parsed['unlockedBatchIds'];
    if (unlockedRaw is! List<Object?> || unlockedRaw.any((e) => e is! String)) {
      throw const DomainError('BACKUP_INVALID_FIELD',
          <String, Object?>{'field': 'unlockedBatchIds'});
    }
    final unlockedBatchIds = unlockedRaw.cast<String>();

    final completedRaw = parsed['completedBatchIds'];
    final List<String> completedBatchIds;
    if (completedRaw == null) {
      completedBatchIds = const <String>[];
    } else if (completedRaw is! List<Object?> ||
        completedRaw.any((e) => e is! String)) {
      throw const DomainError('BACKUP_INVALID_FIELD',
          <String, Object?>{'field': 'completedBatchIds'});
    } else {
      completedBatchIds = completedRaw.cast<String>();
    }

    final masteredRaw = parsed['masteredScripts'];
    final List<String> masteredScripts;
    if (masteredRaw == null) {
      masteredScripts = const <String>[];
    } else if (masteredRaw is! List<Object?> ||
        masteredRaw.any((e) => e is! String)) {
      throw const DomainError('BACKUP_INVALID_FIELD',
          <String, Object?>{'field': 'masteredScripts'});
    } else {
      masteredScripts = masteredRaw.cast<String>();
    }

    final mnemonicsRaw = parsed['customMnemonics'];
    if (mnemonicsRaw is! Map<String, Object?>) {
      throw const DomainError('BACKUP_INVALID_FIELD',
          <String, Object?>{'field': 'customMnemonics'});
    }
    final customMnemonics = <String, Map<String, String>>{};
    for (final entry in mnemonicsRaw.entries) {
      final localesMap = entry.value;
      if (localesMap is! Map<String, Object?> ||
          localesMap.values.any((v) => v is! String)) {
        throw const DomainError('BACKUP_INVALID_FIELD',
            <String, Object?>{'field': 'customMnemonics'});
      }
      customMnemonics[entry.key] = localesMap.map(
        (k, v) => MapEntry<String, String>(k, v! as String),
      );
    }

    final reviewsRaw = parsed['reviews'];
    if (reviewsRaw is! List<Object?>) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'reviews'});
    }
    final reviews = <ReviewEvent>[];
    for (final item in reviewsRaw) {
      reviews.add(_parseReview(item));
    }

    final savedRaw = parsed['savedWords'];
    final savedWords = <SavedWordEntry>[];
    if (version == 3 && savedRaw is! List<Object?>) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'savedWords'});
    }
    if (savedRaw != null) {
      if (version < 3 || savedRaw is! List<Object?>) {
        throw const DomainError(
            'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'savedWords'});
      }
      for (final item in savedRaw) {
        savedWords.add(SavedWordEntry.parseJson(
          item,
          unknownFieldCode: 'BACKUP_UNKNOWN_FIELD',
          invalidFieldCode: 'BACKUP_INVALID_FIELD',
        ));
      }
    }

    return ShirubeBackup(
      schemaVersion: version,
      exportedAtUtc: exportedAt.toUtc(),
      uiLocale: uiLocale,
      unlockedBatchIds: unlockedBatchIds,
      completedBatchIds: completedBatchIds,
      masteredScripts: masteredScripts,
      customMnemonics: customMnemonics,
      reviews: reviews,
      savedWords: savedWords,
    );
  }

  static ReviewEvent _parseReview(Object? raw) {
    if (raw is! Map<String, Object?>) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'reviews'});
    }
    for (final key in raw.keys) {
      if (!_allowedReviewKeys.contains(key)) {
        throw DomainError(
            'BACKUP_UNKNOWN_FIELD', <String, Object?>{'field': 'reviews.$key'});
      }
    }

    final reviewId = raw['reviewId'];
    final itemId = raw['itemId'];
    final ratingRaw = raw['rating'];
    final localDateRaw = raw['localDate'];
    final recordedAtRaw = raw['recordedAtUtc'];
    final deviceId = raw['deviceId'];

    if (reviewId is! String ||
        reviewId.trim().isEmpty ||
        itemId is! String ||
        itemId.trim().isEmpty ||
        ratingRaw is! int ||
        ratingRaw < 1 ||
        ratingRaw > 4 ||
        localDateRaw is! String ||
        recordedAtRaw is! String ||
        deviceId is! String ||
        deviceId.trim().isEmpty) {
      throw const DomainError(
          'BACKUP_INVALID_FIELD', <String, Object?>{'field': 'reviews'});
    }

    final recordedAt = DateTime.tryParse(recordedAtRaw);
    if (recordedAt == null) {
      throw const DomainError('BACKUP_INVALID_FIELD',
          <String, Object?>{'field': 'reviews.recordedAtUtc'});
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
}
