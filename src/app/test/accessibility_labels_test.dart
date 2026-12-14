import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/batch_fixation_screen.dart';
import 'package:shirube_app/src/screens/home_screen.dart';
import 'package:shirube_app/src/screens/kana_sprint_screen.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/screens/notebook_screen.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/screens/settings_screen.dart';
import 'package:shirube_app/src/screens/study_path_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

Future<AppController> _controller() async {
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
  return c;
}

Widget _wrap(Widget child) => MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: child,
    );

void main() {
  final screens = <String, Widget Function(AppController)>{
    'review session': (c) => ReviewSessionScreen(controller: c),
    'practice notebook': (c) => PracticeNotebookScreen(controller: c),
    'kana studio': (c) => KanaStudioScreen(controller: c, batch: c.activeBatch),
    'kana sprint': (c) => KanaSprintScreen(controller: c),
    'batch fixation': (c) =>
        BatchFixationScreen(controller: c, batch: c.activeBatch),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} labels its back button and tap targets',
        (tester) async {
      final c = await _controller();
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(entry.value(c)));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Voltar'), findsWidgets);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }

  // These have no back button of their own, so they only need every control
  // to carry a label a screen reader can announce.
  final labelOnly = <String, Widget Function(AppController)>{
    'home': (c) => Scaffold(body: HomeScreen(controller: c)),
    'settings': (c) => SettingsScreen(controller: c),
    'study path': (c) => StudyPathScreen(controller: c),
  };

  for (final entry in labelOnly.entries) {
    testWidgets('${entry.key} labels every tap target', (tester) async {
      final c = await _controller();
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(entry.value(c)));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }
}
