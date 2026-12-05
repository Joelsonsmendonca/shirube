import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/home_screen.dart';
import 'package:shirube_app/src/screens/kana_studio_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/real_fonts.dart';
import 'support/test_content.dart';

class _RecordingAudio implements AudioService {
  final List<String> played = <String>[];

  @override
  Future<bool> playKanaReading(String reading) async {
    played.add('kana:$reading');
    return true;
  }

  @override
  Future<bool> playWordId(String wordId) async => true;

  @override
  Future<bool> playSentence(String audioId) async => true;

  @override
  Future<bool> playKanjiId(String kanjiId) async {
    played.add(kanjiId);
    return true;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  late MemoryLocalStore store;
  late _RecordingAudio audio;

  setUpAll(loadAppFonts);

  setUp(() {
    store = MemoryLocalStore();
    audio = _RecordingAudio();
  });

  Future<AppController> launch() async {
    final c = AppController(
      content: testContent(),
      store: store,
      audio: audio,
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 5, 10),
    );
    await c.initialize();
    return c;
  }

  Future<void> finishKana(AppController c) async {
    for (final batch in c.catalog.batches.where((b) => b.script != 'kanji')) {
      await c.markBatchCompleted(batch);
    }
  }

  test('kanji stay closed until every hiragana and katakana batch is done',
      () async {
    final c = await launch();
    expect(c.kanjiOpen, isFalse);
    expect(c.activeBatch.script, 'hiragana');

    await finishKana(c);
    expect(c.kanjiOpen, isTrue);
    expect(c.activeBatch.id, 'ja:kanji:grade1_01');
    final stage =
        c.studyPath.stages.firstWhere((s) => s.kind == StudyStageKind.kanji);
    expect(stage.available, isTrue);
    expect(stage.total, 80);
  });

  test('a kanji plays its own audio and a kana keeps the kana audio', () async {
    final c = await launch();
    final kanji = c.catalog.items.firstWhere((i) => i.symbol == '山');
    final kana = c.catalog.items.firstWhere((i) => i.symbol == 'あ');
    await c.playItemAudio(kanji);
    await c.playItemAudio(kana);
    expect(audio.played, <String>['ja:kanji:5c71', 'kana:a']);
  });

  test('every kanji ships audio and the app stroke files match the core ones',
      () {
    for (final kanji in testContent().kanji) {
      final slug = kanji.id.split(':').last;
      expect(File('assets/audio/kanji_$slug.mp3').existsSync(), isTrue,
          reason: kanji.symbol);
    }
    final core =
        Directory('../core/assets/kanjivg').listSync().whereType<File>();
    final app = Directory('assets/kanjivg').listSync().whereType<File>();
    expect(app.map((f) => f.uri.pathSegments.last).toSet(),
        core.map((f) => f.uri.pathSegments.last).toSet());
    for (final f in core) {
      final copy = File('assets/kanjivg/${f.uri.pathSegments.last}');
      expect(copy.readAsBytesSync(), f.readAsBytesSync(), reason: f.path);
    }
  });

  testWidgets('the kanji button appears on home once the kana are done',
      (tester) async {
    final c = await launch();
    addTearDown(c.dispose);
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();
    expect(find.text('Kanji'), findsNothing);

    await finishKana(c);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Katakana'), 200,
        scrollable: find
            .descendant(
                of: find.byType(HomeScreen), matching: find.byType(Scrollable))
            .first);
    expect(
        find.widgetWithText(SegmentedButton<String>, 'Kanji'), findsOneWidget);
    await tester.tap(find.text('Kanji'));
    await tester.pumpAndSettle();
    expect(find.text('Kanji, grupo 1'), findsOneWidget);
  });

  for (final width in <double>[360, 412]) {
    testWidgets('every kanji card fits meaning, readings and example at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = await launch();
      addTearDown(c.dispose);
      for (final kanji in c.catalog.items.where((i) => i.script == 'kanji')) {
        final batch = StudyBatch(
          id: kanji.groupId,
          language: 'ja',
          script: 'kanji',
          category: kanji.category,
          order: 1,
          itemIds: <String>[kanji.id],
          titles: const <String, String>{'en': 'Kanji'},
        );
        await tester.pumpWidget(MaterialApp(
          key: ValueKey<String>(kanji.id),
          theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
          home: KanaStudioScreen(controller: c, batch: batch),
        ));
        await tester.pumpAndSettle();
        expect(find.text(kanji.meaningFor('pt-BR')!), findsWidgets,
            reason: kanji.symbol);
        expect(find.textContaining(kanji.example!.kana), findsWidgets,
            reason: kanji.symbol);
        expect(find.text(kanji.mnemonicFor('pt-BR')), findsOneWidget,
            reason: kanji.symbol);
        expect(tester.takeException(), isNull, reason: kanji.symbol);
      }
    });
  }
}
