import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/placement_quiz_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'test_content.dart';

/// Records the kana readings played so a test can learn which character an
/// audio question is asking for without reading private screen state.
class RecordingAudio extends NoopAudioService {
  final List<String> readings = <String>[];

  @override
  Future<bool> playKanaReading(String reading) async {
    readings.add(reading);
    return true;
  }
}

class PlacementHarness {
  PlacementHarness(this.c, this.audio);

  final AppController c;
  final RecordingAudio audio;

  String t(String key,
          [Map<String, Object> params = const <String, Object>{}]) =>
      c.t(key, params);

  ShirubePalette palette(WidgetTester tester) =>
      tester.element(find.byType(PlacementQuizScreen)).palette;
}

Future<PlacementHarness> bootPlacement() async {
  final audio = RecordingAudio();
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: audio,
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => DateTime(2026, 12, 14, 10),
  );
  await c.initialize();
  await c.completeOnboarding();
  addTearDown(c.dispose);
  return PlacementHarness(c, audio);
}

/// Pushes the screen over a launcher route so a pop is observable.
Future<void> openPlacement(
  WidgetTester tester,
  PlacementHarness h,
  String script,
) async {
  // Tall enough that the check button never falls below the fold.
  tester.view.physicalSize = const Size(900, 1600);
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
                    PlacementQuizScreen(controller: h.c, script: script),
              ),
            ),
            child: const Text('open-placement'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open-placement'));
  await tester.pumpAndSettle();
}

Finder get optionTiles => find.descendant(
      of: find.byType(GridView),
      matching: find.byType(InkWell),
    );

bool isAudioQuestion(PlacementHarness h) =>
    find.text(h.t('fixation.listen_pick')).evaluate().isNotEmpty;

/// The character the current question asks for, derived only from what is
/// on screen (and the audio played), because question order is random.
StudyItem currentTarget(
    WidgetTester tester, PlacementHarness h, String script) {
  final items = h.c.catalog.items.where(
    (i) => i.script == script && i.symbol.runes.length == 1,
  );
  if (isAudioQuestion(h)) {
    final reading = h.audio.readings.last;
    final shown = <String>{
      for (final tile in optionTiles.evaluate())
        ...find
            .descendant(
                of: find.byWidget(tile.widget), matching: find.byType(Text))
            .evaluate()
            .map((e) => (e.widget as Text).data!),
    };
    return items.firstWhere(
      (i) => i.reading == reading && shown.contains(i.symbol),
    );
  }
  final big = find.byWidgetPredicate(
    (w) => w is Text && w.style?.fontSize == 72,
  );
  final symbol = tester.widget<Text>(big).data!;
  return items.firstWhere((i) => i.symbol == symbol);
}

String optionLabel(PlacementHarness h, StudyItem item) =>
    isAudioQuestion(h) ? item.symbol : item.reading;

Finder optionFor(PlacementHarness h, StudyItem item) => find.descendant(
      of: optionTiles,
      matching: find.text(optionLabel(h, item)),
    );

/// An option that is not the target, found by label so no catalog guess is
/// needed about which distractors were drawn.
Finder wrongOption(PlacementHarness h, StudyItem target) {
  final targetLabel = optionLabel(h, target);
  final labels = <String>[
    for (final tile in optionTiles.evaluate())
      (find
              .descendant(
                of: find.byWidget(tile.widget),
                matching: find.byType(Text),
              )
              .evaluate()
              .first
              .widget as Text)
          .data!,
  ];
  final wrong = labels.firstWhere((l) => l != targetLabel);
  return find.descendant(of: optionTiles, matching: find.text(wrong));
}

BoxDecoration optionDecoration(WidgetTester tester, Finder label) {
  final tile = find.ancestor(of: label, matching: optionTiles);
  final box = find
      .descendant(of: tile, matching: find.byType(Container))
      .evaluate()
      .first
      .widget as Container;
  return box.decoration! as BoxDecoration;
}

Future<void> tapCheck(WidgetTester tester, PlacementHarness h) async {
  await tester.tap(find.text(h.t('lesson.check')));
  await tester.pumpAndSettle();
}

Future<void> tapNext(WidgetTester tester, PlacementHarness h) async {
  await tester.tap(find.text(h.t('lesson.next')));
  await tester.pumpAndSettle();
}

/// Answers the current question and advances.
Future<void> answerCurrent(
  WidgetTester tester,
  PlacementHarness h,
  String script, {
  required bool right,
}) async {
  final target = currentTarget(tester, h, script);
  await tester.tap(right ? optionFor(h, target) : wrongOption(h, target));
  await tester.pump();
  await tapCheck(tester, h);
  await tapNext(tester, h);
}

/// Plays all ten questions, the first [rightCount] answered correctly.
Future<void> playQuiz(
  WidgetTester tester,
  PlacementHarness h,
  String script, {
  required int rightCount,
}) async {
  await tester.tap(find.text(h.t('placement.start_quiz')));
  await tester.pumpAndSettle();
  for (var i = 0; i < 10; i++) {
    await answerCurrent(tester, h, script, right: i < rightCount);
  }
}
