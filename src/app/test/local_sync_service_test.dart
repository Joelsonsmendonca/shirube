import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/local_sync_service.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

Future<AppController> _makeController(DateTime now) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => now,
  );
  await c.initialize();
  return c;
}

void main() {
  test('v1 host rejecting savedWords asks both peers to upgrade', () async {
    final c = await _makeController(DateTime(2026, 12, 12));
    addTearDown(c.dispose);
    final service = LocalSyncService(
        httpClient: MockClient((request) async =>
            http.Response('{"code":"SYNC_UNKNOWN_FIELD"}', 400)));
    await expectLater(
        service.syncWithHttpHost(
            hostAddress: 'localhost',
            pin: '123456',
            localPayload: c.buildLocalSyncPayload()),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_UNSUPPORTED_VERSION')));
  });

  test(
      'syncs reviews, batches, and custom mnemonics bidirectionally over real loopback HTTP with PIN guard',
      () async {
    final phone = await _makeController(DateTime(2026, 12, 5, 9, 0));
    final pc = await _makeController(DateTime(2026, 12, 5, 9, 30));
    addTearDown(phone.dispose);
    addTearDown(pc.dispose);

    // Phone studies hiragana 'a' and writes a personal mnemonic for 'o'
    await phone.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.good);
    await phone.saveCustomMnemonic(
      itemId: 'ja:hiragana:o',
      text: 'Meu taco de golfe batendo na bola O',
    );

    // PC studies hiragana 'i' and completes row_a
    await pc.recordReview(itemId: 'ja:hiragana:i', rating: FsrsRating.hard);
    await pc.markBatchCompleted(pc.activeBatch);

    // Host on ephemeral port 0
    final hostInfo = await pc.startLocalSyncHost(port: 0);
    final hostAddress = '127.0.0.1:${hostInfo.port}';

    // Wrong PIN is rejected
    await expectLater(
      phone.syncWithHttpHost(hostAddress: hostAddress, pin: '000000'),
      throwsA(
          isA<DomainError>().having((e) => e.code, 'code', 'SYNC_PIN_INVALID')),
    );

    // Valid PIN merges both sides cleanly
    final total = await phone.syncWithHttpHost(
      hostAddress: hostAddress,
      pin: hostInfo.pin,
    );
    await pc.stopLocalSyncHost();

    expect(total, equals(2));
    expect(phone.totalReviewsCount, equals(2));
    expect(pc.totalReviewsCount, equals(2));

    // Both devices now have the personal mnemonic from phone and completed batch from PC
    final itemO =
        phone.catalog.items.firstWhere((i) => i.id == 'ja:hiragana:o');
    expect(pc.mnemonicForItem(itemO),
        equals('Meu taco de golfe batendo na bola O'));
    expect(phone.batchProgress.isCompleted('ja:hiragana:row_a'), isTrue);
  });

  test(
      'rankLanAddresses prioritizes physical LAN NICs over docker/bridge interfaces',
      () {
    final ranked = LocalSyncService.rankLanAddresses(
      const <({String ifaceName, String address})>[
        (ifaceName: 'docker0', address: '172.17.0.1'),
        (ifaceName: 'br-da676086ad99', address: '172.20.0.1'),
        (ifaceName: 'eno1', address: '192.168.0.15'),
        (ifaceName: 'tailscale0', address: '100.64.0.1'),
      ],
    );
    expect(ranked.first, equals('192.168.0.15'));
  });

  test('USB reverse keeps the phone preset port and forwards to host port', () {
    expect(
      LocalSyncService.adbReverseSetupArgs(43127),
      <String>['reverse', 'tcp:${LocalSyncPayload.defaultPort}', 'tcp:43127'],
    );
  });
}
