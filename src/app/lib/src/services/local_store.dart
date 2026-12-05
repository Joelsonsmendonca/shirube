import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shirube_core/shirube_core.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Persisted offline snapshot read on startup.
class PersistedAppState {
  const PersistedAppState({
    required this.uiLocale,
    required this.themeName,
    required this.followSystemTheme,
    required this.reminderEnabled,
    required this.reminderHour,
    required this.reminderMinute,
    required this.unlockedBatchIds,
    required this.completedBatchIds,
    required this.customMnemonics,
    required this.reviews,
    required this.aiProvider,
    required this.aiEndpoint,
    required this.aiModel,
  });

  final String uiLocale;
  final String themeName;
  final bool followSystemTheme;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final Set<String> unlockedBatchIds;
  final Set<String> completedBatchIds;
  final Map<String, Map<String, String>> customMnemonics;
  final List<ReviewEvent> reviews;
  final String aiProvider;
  final String aiEndpoint;
  final String aiModel;
}

abstract interface class LocalStore {
  Future<PersistedAppState> loadState();
  Future<void> appendReview(ReviewEvent event);
  Future<void> saveUnlockedBatches(Set<String> unlocked, Set<String> completed);
  Future<void> savePref(String key, String value);
  Future<void> replaceFromBackup(ShirubeBackup backup);
}

class MemoryLocalStore implements LocalStore {
  final Map<String, String> _prefs = <String, String>{};
  final Map<String, ReviewEvent> _reviews = <String, ReviewEvent>{};
  Set<String> _unlocked = <String>{'ja:hiragana:row_a'};
  Set<String> _completed = <String>{};
  Map<String, Map<String, String>> _mnemonics = <String, Map<String, String>>{};

  @override
  Future<PersistedAppState> loadState() async {
    return PersistedAppState(
      uiLocale: _prefs['uiLocale'] ?? 'pt-BR',
      themeName: _prefs['themeName'] ?? 'sumiOled',
      followSystemTheme: _prefs['followSystemTheme'] == 'true',
      reminderEnabled: _prefs['reminderEnabled'] == 'true',
      reminderHour: int.tryParse(_prefs['reminderHour'] ?? '') ?? 20,
      reminderMinute: int.tryParse(_prefs['reminderMinute'] ?? '') ?? 0,
      unlockedBatchIds: Set<String>.from(_unlocked),
      completedBatchIds: Set<String>.from(_completed),
      customMnemonics: Map<String, Map<String, String>>.from(_mnemonics),
      reviews: _reviews.values.toList(),
      aiProvider: _prefs['aiProvider'] ?? 'none',
      aiEndpoint: _prefs['aiEndpoint'] ?? '',
      aiModel: _prefs['aiModel'] ?? '',
    );
  }

  @override
  Future<void> appendReview(ReviewEvent event) async {
    _reviews.putIfAbsent(event.reviewId, () => event);
  }

  @override
  Future<void> saveUnlockedBatches(
      Set<String> unlocked, Set<String> completed) async {
    _unlocked = Set<String>.from(unlocked);
    _completed = Set<String>.from(completed);
  }

  @override
  Future<void> savePref(String key, String value) async {
    _prefs[key] = value;
  }

  @override
  Future<void> replaceFromBackup(ShirubeBackup backup) async {
    _reviews
      ..clear()
      ..addEntries(backup.reviews
          .map((e) => MapEntry<String, ReviewEvent>(e.reviewId, e)));
    _unlocked = backup.unlockedBatchIds.toSet();
    if (_unlocked.isEmpty) {
      _unlocked.add('ja:hiragana:row_a');
    }
    _mnemonics = backup.customMnemonics.map(
      (k, v) =>
          MapEntry<String, Map<String, String>>(k, Map<String, String>.from(v)),
    );
    _prefs['uiLocale'] = backup.uiLocale;
  }
}

class SqliteLocalStore implements LocalStore {
  SqliteLocalStore._(this._db);

  final Database _db;

  static Future<LocalStore> open() async {
    if (kIsWeb) {
      return MemoryLocalStore();
    }
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final dbPath = p.join(dir.path, 'shirube.db');

    final db = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE reviews (
              review_id TEXT PRIMARY KEY,
              item_id TEXT NOT NULL,
              rating INTEGER NOT NULL,
              local_date TEXT NOT NULL,
              recorded_at_utc TEXT NOT NULL,
              device_id TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE batch_progress (
              batch_id TEXT PRIMARY KEY,
              completed INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await database.execute('''
            CREATE TABLE custom_mnemonics (
              item_id TEXT NOT NULL,
              locale TEXT NOT NULL,
              text TEXT NOT NULL,
              PRIMARY KEY (item_id, locale)
            )
          ''');
          await database.execute('''
            CREATE TABLE prefs (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await database.insert('batch_progress', <String, Object?>{
            'batch_id': 'ja:hiragana:row_a',
            'completed': 0,
          });
        },
      ),
    );
    return SqliteLocalStore._(db);
  }

  @override
  Future<PersistedAppState> loadState() async {
    final prefRows = await _db.query('prefs');
    final prefs = <String, String>{
      for (final row in prefRows)
        row['key']! as String: row['value']! as String,
    };

    final batchRows = await _db.query('batch_progress');
    final unlocked = <String>{};
    final completed = <String>{};
    for (final row in batchRows) {
      final id = row['batch_id']! as String;
      unlocked.add(id);
      if ((row['completed']! as int) == 1) {
        completed.add(id);
      }
    }
    if (unlocked.isEmpty) {
      unlocked.add('ja:hiragana:row_a');
    }

    final mnemonicRows = await _db.query('custom_mnemonics');
    final mnemonics = <String, Map<String, String>>{};
    for (final row in mnemonicRows) {
      final itemId = row['item_id']! as String;
      final locale = row['locale']! as String;
      final text = row['text']! as String;
      mnemonics.putIfAbsent(itemId, () => <String, String>{})[locale] = text;
    }

    final reviewRows = await _db.query('reviews');
    final reviews = <ReviewEvent>[];
    for (final row in reviewRows) {
      reviews.add(
        ReviewEvent(
          reviewId: row['review_id']! as String,
          itemId: row['item_id']! as String,
          rating: FsrsRating.fromValue(row['rating']! as int),
          localDate: CivilDate.parse(row['local_date']! as String),
          recordedAtUtc:
              DateTime.parse(row['recorded_at_utc']! as String).toUtc(),
          deviceId: row['device_id']! as String,
        ),
      );
    }

    return PersistedAppState(
      uiLocale: prefs['uiLocale'] ?? 'pt-BR',
      themeName: prefs['themeName'] ?? 'sumiOled',
      followSystemTheme: prefs['followSystemTheme'] == 'true',
      reminderEnabled: prefs['reminderEnabled'] == 'true',
      reminderHour: int.tryParse(prefs['reminderHour'] ?? '') ?? 20,
      reminderMinute: int.tryParse(prefs['reminderMinute'] ?? '') ?? 0,
      unlockedBatchIds: unlocked,
      completedBatchIds: completed,
      customMnemonics: mnemonics,
      reviews: reviews,
      aiProvider: prefs['aiProvider'] ?? 'none',
      aiEndpoint: prefs['aiEndpoint'] ?? '',
      aiModel: prefs['aiModel'] ?? '',
    );
  }

  @override
  Future<void> appendReview(ReviewEvent event) async {
    await _db.insert(
      'reviews',
      <String, Object?>{
        'review_id': event.reviewId,
        'item_id': event.itemId,
        'rating': event.rating.value,
        'local_date': event.localDate.toIsoDate(),
        'recorded_at_utc': event.recordedAtUtc.toUtc().toIso8601String(),
        'device_id': event.deviceId,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<void> saveUnlockedBatches(
      Set<String> unlocked, Set<String> completed) async {
    await _db.transaction((txn) async {
      for (final id in unlocked) {
        await txn.insert(
          'batch_progress',
          <String, Object?>{
            'batch_id': id,
            'completed': completed.contains(id) ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> savePref(String key, String value) async {
    await _db.insert(
      'prefs',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> replaceFromBackup(ShirubeBackup backup) async {
    // Runs atomically only after BackupCodec.decode has validated the entire payload.
    await _db.transaction((txn) async {
      await txn.delete('reviews');
      for (final event in backup.reviews) {
        await txn.insert(
          'reviews',
          <String, Object?>{
            'review_id': event.reviewId,
            'item_id': event.itemId,
            'rating': event.rating.value,
            'local_date': event.localDate.toIsoDate(),
            'recorded_at_utc': event.recordedAtUtc.toUtc().toIso8601String(),
            'device_id': event.deviceId,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      await txn.delete('batch_progress');
      final unlocked = backup.unlockedBatchIds.isEmpty
          ? const <String>['ja:hiragana:row_a']
          : backup.unlockedBatchIds;
      for (final batchId in unlocked) {
        await txn.insert(
          'batch_progress',
          <String, Object?>{'batch_id': batchId, 'completed': 0},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete('custom_mnemonics');
      for (final entry in backup.customMnemonics.entries) {
        for (final localeEntry in entry.value.entries) {
          await txn.insert(
            'custom_mnemonics',
            <String, Object?>{
              'item_id': entry.key,
              'locale': localeEntry.key,
              'text': localeEntry.value,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await txn.insert(
        'prefs',
        <String, Object?>{'key': 'uiLocale', 'value': backup.uiLocale},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}

/// Helper kept here so tests can verify UTF-8 JSON export cleanly.
String encodePrettyBackup(ShirubeBackup backup) {
  final raw = BackupCodec.encode(backup);
  final decoded = jsonDecode(raw);
  return const JsonEncoder.withIndent('  ').convert(decoded);
}
