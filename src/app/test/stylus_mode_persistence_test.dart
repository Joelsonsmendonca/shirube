import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';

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
  test('stylus-only mode is remembered after a restart', () async {
    final store = MemoryLocalStore();
    final first = await _controller(store);
    expect(first.stylusOnly, isFalse);

    await first.setStylusOnly(true);

    final restarted = await _controller(store);
    expect(restarted.stylusOnly, isTrue);
  });

  test('turning stylus-only mode off is remembered too', () async {
    final store = MemoryLocalStore();
    final first = await _controller(store);
    await first.setStylusOnly(true);
    await first.setStylusOnly(false);

    final restarted = await _controller(store);
    expect(restarted.stylusOnly, isFalse);
  });
}
