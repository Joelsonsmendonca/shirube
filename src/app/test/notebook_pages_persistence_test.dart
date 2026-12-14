import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

class _RecordingStore extends MemoryLocalStore {
  final Map<String, String> writes = <String, String>{};

  @override
  Future<void> savePref(String key, String value) {
    writes[key] = value;
    return super.savePref(key, value);
  }
}

Future<AppController> _controller(_RecordingStore store) async {
  final c = AppController(
    content: testContent(),
    store: store,
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
  );
  await c.initialize();
  addTearDown(c.dispose);
  return c;
}

Map<String, Object?> _page(String id) => SavedNotebookPage(
      id: id,
      title: 'Page $id',
      savedAtUtc: DateTime.utc(2026, 12, 1),
      boxes: const <List<List<StrokePoint>>>[],
    ).toJson();

void main() {
  test('a page this version cannot read survives saving another page',
      () async {
    final store = _RecordingStore();
    final future = <String, Object?>{'id': 'nb-future', 'schemaVersion': 99};
    await store.savePref(
        'savedNotebookPages', jsonEncode(<Object?>[_page('nb-a'), future]));
    final c = await _controller(store);

    await c.saveNotebookPage(
        title: 'New', boxes: const <List<List<StrokePoint>>>[]);

    final written = jsonDecode(store.writes['savedNotebookPages']!) as List;
    expect(written, contains(equals(future)));
    expect(
        written
            .whereType<Map<String, Object?>>()
            .where((e) => e['id'] == 'nb-a'),
        hasLength(1));
  });

  test('a page this version cannot read survives deleting another page',
      () async {
    final store = _RecordingStore();
    final future = <String, Object?>{'id': 'nb-future', 'schemaVersion': 99};
    await store.savePref(
        'savedNotebookPages', jsonEncode(<Object?>[_page('nb-a'), future]));
    final c = await _controller(store);

    await c.deleteNotebookPage('nb-a');

    final written = jsonDecode(store.writes['savedNotebookPages']!) as List;
    expect(written, equals(<Object?>[future]));
  });

  test('corrupt stored JSON is kept verbatim instead of being overwritten',
      () async {
    final store = _RecordingStore();
    await store.savePref('savedNotebookPages', '[{"id": "nb-truncated"');
    final c = await _controller(store);

    await c.saveNotebookPage(
        title: 'New', boxes: const <List<List<StrokePoint>>>[]);

    expect(store.writes['savedNotebookPages'],
        contains('[{\\"id\\": \\"nb-truncated\\"'));
  });

  test('the controller reports how many pages could not be read', () async {
    final store = _RecordingStore();
    await store.savePref(
        'savedNotebookPages',
        jsonEncode(<Object?>[
          _page('nb-a'),
          <String, Object?>{'id': 'x'}
        ]));
    final c = await _controller(store);

    expect(c.savedNotebookPages, hasLength(1));
    expect(c.unreadableNotebookCount, 1);
  });
}
