import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/calligraphy_canvas.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

Future<AppController> _createTestController() async {
  final controller = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => DateTime(2026, 12, 5, 10, 0),
  );
  await controller.initialize();
  await controller.completeOnboarding();
  return controller;
}

void main() {
  testWidgets('boots offline, switches all 4 themes and locales cleanly',
      (tester) async {
    final controller = await _createTestController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(ShirubeApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Shirube'), findsOneWidget);
    expect(find.text('Começar prática'), findsOneWidget);

    for (final themeId in ShirubeThemeId.values) {
      await controller.setTheme(themeId);
      await tester.pumpAndSettle();
      expect(controller.themeId, equals(themeId));
    }

    await controller.setLocale('en');
    await tester.pumpAndSettle();
    expect(find.text('Start practice'), findsOneWidget);

    await controller.setLocale('es');
    await tester.pumpAndSettle();
    expect(find.text('Empezar práctica'), findsOneWidget);
  });

  testWidgets('unlocks real mini-words after completing first vowel batch',
      (tester) async {
    final controller = await _createTestController();
    addTearDown(controller.dispose);

    expect(controller.unlockedMiniWords, isEmpty);

    await controller.markBatchCompleted(controller.activeBatch);
    expect(
      controller.unlockedMiniWords.map((w) => w.text),
      containsAll(<String>['あい', 'うえ', 'あお']),
    );
  });

  testWidgets(
      'opens Kana Studio and automatically switches to Stylus-only on S Pen input',
      (tester) async {
    final controller = await _createTestController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(ShirubeApp(controller: controller));
    await tester.pumpAndSettle();

    // The suggested lesson card sits above the batch, so the button can start
    // below the fold of the 800x600 test surface.
    await tester.ensureVisible(find.text('Começar prática'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar prática'));
    await tester.pumpAndSettle();

    // Phase 1: Walk through the 5 visual cues of row_a.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
    }

    // Phase 2: Answer the 5 quick sight-check prompts to enter Guided tracing.
    final rowItems = controller.itemsForBatch(controller.activeBatch);
    final readingBySymbol = <String, String>{
      for (final item in rowItems) item.symbol: item.reading,
    };
    for (var i = 0; i < 5; i++) {
      final symbol = readingBySymbol.keys.firstWhere(
        (s) => find.text(s).evaluate().isNotEmpty,
      );
      await tester.tap(find.text(readingBySymbol[symbol]!));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }

    expect(controller.stylusOnly, isFalse);

    final canvasFinder = find.byType(CalligraphyCanvas);
    expect(canvasFinder, findsOneWidget);
    final center = tester.getCenter(canvasFinder);
    final gesture =
        await tester.startGesture(center, kind: PointerDeviceKind.stylus);
    await gesture.moveBy(const Offset(40, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(controller.stylusOnly, isTrue);
  });

  test(
      'hides AI Tutor when unconfigured and protects local progress on corrupt backup import',
      () async {
    final controller = await _createTestController();
    addTearDown(controller.dispose);

    expect(controller.aiConfig.isEnabled, isFalse);

    await controller.recordReview(
        itemId: 'ja:hiragana:a', rating: FsrsRating.good);
    expect(controller.streak.currentDays, equals(1));

    await expectLater(
      controller.importBackupJson('{"schemaVersion": 99}'),
      throwsA(isA<DomainError>()
          .having((e) => e.code, 'code', 'BACKUP_UNSUPPORTED_VERSION')),
    );
    // Existing local progress remains untouched after rejected backup import.
    expect(controller.streak.currentDays, equals(1));
  });
}
