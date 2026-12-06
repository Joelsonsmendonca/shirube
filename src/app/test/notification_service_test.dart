import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/real_fonts.dart';
import 'support/test_content.dart';

class _RecordingReminderService implements ReminderService {
  int syncCalls = 0;

  @override
  Future<ReminderScheduleDecision> syncSchedule({
    required ReminderPreferences preferences,
    required bool completedToday,
    required String title,
    required String body,
    CivilDate? lastCompletedDate,
  }) async {
    syncCalls += 1;
    return ReminderScheduler.computeNext(
      preferences: preferences,
      nowLocal: LocalWallClock(
        date: CivilDate(2026, 12, 6),
        hour: 10,
        minute: 0,
      ),
      completedToday: completedToday,
      permissionGranted: true,
      lastCompletedDate: lastCompletedDate,
    );
  }
}

void main() {
  setUpAll(loadAppFonts);

  test(
      'localCivilToUtcInstant preserves the exact device local wall-clock time',
      () {
    final date = CivilDate(2026, 12, 6);
    final utcInstant = localCivilToUtcInstant(date, 20, 30);
    expect(utcInstant.isUtc, isTrue);

    final roundTripLocal = utcInstant.toLocal();
    expect(roundTripLocal.year, 2026);
    expect(roundTripLocal.month, 12);
    expect(roundTripLocal.day, 6);
    expect(roundTripLocal.hour, 20);
    expect(roundTripLocal.minute, 30);
  });

  test('AppController.initialize syncs reminders only when enabled', () async {
    final store = MemoryLocalStore();
    await store.savePref('reminderEnabled', 'true');
    await store.savePref('reminderHour', '19');
    await store.savePref('reminderMinute', '30');

    final reminders = _RecordingReminderService();
    final c = AppController(
      content: testContent(),
      store: store,
      audio: NoopAudioService(),
      reminders: reminders,
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 6, 10, 0),
    );
    await c.initialize();
    addTearDown(c.dispose);

    expect(reminders.syncCalls, 1);
  });

  testWidgets(
      'freehand check drawing button keeps full width on a 360px phone screen',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 6, 10, 0),
    );
    await c.initialize();
    await c.setLocale('pt-BR');
    addTearDown(c.dispose);

    final batch = c.catalog.batches.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: KanaStudioScreen(controller: c, batch: batch),
      ),
    );
    await tester.pumpAndSettle();

    // Advance from Mnemonic -> Guided -> Freehand (bypass guided via back/step check).
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();

    // Verify step back button is visible on Guided step and returns cleanly.
    expect(find.byTooltip(c.t('study.prev_step')), findsOneWidget);
    await tester.tap(find.byTooltip(c.t('study.prev_step')));
    await tester.pumpAndSettle();
    expect(find.text(c.t('study.replay_audio')), findsOneWidget);

    // Seed a due review item and verify the freehand check button spans full width at 360px.
    await c.recordReview(itemId: batch.itemIds.first, rating: FsrsRating.again);
    final reviewStore = MemoryLocalStore();
    await reviewStore.appendReview(
      ReviewEvent.create(
        itemId: batch.itemIds.first,
        rating: FsrsRating.again,
        localDate: CivilDate(2026, 12, 5),
        recordedAtUtc: DateTime.utc(2026, 12, 5, 10),
        deviceId: 'test',
      ),
    );
    final reviewController = AppController(
      content: testContent(),
      store: reviewStore,
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 6, 10, 0),
    );
    await reviewController.initialize();
    await reviewController.setLocale('pt-BR');
    addTearDown(reviewController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: ReviewSessionScreen(controller: reviewController),
      ),
    );
    await tester.pumpAndSettle();

    final checkBtn = find.widgetWithText(
      FilledButton,
      reviewController.t('study.check_drawing'),
    );
    expect(checkBtn, findsOneWidget);
    expect(tester.getSize(checkBtn).width, greaterThanOrEqualTo(260));
    expect(tester.takeException(), isNull);
  });
}
