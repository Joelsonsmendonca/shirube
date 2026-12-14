import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/onboarding_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';

import 'support/test_content.dart';

void main() {
  for (final locale in <String>['pt-BR', 'en', 'es']) {
    for (final width in <double>[320, 360, 412]) {
      testWidgets('every onboarding step fits $width px in $locale',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final c = AppController(
          content: testContent(),
          store: MemoryLocalStore(),
          audio: NoopAudioService(),
          reminders: NoopReminderService(),
          vault: MemorySecureVault(),
        );
        await c.initialize();
        addTearDown(c.dispose);
        await c.setLocale(locale);
        await tester.pumpWidget(MaterialApp(
          theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
          home: OnboardingScreen(controller: c),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (var step = 1; step < 4; step++) {
          await tester.tap(find.byKey(const Key('onboarding-next')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'step ${step + 1}');
        }
      });
    }
  }
}
