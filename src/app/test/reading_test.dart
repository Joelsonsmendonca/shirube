import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/lesson_player_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/word_detail_sheet.dart';

import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

class _Voice extends NoopAudioService {
  final calls = <String>[];
  Completer<bool>? pending;
  @override
  Future<bool> narrate(String id) {
    calls.add(id);
    pending = Completer<bool>();
    return pending!.future;
  }

  @override
  Future<void> stopNarration() async {
    pending?.complete(false);
    pending = null;
  }
}

void main() {
  test('saved words use their source story for practice and export', () async {
    final c = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault());
    await c.initialize();
    addTearDown(c.dispose);
    final tale =
        c.content.readings.singleWhere((r) => r.id == 'ja:reading:momotaro');
    final dog = c.content.readingVocab.values
        .singleWhere((v) => v.surface == '犬')
        .toWordEntry();
    await c.saveWord(dog, sourceReadingId: tale.id);
    final line = tale.examples
        .firstWhere((e) => e.tokens.any((t) => t.wordId == dog.id));
    expect(c.progress.savedVocabulary.single.example?.audio, line.audio);
    expect(
        c.progress.exportableWords
            .singleWhere((w) => w.id == dog.id)
            .example
            ?.sentence,
        line.sentence);
  });

  testWidgets(
      'folktales show vocabulary before reading and sourced notes after it',
      (tester) async {
    final c = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault());
    await c.initialize();
    addTearDown(c.dispose);
    final tale = c.content.readings.firstWhere((l) => l.readingLevel == 2);
    await tester.pumpWidget(MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: LessonPlayerScreen(controller: c, lesson: tale)));
    await tester.pumpAndSettle();
    final before = find.text(c.t('reader.before'));
    expect(before, findsOneWidget);
    expect(find.text(c.content.readingVocab[tale.beforeReading.first]!.surface),
        findsWidgets);
    final save = find.text(c.t('words.save_reading')).first;
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(c.savedWords.single.wordId, tale.beforeReading.first);
    expect(find.text(tale.notes.first.bodyFor(c.uiLocale)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explains unfamiliar vocabulary and opens the word detail sheet',
      (tester) async {
    final c = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault());
    await c.initialize();
    addTearDown(c.dispose);
    final tale = c.content.readings
        .singleWhere((story) => story.id == 'ja:reading:ninjin');
    await tester.pumpWidget(MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: LessonPlayerScreen(controller: c, lesson: tale)));
    await tester.pumpAndSettle();

    expect(
      find.text(
          'Bardana é uma raiz comprida e escura, usada como alimento. No Japão, é chamada gobō e aparece em pratos salgados.'),
      findsOneWidget,
    );
    final gobou = find.text('ごぼう').last;
    await tester.ensureVisible(gobou);
    await tester.pumpAndSettle();
    await tester.tap(gobou);
    await tester.pumpAndSettle();
    expect(find.text('[ごぼう] · gobou'), findsOneWidget);
    expect(find.text('reader.word_kanji'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a local bookmark restores the scene without revealing translations',
      (tester) async {
    final content = testContent();
    final c = AppController(
        content: content,
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault());
    await c.initialize();
    addTearDown(c.dispose);
    final original = content.readings.first;
    final lines = original.examples;
    final story = GrammarLesson(
        id: original.id,
        language: original.language,
        kind: LessonKind.reading,
        level: original.level,
        order: original.order,
        titles: original.titles,
        steps: original.steps,
        examples: [...lines, ...lines],
        exercises: original.exercises,
        scenes: [StoryScene(lines: lines), StoryScene(lines: lines)]);
    Future<void> open() async {
      await tester.pumpWidget(MaterialApp(
          theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
          home: LessonPlayerScreen(controller: c, lesson: story)));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tap(find.text(c.t('lesson.show_translation')));
    await tester.pumpAndSettle();
    await tester.drag(
        find.byType(SingleChildScrollView).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(c.sceneFor(story), 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await c.initialize();
    await open();
    expect(c.sceneFor(story), 1);
    expect(find.text(lines.first.translationFor(c.uiLocale)), findsNothing);
    expect(tester.getTopLeft(find.text(c.t('lesson.reading_hint'))).dy,
        lessThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ruby stays aligned, preferences persist and playback follows completion',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final audio = _Voice();
    final c = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: audio,
        reminders: NoopReminderService(),
        vault: MemorySecureVault());
    await c.initialize();
    addTearDown(c.dispose);
    final reading =
        c.content.readings.singleWhere((r) => r.id == 'ja:reading:a_nice_day');
    await tester.pumpWidget(MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: LessonPlayerScreen(controller: c, lesson: reading)));
    await tester.pumpAndSettle();
    final initial = tester.getCenter(find.text('天'));
    expect(tester.getCenter(find.text('てん')).dy, lessThan(initial.dy));
    await tester.tap(find.text('Furigana: todos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sem furigana').last);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('天')), initial);
    expect(
        tester
            .widget<Visibility>(find
                .ancestor(
                    of: find.text('てん'), matching: find.byType(Visibility))
                .first)
            .visible,
        isFalse);
    await tester.tap(find.byTooltip('Aumentar texto'));
    await tester.pumpAndSettle();
    await c.setReaderRomaji(false);
    await c.initialize();
    await tester.pumpAndSettle();
    expect(c.readerSize, 2);
    expect(c.readerRomaji, isFalse);
    expect(c.furigana, FuriganaMode.none);
    expect(find.text('Pronúncia'), findsNothing,
        reason: 'the pronunciation guide follows the romaji preference');
    await tester.tap(find.text('Ouvir tudo'));
    await tester.pumpAndSettle();
    expect(audio.calls, [reading.examples.first.audio]);
    audio.pending!.complete(true);
    await tester.pumpAndSettle();
    expect(audio.calls.last, reading.examples[1].audio);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect(audio.pending, isNull);
    expect(audio.calls, hasLength(2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 412.0, 1200.0]) {
    testWidgets('library opens before hiragana at $width', (tester) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = AppController(
          content: testContent(),
          store: MemoryLocalStore(),
          audio: NoopAudioService(),
          reminders: NoopReminderService(),
          vault: MemorySecureVault());
      await c.initialize();
      addTearDown(c.dispose);
      await tester.pumpWidget(ShirubeApp(controller: c));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.auto_stories_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text(c.t('library.hint')), findsOneWidget);
      expect(find.text('Primeiras histórias'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('reading-library-grid')),
          findsOneWidget);
      final grid = tester.widget<SliverGrid>(find.byType(SliverGrid).first);
      final columns =
          (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
              .crossAxisCount;
      expect(columns, width >= 1200 ? 3 : width >= 400 ? 2 : 1);
      await tester
          .tap(find.text(c.content.readings.first.titleFor(c.uiLocale)));
      await tester.pumpAndSettle();
      expect(find.text(c.t('lesson.reading_hint')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final size in const <Size>[Size(412, 915), Size(1600, 900)]) {
    testWidgets(
        'a reading shows its whole text, then asks about it '
        '(${size.width.toInt()} px)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = DateTime(2026, 12, 5, 10);
      final c = AppController(
        content: testContent(),
        store: MemoryLocalStore(),
        audio: NoopAudioService(),
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: () => now,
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
      expect(reading.readingAgeFor(c.uiLocale), isNull);
      expect(find.text('ぽち'), findsNWidgets(3),
          reason: 'every sentence is on the one screen');
      final translation = reading.examples.first.translationFor('pt-BR');
      expect(find.text(translation), findsNothing,
          reason: 'the learner reads before seeing the translation');
      await tester.tap(find.text('Mostrar tradução'));
      await tester.pumpAndSettle();
      expect(find.text(translation), findsOneWidget);

      final kanaWord = find.text('いぬ').last;
      await tester.ensureVisible(kanaWord);
      await tester.pumpAndSettle();
      await tester.tap(kanaWord);
      await tester.pumpAndSettle();
      expect(find.byType(WordDetailSheet), findsOneWidget,
          reason: 'tapping a word opens its detailed information sheet');

      final save = find.descendant(
        of: find.byType(WordDetailSheet),
        matching: find.text(c.t('words.save_reading')),
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(c.progress.savedVocabulary.single.text, '犬');
      expect(c.progress.savedVocabulary.single.kana, 'いぬ');
      expect(
          find.descendant(
              of: find.byType(WordDetailSheet),
              matching: find.text(c.t('words.saved_reading'))),
          findsOneWidget);
      await tester.tap(find.byTooltip(c.t('lesson.exit')).last);
      await tester.pumpAndSettle();
      TextStyle? wordStyle() => tester.widget<Text>(find.text('いぬ').last).style;
      expect(wordStyle()?.decorationStyle, TextDecorationStyle.dotted);
      final saved = c.progress.savedVocabulary.single;
      await c.recordWordAnswer(saved, correct: false);
      await tester.pumpAndSettle();
      expect(wordStyle()?.decorationStyle, TextDecorationStyle.solid);
      now = now.add(const Duration(minutes: 1));
      await c.recordWordAnswer(saved, correct: true);
      await tester.pumpAndSettle();
      expect(wordStyle()?.decorationStyle, TextDecorationStyle.dotted);
      await c.removeSavedWord(saved.id);
      await tester.pumpAndSettle();
      expect(wordStyle()?.decoration, isNot(TextDecoration.underline));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Complete com o que o texto diz.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
