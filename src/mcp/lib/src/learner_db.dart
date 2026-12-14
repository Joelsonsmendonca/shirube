import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:sqlite3/sqlite3.dart';

class LearnerSnapshot {
  const LearnerSnapshot({
    required this.completedBatchIds,
    required this.reviews,
    required this.uiLocale,
    required this.batchesPerDay,
    this.savedWords = const <SavedWordEntry>[],
    this.writingOnly = false,
  });

  final Set<String> completedBatchIds;
  final List<ReviewEvent> reviews;
  final String uiLocale;
  final int batchesPerDay;
  final List<SavedWordEntry> savedWords;
  final bool writingOnly;
}

/// Reads the app's local database without ever writing to it, so the app can
/// stay open and no progress can be damaged. Device ids, custom mnemonics
/// and exports are never read.
class LearnerDb {
  LearnerDb(this.path);

  /// The app's sqflite schema version this build understands; a newer app
  /// may have changed tables this reader would otherwise misread.
  static const int supportedVersion = 4;

  final String path;

  LearnerSnapshot read() {
    final file = File(path);
    if (!file.existsSync() || file.lengthSync() == 0) {
      throw const DomainError('MCP_DB_NOT_FOUND', <String, Object?>{
        'action': 'OPEN_APP_ONCE',
      });
    }
    final Database db;
    try {
      db = sqlite3.open(path, mode: OpenMode.readOnly);
    } on SqliteException catch (e) {
      throw DomainError('MCP_DB_UNREADABLE', <String, Object?>{
        'sqliteCode': e.extendedResultCode,
      });
    }
    try {
      db.execute('PRAGMA busy_timeout = 2000');
      final version = db.select('PRAGMA user_version').first.columnAt(0) as int;
      if (version == 0) {
        throw const DomainError('MCP_DB_NOT_FOUND', <String, Object?>{
          'action': 'OPEN_APP_ONCE',
        });
      }
      if (version > supportedVersion) {
        throw DomainError('MCP_DB_NEWER_THAN_MCP', <String, Object?>{
          'dbVersion': version,
          'supportedVersion': supportedVersion,
          'action': 'UPDATE_SHIRUBE',
        });
      }
      final prefs = <String, String>{
        for (final row in db.select('SELECT key, value FROM prefs'))
          row['key'] as String: row['value'] as String,
      };
      return LearnerSnapshot(
        completedBatchIds: <String>{
          for (final row in db.select(
            'SELECT batch_id FROM batch_progress WHERE completed = 1',
          ))
            row['batch_id'] as String,
        },
        savedWords: [
          if (version >= 4)
            for (final row in db.select(
              'SELECT word_id, saved_local_date, updated_at_utc, removed FROM saved_words',
            ))
              SavedWordEntry(
                wordId: row['word_id'] as String,
                savedLocalDate: CivilDate.parse(
                  row['saved_local_date'] as String,
                ),
                updatedAtUtc: DateTime.parse(
                  row['updated_at_utc'] as String,
                ).toUtc(),
                removed: row['removed'] == 1,
              ),
        ],
        reviews: <ReviewEvent>[
          for (final row in db.select(
            'SELECT review_id, item_id, rating, local_date, recorded_at_utc '
            'FROM reviews',
          ))
            ReviewEvent(
              reviewId: row['review_id'] as String,
              itemId: row['item_id'] as String,
              rating: FsrsRating.fromValue(row['rating'] as int),
              localDate: CivilDate.parse(row['local_date'] as String),
              recordedAtUtc: DateTime.parse(
                row['recorded_at_utc'] as String,
              ).toUtc(),
              // The real device name is personal and never leaves the app.
              deviceId: 'local',
            ),
        ],
        uiLocale: prefs['uiLocale'] ?? 'pt-BR',
        batchesPerDay: (int.tryParse(prefs['batchesPerDay'] ?? '') ?? 1).clamp(
          1,
          3,
        ),
        writingOnly: prefs['reviewWritingOnly'] == 'true',
      );
    } on SqliteException catch (e) {
      throw DomainError('MCP_DB_UNREADABLE', <String, Object?>{
        'sqliteCode': e.extendedResultCode,
      });
    } finally {
      db.close();
    }
  }
}
