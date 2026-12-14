import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/lesson_player_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';

import 'support/test_content.dart';

void main() {
  testWidgets('a beginner is offered how Japanese works and can open it',
      (tester) async {
    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 5, 10),
    );
    await c.initialize();
    await c.completeOnboarding();
    addTearDown(c.dispose);
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();
    tester.takeException();

    final card = find.text('Como o japonês funciona');
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(LessonPlayerScreen), findsOneWidget);
    expect(find.text('ひらがな　カタカナ　漢字'), findsOneWidget);
  });
}
