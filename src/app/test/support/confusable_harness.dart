import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/confusable_pairs_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'test_content.dart';

class RecordingAudio extends NoopAudioService {
  final List<String> readings = <String>[];

  @override
  Future<bool> playKanaReading(String reading) async {
    readings.add(reading);
    return true;
  }
}

final _promptPattern = RegExp(r'^Ouça e toque no caractere de "(.+)"$');

Future<AppController> confusableController(
  RecordingAudio audio, {
  bool studyAAndO = true,
}) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: audio,
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => DateTime(2026, 12, 11, 10),
  );
  await c.initialize();
  addTearDown(c.dispose);
  if (studyAAndO) {
    await c.recordReview(itemId: 'ja:hiragana:a', rating: FsrsRating.good);
    await c.recordReview(itemId: 'ja:hiragana:o', rating: FsrsRating.good);
  }
  return c;
}

Future<void> openConfusable(
  WidgetTester tester,
  AppController c, {
  String? script,
}) async {
  // The answered view is taller than the default 800x600 test surface and the
  // list builds lazily, so the next button would not exist.
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ConfusablePairsScreen(controller: c, initialScript: script),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

String promptReading(WidgetTester tester) {
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final match = _promptPattern.firstMatch(text.data ?? '');
    if (match != null) return match.group(1)!;
  }
  throw StateError('No prompt on screen');
}

StudyItem itemByReading(AppController c, String reading) => c.catalog.items
    .firstWhere((i) => i.script == 'hiragana' && i.reading == reading);

Color tileBorder(WidgetTester tester, String symbol) {
  final material = tester.widget<Material>(
    find.ancestor(of: find.text(symbol), matching: find.byType(Material)).first,
  );
  return ((material.shape! as RoundedRectangleBorder).side).color;
}

double tileBorderWidth(WidgetTester tester, String symbol) {
  final material = tester.widget<Material>(
    find.ancestor(of: find.text(symbol), matching: find.byType(Material)).first,
  );
  return ((material.shape! as RoundedRectangleBorder).side).width;
}

ShirubePalette screenPalette(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).last).palette;

Future<void> answerWith(WidgetTester tester, StudyItem item) async {
  await tester.tap(find.text(item.symbol));
  await tester.pumpAndSettle();
}
