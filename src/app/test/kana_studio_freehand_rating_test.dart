import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/calligraphy_canvas.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/real_fonts.dart';
import 'support/test_content.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('freehand check offers the four Anki-style ratings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 5, 10),
    );
    addTearDown(c.dispose);
    await c.initialize();
    await c.setLocale('pt-BR');

    await tester.pumpWidget(
      MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: KanaStudioScreen(
          controller: c,
          batch: c.catalog.batches.first,
          initialPhase: KanaStudioPhase.freehand,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await tester.dragFrom(
      tester.getCenter(find.byType(CalligraphyCanvas).first),
      const Offset(60, 30),
    );
    await tester.pump();
    await tester.tap(find.text(c.t('study.check_drawing')));
    await tester.pump(const Duration(milliseconds: 300));

    for (final key in <String>[
      'rating.again',
      'rating.hard',
      'rating.good',
      'rating.easy',
    ]) {
      expect(find.text(c.t(key)), findsOneWidget, reason: key);
    }
    expect(tester.takeException(), isNull);
  });
}
