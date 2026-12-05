import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// A database laid out exactly like the app's sqflite schema version 3
/// (src/app/lib/src/services/local_store.dart).
String createAppDb(
  Directory dir, {
  int userVersion = 3,
  List<String> completedBatches = const <String>[],
  List<(String itemId, int rating, String localDate)> reviews =
      const <(String, int, String)>[],
  Map<String, String> prefs = const <String, String>{},
}) {
  final path = '${dir.path}/shirube.db';
  final db = sqlite3.open(path);
  try {
    db.execute('''
      CREATE TABLE reviews (
        review_id TEXT PRIMARY KEY, item_id TEXT NOT NULL,
        rating INTEGER NOT NULL, local_date TEXT NOT NULL,
        recorded_at_utc TEXT NOT NULL, device_id TEXT NOT NULL);
      CREATE TABLE batch_progress (
        batch_id TEXT PRIMARY KEY, completed INTEGER NOT NULL DEFAULT 0);
      CREATE TABLE custom_mnemonics (
        item_id TEXT NOT NULL, locale TEXT NOT NULL, text TEXT NOT NULL,
        updated_at_utc TEXT NOT NULL DEFAULT '1970-01-01T00:00:00.000Z',
        PRIMARY KEY (item_id, locale));
      CREATE TABLE prefs (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE anki_exports (
        item_id TEXT PRIMARY KEY, exported_at_utc TEXT NOT NULL,
        target TEXT NOT NULL);
    ''');
    for (final id in completedBatches) {
      db.execute('INSERT INTO batch_progress VALUES (?, 1)', <Object?>[id]);
    }
    db.execute("INSERT INTO batch_progress VALUES ('ja:hiragana:row_ka', 0)");
    var n = 0;
    for (final (itemId, rating, date) in reviews) {
      db.execute('INSERT INTO reviews VALUES (?, ?, ?, ?, ?, ?)', <Object?>[
        'review-${n++}',
        itemId,
        rating,
        date,
        '${date}T12:00:00.000Z',
        'Pixel-of-Ana',
      ]);
    }
    for (final entry in prefs.entries) {
      db.execute('INSERT INTO prefs VALUES (?, ?)', <Object?>[
        entry.key,
        entry.value,
      ]);
    }
    db.execute('PRAGMA user_version = $userVersion');
  } finally {
    db.close();
  }
  return path;
}
