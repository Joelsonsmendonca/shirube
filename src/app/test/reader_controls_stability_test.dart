import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/lesson_player_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

void main() {
  for (final locale in ['pt-BR', 'en', 'es']) {
    for (final width in [320.0, 360.0, 412.0]) {
      testWidgets('furigana modes keep the text still ($locale, $width px)',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final c = AppController(
            content: testContent(),
            store: MemoryLocalStore(),
            audio: NoopAudioService(),
            reminders: NoopReminderService(),
            vault: MemorySecureVault());
        await c.initialize();
        await c.setLocale(locale);
        addTearDown(c.dispose);
        final reading = c.content.readings
            .singleWhere((r) => r.id == 'ja:reading:a_nice_day');
        await tester.pumpWidget(MaterialApp(
            theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
            home: LessonPlayerScreen(controller: c, lesson: reading)));
        await tester.pumpAndSettle();
        final selector = find.byType(PopupMenuButton<FuriganaMode>);
        expect(
            find.descendant(
                of: selector,
                matching: find.byIcon(Icons.arrow_drop_down_rounded)),
            findsOneWidget);
        expect(tester.getSize(selector).height, greaterThanOrEqualTo(48));
        await tester.tap(selector);
        await tester.pumpAndSettle();
        await tester.tap(find.text(c.t('reader.none')).last);
        await tester.pumpAndSettle();
        expect(c.furigana, FuriganaMode.none);
        await c.setFurigana(FuriganaMode.all);
        await tester.pumpAndSettle();
        final all = tester.getCenter(find.text('天')).dy;
        await c.setFurigana(FuriganaMode.none);
        await tester.pumpAndSettle();
        final none = tester.getCenter(find.text('天')).dy;
        await c.setFurigana(FuriganaMode.unknownKanji);
        await tester.pumpAndSettle();
        final unknown = tester.getCenter(find.text('天')).dy;

        expect(none, all, reason: 'turning furigana off moved the text');
        expect(unknown, all,
            reason: 'the longest furigana label moved the text');
      });
    }
  }
}
