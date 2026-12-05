import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/lesson_player_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';

import 'support/test_content.dart';

void main() {
  for (final size in const <Size>[Size(412, 915), Size(1600, 900)]) {
    testWidgets(
        'a reading shows its whole text, then asks about it '
        '(${size.width.toInt()} px)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: () => DateTime(2026, 12, 5, 10),
      );
      await c.initialize();
      addTearDown(c.dispose);
      final reading = testContent().readings.first;
      await tester.pumpWidget(MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: LessonPlayerScreen(controller: c, lesson: reading),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Leia o texto com calma.'), findsOneWidget);
      expect(find.text('ぽち'), findsNWidgets(3),
          reason: 'every sentence is on the one screen');
      final translation = reading.examples.first.translationFor('pt-BR');
      expect(find.text(translation), findsNothing,
          reason: 'the learner reads before seeing the translation');
      await tester.tap(find.text('Mostrar tradução'));
      await tester.pumpAndSettle();
      expect(find.text(translation), findsOneWidget);

      await tester.tap(find.text('いぬ').first);
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'\binu\b')), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Complete com o que o texto diz.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
