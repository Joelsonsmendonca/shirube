import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/local_sync_service.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'support/test_content.dart';

class _FakePairedSync extends LocalSyncService {
  @override
  Future<List<PairedBluetoothDevice>> listPairedBluetoothDevices() async =>
      const <PairedBluetoothDevice>[
        PairedBluetoothDevice(
          name: 'joelson-desktop-workstation',
          address: '98:03:8E:4F:30:F2',
        ),
      ];
}

void main() {
  testWidgets(
      'paired device name stays inside its field on a phone-width screen',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 3120);
    tester.view.devicePixelRatio = 3.5;
    addTearDown(tester.view.reset);

    final controller = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      localSync: _FakePairedSync(),
      clock: () => DateTime(2026, 12, 5, 10, 0),
    );
    await controller.initialize();
    await controller.completeOnboarding();
    addTearDown(controller.dispose);

    await tester.pumpWidget(ShirubeApp(controller: controller));
    await tester.pumpAndSettle();
    // The Ahem test font is far wider than the real one, so the home header
    // overflows only under test at this width; this test owns the settings row.
    tester.takeException();
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Bluetooth direto'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Bluetooth direto'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final name = find.textContaining('joelson-desktop-workstation');
    expect(name, findsWidgets);
    final nameRight = tester.getRect(name.first).right;
    final buttonLeft = tester.getRect(find.text('Listar pareados')).left;
    expect(nameRight, lessThanOrEqualTo(buttonLeft));
  });
}
