import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

Future<AppController> _started() async {
  final now = DateTime(2026, 12, 5, 10);
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => now,
  );
  await c.initialize();
  await c.completeOnboarding();
  addTearDown(c.dispose);
  return c;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Escolha o que revisar').first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('caught up with no mistakes, the list says so instead of opening',
      (tester) async {
    final c = await _started();
    await c.recordReview(
      itemId: c.activeBatch.itemIds.first,
      rating: FsrsRating.good,
    );
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home.recent_mistakes')));
    await tester.pumpAndSettle();

    expect(
        find.text('Você não tem erros recentes para treinar.'), findsOneWidget);
    expect(find.byType(ReviewSessionScreen), findsNothing);
  });

  testWidgets('a forgotten character opens a recent mistakes session',
      (tester) async {
    final c = await _started();
    await c.recordReview(
      itemId: c.activeBatch.itemIds.first,
      rating: FsrsRating.again,
    );
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home.recent_mistakes')));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewSessionScreen), findsOneWidget);
  });

  testWidgets('with reviews due, the sheet offers a short session of ten',
      (tester) async {
    var now = DateTime(2026, 12, 1, 10);
    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => now,
    );
    await c.initialize();
    await c.completeOnboarding();
    addTearDown(c.dispose);
    await c.recordReview(
      itemId: c.activeBatch.itemIds.first,
      rating: FsrsRating.good,
    );
    now = DateTime(2026, 12, 20, 10);
    await tester.pumpWidget(ShirubeApp(controller: c));
    await _openSheet(tester);

    await tester.tap(find.byKey(const Key('review.short_session')));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewSessionScreen), findsOneWidget);
  });
}
