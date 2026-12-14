import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

Future<AppController> _controller({required DateTime Function() clock}) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: clock,
  );
  await c.initialize();
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('a forgotten character becomes a recent mistake to practise', () async {
    final now = DateTime(2026, 12, 14, 10);
    final c = await _controller(clock: () => now);
    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.again);
    await c.recordReview(itemId: 'ja:hiragana:i', rating: FsrsRating.good);

    final tasks = c.recentMistakeTasks();

    expect(tasks, hasLength(1));
    expect((tasks.single as WritingTask).item.id, 'ja:hiragana:a');
  });

  test('a character remembered afterwards leaves the list', () async {
    var now = DateTime(2026, 12, 14, 10);
    final c = await _controller(clock: () => now);
    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.again);
    // Two reviews never share an instant on a real clock, and ties are
    // ordered by a random review id.
    now = now.add(const Duration(minutes: 1));
    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.good);

    expect(c.recentMistakeTasks(), isEmpty);
  });

  test('with no mistakes the list is empty instead of an error', () async {
    final c = await _controller(clock: () => DateTime(2026, 12, 14, 10));

    expect(c.recentMistakeTasks(), isEmpty);
  });

  test('a short session never exceeds its task cap', () async {
    var now = DateTime(2026, 12, 1, 10);
    final c = await _controller(clock: () => now);
    final ids = JapaneseKanaCatalog.build()
        .items
        .where((i) => i.script == 'hiragana')
        .take(AppController.shortSessionTasks + 6)
        .map((i) => i.id)
        .toList();
    for (final id in ids) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    now = DateTime(2026, 12, 20, 10);

    expect(c.reviewTasks.length, greaterThan(AppController.shortSessionTasks));
    expect(c.shortSessionReviewTasks().length, AppController.shortSessionTasks);
  });
}
