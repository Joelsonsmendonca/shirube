import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:shirube_mcp/shirube_mcp.dart';
import 'package:test/test.dart';

import 'support/app_db.dart';

Matcher _error(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('shirube_mcp_db'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('reads completed batches, reviews and study prefs', () {
    final path = createAppDb(
      dir,
      completedBatches: <String>['ja:hiragana:row_a'],
      reviews: <(String, int, String)>[
        ('ja:hiragana:ka', FsrsRating.good.value, '2026-12-05'),
      ],
      prefs: <String, String>{'uiLocale': 'es', 'batchesPerDay': '2'},
    );
    final snapshot = LearnerDb(path).read();
    expect(snapshot.completedBatchIds, <String>{'ja:hiragana:row_a'});
    expect(snapshot.reviews.single.itemId, 'ja:hiragana:ka');
    expect(snapshot.reviews.single.localDate, CivilDate.parse('2026-12-05'));
    expect(snapshot.uiLocale, 'es');
    expect(snapshot.batchesPerDay, 2);
  });

  test('falls back to the app defaults when prefs are missing or invalid', () {
    final path = createAppDb(
      dir,
      prefs: <String, String>{'batchesPerDay': '9'},
    );
    final snapshot = LearnerDb(path).read();
    expect(snapshot.uiLocale, 'pt-BR');
    expect(snapshot.batchesPerDay, 3);
  });

  test('never changes the database file', () {
    final path = createAppDb(
      dir,
      reviews: <(String, int, String)>[
        ('ja:hiragana:a', FsrsRating.good.value, '2026-12-05'),
      ],
    );
    final before = File(path).readAsBytesSync();
    LearnerDb(path).read();
    expect(File(path).readAsBytesSync(), before);
    expect(File('$path-journal').existsSync(), isFalse);
  });

  test('a missing database asks to open the app once', () {
    expect(
      () => LearnerDb('${dir.path}/none.db').read(),
      _error('MCP_DB_NOT_FOUND'),
    );
    expect(File('${dir.path}/none.db').existsSync(), isFalse);
  });

  test('an empty database file also asks to open the app once', () {
    final path = '${dir.path}/empty.db';
    File(path).writeAsBytesSync(const <int>[]);
    expect(() => LearnerDb(path).read(), _error('MCP_DB_NOT_FOUND'));
  });

  test('a database from a newer app asks to update instead of misreading', () {
    final path = createAppDb(dir, userVersion: LearnerDb.supportedVersion + 1);
    expect(
      () => LearnerDb(path).read(),
      throwsA(
        isA<DomainError>()
            .having((e) => e.code, 'code', 'MCP_DB_NEWER_THAN_MCP')
            .having(
              (e) => e.params['dbVersion'],
              'dbVersion',
              LearnerDb.supportedVersion + 1,
            ),
      ),
    );
  });

  test('a file that is not a database fails with a clear code', () {
    final path = '${dir.path}/junk.db';
    File(path).writeAsStringSync('not sqlite at all, just some text here');
    expect(() => LearnerDb(path).read(), _error('MCP_DB_UNREADABLE'));
  });
}
