import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

void main() {
  testWidgets('home review card moves from not started to caught up to due',
      (tester) async {
    var now = DateTime(2026, 12, 5, 10, 0);
    final controller = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => now,
    );
    await controller.initialize();
    await controller.completeOnboarding();
    addTearDown(controller.dispose);

    await tester.pumpWidget(ShirubeApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Aprenda o primeiro lote para começar as revisões.'),
        findsOneWidget);
    expect(find.text('Revisar agora'), findsNothing);

    await controller.recordReview(
      itemId: controller.activeBatch.itemIds.first,
      rating: FsrsRating.good,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Tudo em dia. Próxima revisão'), findsOneWidget);
    expect(find.text('Revisar agora'), findsNothing);

    now = DateTime(2027, 2, 1, 10, 0);
    await controller.setLocale('pt-BR');
    await tester.pumpAndSettle();
    expect(find.text('Para revisar hoje: 1'), findsOneWidget);
    expect(find.text('Revisar agora'), findsOneWidget);
  });
}
