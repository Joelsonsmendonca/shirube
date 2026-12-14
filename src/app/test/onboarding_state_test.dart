import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

Future<AppController> _controller(MemoryLocalStore store) async {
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

void main() {
  test('a fresh install needs onboarding', () async {
    final c = await _controller(MemoryLocalStore());
    expect(c.needsOnboarding, isTrue);
  });

  test('finishing onboarding is remembered after a restart', () async {
    final store = MemoryLocalStore();
    final first = await _controller(store);

    await first.completeOnboarding();

    expect(first.needsOnboarding, isFalse);
    expect((await _controller(store)).needsOnboarding, isFalse);
  });

  test('a learner who already studied never sees onboarding after an update',
      () async {
    final store = MemoryLocalStore();
    await store.appendReview(
      ReviewEvent.create(
        itemId: JapaneseKanaCatalog.build().batches.first.itemIds.first,
        rating: FsrsRating.good,
        localDate: CivilDate(2026, 12, 1),
        recordedAtUtc: DateTime.utc(2026, 12, 1, 12),
        deviceId: 'test',
      ),
    );

    final c = await _controller(store);

    expect(c.needsOnboarding, isFalse);
  });

  test('completed batches also count as prior study', () async {
    final store = MemoryLocalStore();
    await store.saveUnlockedBatches(
      <String>{'ja:hiragana:row_a', 'ja:hiragana:row_ka'},
      <String>{'ja:hiragana:row_a'},
    );

    final c = await _controller(store);

    expect(c.needsOnboarding, isFalse);
  });
}
