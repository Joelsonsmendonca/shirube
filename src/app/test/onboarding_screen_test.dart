import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';

import 'support/test_content.dart';

Future<AppController> _controller() async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
  );
  await c.initialize();
  addTearDown(c.dispose);
  return c;
}

void main() {
  testWidgets('a new learner walks through four steps and lands on study',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = await _controller();
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    expect(find.text('Em qual idioma você quer usar o app?'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(c.uiLocale, 'en');
    expect(find.text('Which language do you want the app in?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Do you already know hiragana?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('How will you write?'), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(c.leftHanded, isTrue);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Want a daily reminder?'), findsOneWidget);
    expect(find.text('Everything works offline, with no account.'),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(c.needsOnboarding, isFalse);
    expect(find.text('Want a daily reminder?'), findsNothing);
  });

  testWidgets('skipping leaves a working app and never asks again',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = await _controller();
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();

    expect(c.needsOnboarding, isFalse);
    expect(find.text('Em qual idioma você quer usar o app?'), findsNothing);
  });

  testWidgets('going back keeps the earlier choice', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = await _controller();
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Atrás'));
    await tester.pumpAndSettle();

    expect(c.uiLocale, 'es');
    expect(find.text('¿En qué idioma quieres usar la app?'), findsOneWidget);
  });
}
