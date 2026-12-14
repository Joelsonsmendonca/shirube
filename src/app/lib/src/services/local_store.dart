import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shirube_core/shirube_core.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A locally saved Practice Notebook sheet (device-only, never synced to cloud).
class SavedNotebookPage {
  const SavedNotebookPage({
    required this.id,
    required this.title,
    required this.savedAtUtc,
    required this.boxes,
  });

  final String id;
  final String title;
  final DateTime savedAtUtc;

  /// Each entry is one practice box containing a list of normalized strokes.
  final List<List<List<StrokePoint>>> boxes;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'savedAtUtc': savedAtUtc.toUtc().toIso8601String(),
        'boxes': boxes
            .map((box) => box
                .map((stroke) => stroke
                    .map((pt) => <double>[pt.x, pt.y, pt.pressure])
                    .toList())
                .toList())
            .toList(),
      };

  static SavedNotebookPage? tryFromJson(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final id = raw['id'];
    final title = raw['title'];
    final savedRaw = raw['savedAtUtc'];
    final boxesRaw = raw['boxes'];
    if (id is! String ||
        title is! String ||
        savedRaw is! String ||
        boxesRaw is! List<Object?>) {
      return null;
    }
    final savedAt = DateTime.tryParse(savedRaw)?.toUtc();
    if (savedAt == null) return null;
    final boxes = <List<List<StrokePoint>>>[];
    for (final boxRaw in boxesRaw) {
      if (boxRaw is! List<Object?>) continue;
      final strokes = <List<StrokePoint>>[];
      for (final strokeRaw in boxRaw) {
        if (strokeRaw is! List<Object?>) continue;
        final pts = <StrokePoint>[];
        for (final ptRaw in strokeRaw) {
          if (ptRaw is List<Object?> && ptRaw.length >= 2) {
            final x = (ptRaw[0] as num?)?.toDouble();
            final y = (ptRaw[1] as num?)?.toDouble();
            final pr =
                ptRaw.length >= 3 ? (ptRaw[2] as num?)?.toDouble() ?? 0.5 : 0.5;
            if (x != null && y != null) {
              pts.add(StrokePoint.withPressure(x, y, pr));
            }
          }
        }
        if (pts.length >= 2) strokes.add(pts);
      }
      boxes.add(strokes);
    }
    return SavedNotebookPage(
      id: id,
      title: title,
      savedAtUtc: savedAt,
      boxes: boxes,
    );
  }

  /// Pages this version cannot read are kept verbatim in [unreadable] and
  /// written back on every save: dropping them would erase a newer version's
  /// pages or a half-written file the user may still recover.
  static SavedNotebookPages decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const SavedNotebookPages();
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return SavedNotebookPages(unreadable: <Object?>[_wrapCorrupt(raw)]);
    }
    if (decoded is! List<Object?>) {
      return SavedNotebookPages(unreadable: <Object?>[_wrapCorrupt(raw)]);
    }
    final pages = <SavedNotebookPage>[];
    final unreadable = <Object?>[];
    for (final entry in decoded) {
      final page = tryFromJson(entry);
      if (page == null) {
        unreadable.add(entry);
      } else {
        pages.add(page);
      }
    }
    return SavedNotebookPages(pages: pages, unreadable: unreadable);
  }

  static Map<String, Object?> _wrapCorrupt(String raw) =>
      <String, Object?>{'unreadableRaw': raw};

  static String encodeList(
    List<SavedNotebookPage> pages, {
    List<Object?> unreadable = const <Object?>[],
  }) =>
      jsonEncode(<Object?>[...pages.map((p) => p.toJson()), ...unreadable]);
}

class SavedNotebookPages {
  const SavedNotebookPages({
    this.pages = const <SavedNotebookPage>[],
    this.unreadable = const <Object?>[],
  });

  final List<SavedNotebookPage> pages;
  final List<Object?> unreadable;
}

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
    this.exportedAnkiIds = const <String>{},
    this.lastUpdateCheckOn,
    this.playlistUrl,
    this.batchesPerDay,
    this.writingOnly = false,
    this.leftHanded = false,
    this.stylusOnly = false,
    this.onboardingDone = false,
    this.furigana = FuriganaMode.all,
    this.readerScenes = const <String, int>{},
    this.readerSize = 1,
    this.readerRomaji,
    this.audioSlow = false,
    this.masteredScripts = const <String>{},
    this.savedNotebookPages = const <SavedNotebookPage>[],
    this.unreadableNotebookEntries = const <Object?>[],
    this.savedWords = const <SavedWordEntry>[],
  });

  final String uiLocale;
  final String themeName;
  final bool followSystemTheme;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final Set<String> unlockedBatchIds;
  final Set<String> completedBatchIds;
  final List<CustomMnemonicEntry> customMnemonics;
  final List<ReviewEvent> reviews;
  final String aiProvider;
  final String aiEndpoint;
  final String aiModel;
  final Set<String> exportedAnkiIds;
  final String? lastUpdateCheckOn;
  final String? playlistUrl;
  final int? batchesPerDay;
  final bool writingOnly;
  final bool leftHanded;
  final bool stylusOnly;
  final bool onboardingDone;
  final FuriganaMode furigana;
  final Map<String, int> readerScenes;
  final int readerSize;
  final bool? readerRomaji;
  final bool audioSlow;
  final Set<String> masteredScripts;
  final List<SavedNotebookPage> savedNotebookPages;
  final List<Object?> unreadableNotebookEntries;
  final List<SavedWordEntry> savedWords;
}

abstract interface class LocalStore {
  /// Null when nothing is stored on disk (web, tests).
  String? get databasePath;

  Future<PersistedAppState> loadState();
  Future<void> appendReview(ReviewEvent event);
  Future<void> deleteReview(String reviewId);
  Future<void> saveUnlockedBatches(Set<String> unlocked, Set<String> completed);
  Future<void> saveCustomMnemonic(CustomMnemonicEntry entry);
  Future<void> saveSavedWord(SavedWordEntry entry);
  Future<void> savePref(String key, String value);
  Future<void> replaceFromBackup(ShirubeBackup backup);
  Future<void> applyMergedSync(LocalSyncPayload merged);
  Future<void> markAnkiExported(
    List<String> itemIds,
    String target,
    DateTime exportedAtUtc,
  );
}

Map<String, int> _readerScenes(Map<String, String> prefs) => {
      for (final e in prefs.entries)
        if (e.key.startsWith('scene.'))
          e.key.substring(6): int.tryParse(e.value) ?? 0,
    };

Set<String> _decodeCsvSet(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const <String>{};
  return raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
}

class MemoryLocalStore implements LocalStore {
  @override
  String? get databasePath => null;

  final Map<String, String> _prefs = <String, String>{};
  final Map<String, ReviewEvent> _reviews = <String, ReviewEvent>{};
  Set<String> _unlocked = <String>{'ja:hiragana:row_a'};
  Set<String> _completed = <String>{};
  final Map<String, CustomMnemonicEntry> _mnemonics =
      <String, CustomMnemonicEntry>{};
  final Set<String> _exportedAnkiIds = <String>{};
  final Map<String, SavedWordEntry> _savedWords = <String, SavedWordEntry>{};

  @override
  Future<PersistedAppState> loadState() async {
    final notebook = SavedNotebookPage.decode(_prefs['savedNotebookPages']);
    return PersistedAppState(
      uiLocale: _prefs['uiLocale'] ?? 'pt-BR',
      themeName: _prefs['themeName'] ?? 'sumiOled',
      followSystemTheme: _prefs['followSystemTheme'] == 'true',
      reminderEnabled: _prefs['reminderEnabled'] == 'true',
      reminderHour: int.tryParse(_prefs['reminderHour'] ?? '') ?? 20,
      reminderMinute: int.tryParse(_prefs['reminderMinute'] ?? '') ?? 0,
      unlockedBatchIds: Set<String>.from(_unlocked),
      completedBatchIds: Set<String>.from(_completed),
      customMnemonics: _mnemonics.values.toList(),
      reviews: _reviews.values.toList(),
      aiProvider: _prefs['aiProvider'] ?? 'none',
      aiEndpoint: _prefs['aiEndpoint'] ?? '',
      aiModel: _prefs['aiModel'] ?? '',
      exportedAnkiIds: Set<String>.from(_exportedAnkiIds),
      lastUpdateCheckOn: _prefs['lastUpdateCheckOn'],
      playlistUrl: _prefs['playlistUrl'],
      batchesPerDay: int.tryParse(_prefs['batchesPerDay'] ?? ''),
      writingOnly: _prefs['reviewWritingOnly'] == 'true',
      leftHanded: _prefs['leftHanded'] == 'true',
      stylusOnly: _prefs['stylusOnly'] == 'true',
      onboardingDone: _prefs['onboardingDone'] == 'true',
      readerScenes: _readerScenes(_prefs),
      furigana: FuriganaMode.parse(_prefs['furigana']),
      readerSize: (int.tryParse(_prefs['readerSize'] ?? '') ?? 1).clamp(0, 3),
      readerRomaji: bool.tryParse(_prefs['readerRomaji'] ?? ''),
      audioSlow: _prefs['audioSlow'] == 'true',
      masteredScripts: _decodeCsvSet(_prefs['masteredScripts']),
      savedNotebookPages: notebook.pages,
      unreadableNotebookEntries: notebook.unreadable,
      savedWords: _savedWords.values.toList(),
    );
  }

  @override
  Future<void> appendReview(ReviewEvent event) async {
    _reviews.putIfAbsent(event.reviewId, () => event);
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    _reviews.remove(reviewId);
  }

  @override
  Future<void> saveUnlockedBatches(
      Set<String> unlocked, Set<String> completed) async {
    _unlocked = Set<String>.from(unlocked);
    _completed = Set<String>.from(completed);
  }

  @override
  Future<void> saveCustomMnemonic(CustomMnemonicEntry entry) async {
    _mnemonics['${entry.itemId}|${entry.locale}'] = entry;
  }

  @override
  Future<void> saveSavedWord(SavedWordEntry entry) async {
    _savedWords[entry.wordId] = entry;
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
    _savedWords
      ..clear()
      ..addEntries(backup.savedWords.map((e) => MapEntry(e.wordId, e)));
    _completed = backup.completedBatchIds.toSet();
    _unlocked = <String>{...backup.unlockedBatchIds, ..._completed};
    if (_unlocked.isEmpty) {
      _unlocked.add('ja:hiragana:row_a');
    }
    _mnemonics.clear();
    for (final entry in backup.customMnemonics.entries) {
      for (final loc in entry.value.entries) {
        _mnemonics['${entry.key}|${loc.key}'] = CustomMnemonicEntry(
          itemId: entry.key,
          locale: loc.key,
          text: loc.value,
          updatedAtUtc: backup.exportedAtUtc,
        );
      }
    }
    _prefs['uiLocale'] = backup.uiLocale;
    _prefs['masteredScripts'] = backup.masteredScripts.join(',');
  }

  @override
  Future<void> applyMergedSync(LocalSyncPayload merged) async {
    for (final review in merged.reviews) {
      _reviews.putIfAbsent(review.reviewId, () => review);
    }
    for (final entry in merged.savedWords) {
      final existing = _savedWords[entry.wordId];
      if (existing == null ||
          SavedWordEntry.compareForMerge(entry, existing) > 0) {
        _savedWords[entry.wordId] = entry;
      }
    }
    _unlocked = <String>{..._unlocked, ...merged.unlockedBatchIds};
    _completed = <String>{..._completed, ...merged.completedBatchIds};
    for (final m in merged.customMnemonics) {
      _mnemonics['${m.itemId}|${m.locale}'] = m;
    }
  }

  @override
  Future<void> markAnkiExported(
    List<String> itemIds,
    String target,
    DateTime exportedAtUtc,
  ) async {
    _exportedAnkiIds.addAll(itemIds);
  }
}

class SqliteLocalStore implements LocalStore {
  SqliteLocalStore._(this._db, this.databasePath);

  final Database _db;

  @override
  final String databasePath;

  static Future<List<SavedWordEntry>> _readSavedWords(
      DatabaseExecutor db) async {
    final savedRows = await db.query('saved_words');

    return <SavedWordEntry>[
      for (final row in savedRows)
        SavedWordEntry(
          wordId: row['word_id']! as String,
          savedLocalDate: CivilDate.parse(row['saved_local_date']! as String),
          updatedAtUtc:
              DateTime.parse(row['updated_at_utc']! as String).toUtc(),
          removed: (row['removed']! as int) == 1,
          sourceReadingId: row['source_reading_id'] as String?,
        ),
    ];
  }

  static Future<LocalStore> open({String? overridePath}) async {
    if (kIsWeb) {
      return MemoryLocalStore();
    }
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final String dbPath;
    if (overridePath != null) {
      dbPath = overridePath;
    } else {
      final dir = await getApplicationSupportDirectory();
      await dir.create(recursive: true);
      dbPath = p.join(dir.path, 'shirube.db');
    }

    final db = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 4,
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
              updated_at_utc TEXT NOT NULL DEFAULT '1970-01-01T00:00:00.000Z',
              PRIMARY KEY (item_id, locale)
            )
          ''');
          await database.execute('''
            CREATE TABLE prefs (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE anki_exports (
              item_id TEXT PRIMARY KEY,
              exported_at_utc TEXT NOT NULL,
              target TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE saved_words (
              word_id TEXT PRIMARY KEY,
              saved_local_date TEXT NOT NULL,
              updated_at_utc TEXT NOT NULL,
              removed INTEGER NOT NULL DEFAULT 0,
              source_reading_id TEXT
            )
          ''');
          await database.insert('batch_progress', <String, Object?>{
            'batch_id': 'ja:hiragana:row_a',
            'completed': 0,
          });
        },
        // Forward-only zero-data-loss migrations (v1 -> v2 -> v3).
        onUpgrade: (database, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await database.execute(
              "ALTER TABLE custom_mnemonics ADD COLUMN updated_at_utc TEXT NOT NULL DEFAULT '1970-01-01T00:00:00.000Z'",
            );
          }
          if (oldVersion < 3) {
            await database.execute('''
              CREATE TABLE IF NOT EXISTS anki_exports (
                item_id TEXT PRIMARY KEY,
                exported_at_utc TEXT NOT NULL,
                target TEXT NOT NULL
              )
            ''');
          }
          if (oldVersion < 4) {
            await database.execute('''
              CREATE TABLE saved_words (
                word_id TEXT PRIMARY KEY,
                saved_local_date TEXT NOT NULL,
                updated_at_utc TEXT NOT NULL,
                removed INTEGER NOT NULL DEFAULT 0,
                source_reading_id TEXT
              )
            ''');
          }
        },
      ),
    );
    return SqliteLocalStore._(db, dbPath);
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
    final mnemonics = <CustomMnemonicEntry>[];
    for (final row in mnemonicRows) {
      final updatedRaw = row['updated_at_utc'] as String?;
      final updatedAt =
          (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null) ??
              DateTime.utc(1970, 1, 1);
      mnemonics.add(
        CustomMnemonicEntry(
          itemId: row['item_id']! as String,
          locale: row['locale']! as String,
          text: row['text']! as String,
          updatedAtUtc: updatedAt.toUtc(),
        ),
      );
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

    final ankiRows = await _db.query('anki_exports');
    final exportedAnkiIds = <String>{
      for (final row in ankiRows) row['item_id']! as String,
    };
    final savedWords = await _readSavedWords(_db);
    final notebook = SavedNotebookPage.decode(prefs['savedNotebookPages']);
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
      exportedAnkiIds: exportedAnkiIds,
      lastUpdateCheckOn: prefs['lastUpdateCheckOn'],
      playlistUrl: prefs['playlistUrl'],
      batchesPerDay: int.tryParse(prefs['batchesPerDay'] ?? ''),
      writingOnly: prefs['reviewWritingOnly'] == 'true',
      leftHanded: prefs['leftHanded'] == 'true',
      stylusOnly: prefs['stylusOnly'] == 'true',
      onboardingDone: prefs['onboardingDone'] == 'true',
      readerScenes: _readerScenes(prefs),
      furigana: FuriganaMode.parse(prefs['furigana']),
      readerSize: (int.tryParse(prefs['readerSize'] ?? '') ?? 1).clamp(0, 3),
      readerRomaji: bool.tryParse(prefs['readerRomaji'] ?? ''),
      audioSlow: prefs['audioSlow'] == 'true',
      masteredScripts: _decodeCsvSet(prefs['masteredScripts']),
      savedNotebookPages: notebook.pages,
      unreadableNotebookEntries: notebook.unreadable,
      savedWords: savedWords,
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
  Future<void> deleteReview(String reviewId) async {
    await _db.delete(
      'reviews',
      where: 'review_id = ?',
      whereArgs: <Object?>[reviewId],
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
  Future<void> saveCustomMnemonic(CustomMnemonicEntry entry) async {
    await _db.insert(
      'custom_mnemonics',
      <String, Object?>{
        'item_id': entry.itemId,
        'locale': entry.locale,
        'text': entry.text,
        'updated_at_utc': entry.updatedAtUtc.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveSavedWord(SavedWordEntry entry) async {
    await _db.insert(
      'saved_words',
      <String, Object?>{
        'word_id': entry.wordId,
        'saved_local_date': entry.savedLocalDate.toIsoDate(),
        'updated_at_utc': entry.updatedAtUtc.toUtc().toIso8601String(),
        'removed': entry.removed ? 1 : 0,
        'source_reading_id': entry.sourceReadingId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
    await _db.transaction((txn) async {
      await txn.delete('reviews');
      await txn.delete('saved_words');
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
      for (final entry in backup.savedWords) {
        await txn.insert(
            'saved_words',
            <String, Object?>{
              'word_id': entry.wordId,
              'saved_local_date': entry.savedLocalDate.toIsoDate(),
              'updated_at_utc': entry.updatedAtUtc.toUtc().toIso8601String(),
              'removed': entry.removed ? 1 : 0,
              'source_reading_id': entry.sourceReadingId,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      await txn.delete('batch_progress');
      final completed = backup.completedBatchIds.toSet();
      final unlocked = <String>{...backup.unlockedBatchIds, ...completed};
      if (unlocked.isEmpty) {
        unlocked.add('ja:hiragana:row_a');
      }
      for (final batchId in unlocked) {
        await txn.insert(
          'batch_progress',
          <String, Object?>{
            'batch_id': batchId,
            'completed': completed.contains(batchId) ? 1 : 0,
          },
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
              'updated_at_utc': backup.exportedAtUtc.toUtc().toIso8601String(),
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
      await txn.insert(
        'prefs',
        <String, Object?>{
          'key': 'masteredScripts',
          'value': backup.masteredScripts.join(','),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<void> applyMergedSync(LocalSyncPayload merged) async {
    await _db.transaction((txn) async {
      for (final event in merged.reviews) {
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
      final current = {for (final e in await _readSavedWords(txn)) e.wordId: e};
      for (final entry in merged.savedWords) {
        final previous = current[entry.wordId];
        if (previous != null &&
            SavedWordEntry.compareForMerge(entry, previous) <= 0) {
          continue;
        }
        await txn.insert(
            'saved_words',
            <String, Object?>{
              'word_id': entry.wordId,
              'saved_local_date': entry.savedLocalDate.toIsoDate(),
              'updated_at_utc': entry.updatedAtUtc.toUtc().toIso8601String(),
              'removed': entry.removed ? 1 : 0,
              'source_reading_id': entry.sourceReadingId,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final completed = merged.completedBatchIds.toSet();
      for (final batchId in <String>{
        ...merged.unlockedBatchIds,
        ...completed
      }) {
        await txn.insert(
          'batch_progress',
          <String, Object?>{
            'batch_id': batchId,
            'completed': completed.contains(batchId) ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final m in merged.customMnemonics) {
        await txn.insert(
          'custom_mnemonics',
          <String, Object?>{
            'item_id': m.itemId,
            'locale': m.locale,
            'text': m.text,
            'updated_at_utc': m.updatedAtUtc.toUtc().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> markAnkiExported(
    List<String> itemIds,
    String target,
    DateTime exportedAtUtc,
  ) async {
    if (itemIds.isEmpty) return;
    final iso = exportedAtUtc.toUtc().toIso8601String();
    await _db.transaction((txn) async {
      for (final id in itemIds) {
        await txn.insert(
          'anki_exports',
          <String, Object?>{
            'item_id': id,
            'exported_at_utc': iso,
            'target': target,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}

String encodePrettyBackup(ShirubeBackup backup) {
  final raw = BackupCodec.encode(backup);
  final decoded = jsonDecode(raw);
  return const JsonEncoder.withIndent('  ').convert(decoded);
}
