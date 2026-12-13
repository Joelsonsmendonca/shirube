import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';

import 'package:shirube_core/shirube_core.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/test_content.dart';

void main() {
  test('v3 upgrade retains progress and saved words survive stale sync',
      () async {
    final tmp = Directory.systemTemp.createTempSync('shirube_upgrade_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final path = p.join(tmp.path, 'legacy.db');
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(path);
    await db.execute(
        'CREATE TABLE batch_progress(batch_id TEXT PRIMARY KEY, completed INTEGER)');
    await db.execute("INSERT INTO batch_progress VALUES ('legacy',1)");
    await db.execute('CREATE TABLE prefs(key TEXT PRIMARY KEY,value TEXT)');
    await db.execute('CREATE TABLE anki_exports(item_id TEXT PRIMARY KEY)');
    await db.execute('CREATE TABLE reviews(review_id TEXT PRIMARY KEY)');
    await db.execute('CREATE TABLE custom_mnemonics(item_id TEXT PRIMARY KEY)');
    await db.setVersion(3);
    await db.close();
    final store = await SqliteLocalStore.open(overridePath: path);
    final state = await store.loadState();
    expect(state.completedBatchIds, contains('legacy'));
    expect(state.savedWords, isEmpty);
    final controller = AppController(
        content: testContent(),
        store: store,
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault());
    addTearDown(controller.dispose);
    await controller.initialize();
    final word = controller.content.allWords
        .firstWhere((w) => !controller.content.words.any((c) => c.id == w.id));
    await controller.saveWord(word);
    final snapshot = controller.buildLocalSyncPayload();
    await controller.removeSavedWord(word.id);
    await controller.applyLocalSyncPayload(snapshot);
    expect(controller.savedWords.single.removed, isTrue);
    await controller.saveWord(word);
    expect(
        controller.reviewTasks.whereType<WordTask>().single.word.id, word.id);
    expect(controller.pendingAnkiNotes.single.itemId, word.id);
    await controller.importBackupJson(controller.exportBackupJson());
    expect(controller.savedWords.single.wordId, word.id);
  });

  group('Backup export/import preserves winding path progress (SQLite)', () {
    test('round-trips completed batches and mastered scripts through SQLite',
        () async {
      final tmp = Directory.systemTemp.createTempSync('shirube_backup_v2_');
      addTearDown(() => tmp.deleteSync(recursive: true));

      final sourceStore = await SqliteLocalStore.open(
        overridePath: p.join(tmp.path, 'source.db'),
      );
      final source = AppController(
        content: testContent(),
        store: sourceStore,
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: () => DateTime(2026, 12, 10, 12, 0),
      );
      addTearDown(source.dispose);
      await source.initialize();

      final first = source.catalog.batches[0];
      final second = source.catalog.batches[1];
      final third = source.catalog.batches[2];
      await source.markBatchCompleted(first);
      await source.markBatchCompleted(second);
      await source.markScriptMastered('katakana');

      expect(source.progress.nextBatch?.id, third.id);
      final backupJson = source.exportBackupJson();

      final targetStore = await SqliteLocalStore.open(
        overridePath: p.join(tmp.path, 'target.db'),
      );
      final target = AppController(
        content: testContent(),
        store: targetStore,
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: () => DateTime(2026, 12, 10, 12, 5),
      );
      addTearDown(target.dispose);
      await target.initialize();
      await target.importBackupJson(backupJson);

      expect(
        target.batchProgress.completedBatchIds,
        containsAll(<String>[first.id, second.id]),
      );
      expect(
        target.batchProgress.unlockedBatchIds,
        containsAll(<String>[first.id, second.id, third.id]),
      );
      expect(target.isScriptMastered('katakana'), isTrue);
      expect(target.progress.nextBatch?.id, third.id);
    });

    test(
        'legacy v1 backup without completedBatchIds restores winding path position',
        () async {
      final tmp = Directory.systemTemp.createTempSync('shirube_backup_v1_');
      addTearDown(() => tmp.deleteSync(recursive: true));

      final store = await SqliteLocalStore.open(
        overridePath: p.join(tmp.path, 'legacy.db'),
      );
      final controller = AppController(
        content: testContent(),
        store: store,
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: () => DateTime(2026, 12, 10, 12, 5),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      final first = controller.catalog.batches[0];
      final second = controller.catalog.batches[1];
      final third = controller.catalog.batches[2];

      final legacyV1Json = jsonEncode(<String, Object?>{
        'schemaVersion': 1,
        'exportedAtUtc': '2026-12-10T12:00:00.000Z',
        'uiLocale': 'pt-BR',
        'unlockedBatchIds': <String>[first.id, second.id, third.id],
        'customMnemonics': <String, Object?>{},
        'reviews': <Object?>[],
      });

      await controller.importBackupJson(legacyV1Json);

      expect(
        controller.batchProgress.completedBatchIds,
        containsAll(<String>[first.id, second.id]),
      );
      expect(controller.batchProgress.isCompleted(third.id), isFalse);
      expect(controller.progress.nextBatch?.id, third.id);
    });
  });
}
