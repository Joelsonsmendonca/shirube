import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/exercise_feedback.dart';
import 'package:shirube_app/src/widgets/exercise_view.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/real_fonts.dart';
import 'support/test_content.dart';

Map<String, String> _loc(String pt, [String? en]) =>
    <String, String>{'pt-BR': pt, 'en': en ?? pt, 'es': pt};

const ChooseExercise _choose = ChooseExercise(
  srsItemId: 'ja:grammar:t:choose',
  prompt: <String, String>{'pt-BR': 'Escolha a partícula.', 'en': 'Pick it.'},
  sentence: 'わたし ＿ がくせい です。',
  audio: 'choose_audio',
  options: <String>['は', 'を'],
  answer: 'は',
  why: <String, String>{'pt-BR': 'は marca o assunto.', 'en': 'Topic.'},
);

final MeaningExercise _meaning = MeaningExercise(
  srsItemId: 'ja:grammar:t:meaning',
  prompt: _loc('Escolha o significado.'),
  sentence: 'わたし は がくせい です。',
  audio: 'meaning_audio',
  options: <Map<String, String>>[
    _loc('Eu sou professor.', 'I am a teacher.'),
    _loc('Eu sou estudante.', 'I am a student.'),
  ],
  answer: 1,
);

final BuildExercise _build = BuildExercise(
  srsItemId: 'ja:grammar:t:build',
  prompt: _loc('Monte a frase.'),
  blocks: const <String>['わたし', 'は', 'がくせい'],
  extra: const <String>['を'],
  why: _loc('A ordem é assunto, は, nome.'),
);

class _Audio extends NoopAudioService {
  final sentences = <String>[];
  @override
  Future<bool> playSentence(String audioId) async {
    sentences.add(audioId);
    return true;
  }
}

Future<AppController> _controller(AudioService audio) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: audio,
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    clock: () => DateTime(2026, 12, 14, 10),
  );
  await c.initialize();
  addTearDown(c.dispose);
  return c;
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ));
  await tester.pumpAndSettle();
}

ExerciseView _view(
  AppController c,
  LessonExercise e, {
  bool? answered,
  ValueChanged<bool>? onAnswer,
  String? prompt,
  VoidCallback? onListen,
  bool hideSentence = false,
}) =>
    ExerciseView(
      key: const ValueKey<String>('exercise'),
      controller: c,
      exercise: e,
      answered: answered,
      onAnswer: onAnswer ?? (_) {},
      prompt: prompt,
      onListen: onListen,
      hideSentence: hideSentence,
    );

FilledButton _check(WidgetTester tester) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Conferir'));

OutlinedButton _optionButton(WidgetTester tester, String label) =>
    tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label));

double _borderWidth(WidgetTester tester, String label) =>
    _optionButton(tester, label).style!.side!.resolve(<WidgetState>{})!.width;

Color _borderColor(WidgetTester tester, String label) =>
    _optionButton(tester, label).style!.side!.resolve(<WidgetState>{})!.color;

void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  group('ChooseExercise', () {
    testWidgets('shows the prompt, the sentence, the listen button and options',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _choose));

      expect(find.text('Escolha a partícula.'), findsOneWidget);
      expect(find.text('わたし ＿ がくせい です。'), findsOneWidget);
      expect(find.text('Ouvir'), findsOneWidget);
      expect(find.text('は'), findsOneWidget);
      expect(find.text('を'), findsOneWidget);
    });

    testWidgets('a prompt override replaces the exercise prompt',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _choose, prompt: 'Outra pergunta'));

      expect(find.text('Outra pergunta'), findsOneWidget);
      expect(find.text('Escolha a partícula.'), findsNothing);
    });

    testWidgets('hideSentence hides the sentence until answered',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _choose, hideSentence: true));
      expect(find.text('わたし ＿ がくせい です。'), findsNothing);
      expect(find.text('Ouvir'), findsOneWidget);

      await _pump(
          tester, _view(c, _choose, hideSentence: true, answered: true));
      expect(find.text('わたし ＿ がくせい です。'), findsOneWidget);
    });

    testWidgets('without audio there is no listen button', (tester) async {
      final c = await _controller(NoopAudioService());
      const silent = ChooseExercise(
        srsItemId: 'ja:grammar:t:silent',
        prompt: <String, String>{'pt-BR': 'Escolha.'},
        options: <String>['は', 'を'],
        answer: 'は',
      );
      await _pump(tester, _view(c, silent));

      expect(find.text('Ouvir'), findsNothing);
      expect(find.byType(Text).evaluate().map((e) => (e.widget as Text).data),
          isNot(contains('わたし ＿ がくせい です。')));
    });

    testWidgets('listen plays the exercise audio', (tester) async {
      final audio = _Audio();
      final c = await _controller(audio);
      await _pump(tester, _view(c, _choose));

      await tester.tap(find.text('Ouvir'));
      await tester.pumpAndSettle();

      expect(audio.sentences, <String>['choose_audio']);
    });

    testWidgets('onListen replaces playing the audio and shows the button',
        (tester) async {
      final audio = _Audio();
      final c = await _controller(audio);
      var listened = 0;
      const silent = ChooseExercise(
        srsItemId: 'ja:grammar:t:silent',
        prompt: <String, String>{'pt-BR': 'Escolha.'},
        options: <String>['は', 'を'],
        answer: 'は',
      );
      await _pump(tester, _view(c, silent, onListen: () => listened++));
      await tester.tap(find.text('Ouvir'));
      await tester.pumpAndSettle();
      expect(listened, 1);

      await _pump(tester, _view(c, _choose, onListen: () => listened++));
      await tester.tap(find.text('Ouvir'));
      await tester.pumpAndSettle();
      expect(listened, 2);
      expect(audio.sentences, isEmpty);
    });

    testWidgets('check stays disabled until an option is picked',
        (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _choose, onAnswer: answers.add));

      expect(_check(tester).onPressed, isNull);
      expect(_borderWidth(tester, 'は'), 1);

      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();

      expect(_check(tester).onPressed, isNotNull);
      expect(_borderWidth(tester, 'は'), 2);
      expect(_borderWidth(tester, 'を'), 1);
      expect(answers, isEmpty);
    });

    testWidgets('picking another option moves the selection', (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _choose));

      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('を'));
      await tester.pumpAndSettle();

      expect(_borderWidth(tester, 'は'), 1);
      expect(_borderWidth(tester, 'を'), 2);
    });

    testWidgets('the right option reports true', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _choose, onAnswer: answers.add));

      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[true]);
    });

    testWidgets('a wrong option reports false', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _choose, onAnswer: answers.add));

      await tester.tap(find.text('を'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[false]);
    });

    testWidgets('after a right answer the answer is green and controls go',
        (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _choose, onAnswer: answers.add));
      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();
      final palette = Theme.of(tester.element(find.byType(ExerciseView)))
          .extension<ShirubePalette>()!;

      await _pump(
          tester, _view(c, _choose, answered: true, onAnswer: answers.add));

      expect(find.text('Conferir'), findsNothing);
      expect(_borderColor(tester, 'は'), palette.strokeOverlayMatch);
      expect(_borderWidth(tester, 'は'), 2);
      expect(_borderColor(tester, 'を'), palette.hairline);
      expect(_borderWidth(tester, 'を'), 1);
      expect(_optionButton(tester, 'は').onPressed, isNull);
      expect(_optionButton(tester, 'を').onPressed, isNull);
    });

    testWidgets('after a wrong answer the pick is red and the answer green',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _choose));
      await tester.tap(find.text('を'));
      await tester.pumpAndSettle();
      final palette = Theme.of(tester.element(find.byType(ExerciseView)))
          .extension<ShirubePalette>()!;

      await _pump(tester, _view(c, _choose, answered: false));

      expect(_borderColor(tester, 'は'), palette.strokeOverlayMatch);
      expect(_borderColor(tester, 'を'), palette.hankoSeal);
      expect(find.text('Conferir'), findsNothing);
    });

    testWidgets('answered options ignore taps', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(
          tester, _view(c, _choose, answered: true, onAnswer: answers.add));

      await tester.tap(find.text('を'));
      await tester.pumpAndSettle();

      expect(answers, isEmpty);
      expect(
          _borderColor(tester, 'を'),
          isNot(Theme.of(tester.element(find.byType(ExerciseView)))
              .extension<ShirubePalette>()!
              .hankoSeal));
    });
  });

  group('MeaningExercise', () {
    testWidgets('shows the sentence, listen and options in the UI locale',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _meaning));

      expect(find.text('わたし は がくせい です。'), findsOneWidget);
      expect(find.text('Ouvir'), findsOneWidget);
      expect(find.text('Eu sou professor.'), findsOneWidget);
      expect(find.text('Eu sou estudante.'), findsOneWidget);

      await c.setLocale('en');
      await _pump(tester, _view(c, _meaning));

      expect(find.text('I am a teacher.'), findsOneWidget);
      expect(find.text('I am a student.'), findsOneWidget);
    });

    testWidgets('hideSentence hides the sentence until answered',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _meaning, hideSentence: true));
      expect(find.text('わたし は がくせい です。'), findsNothing);

      await _pump(
          tester, _view(c, _meaning, hideSentence: true, answered: false));
      expect(find.text('わたし は がくせい です。'), findsOneWidget);
    });

    testWidgets('listen plays the exercise audio', (tester) async {
      final audio = _Audio();
      final c = await _controller(audio);
      await _pump(tester, _view(c, _meaning));

      await tester.tap(find.text('Ouvir'));
      await tester.pumpAndSettle();

      expect(audio.sentences, <String>['meaning_audio']);
    });

    testWidgets('check is disabled until an option is picked', (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _meaning));
      expect(_check(tester).onPressed, isNull);

      await tester.tap(find.text('Eu sou professor.'));
      await tester.pumpAndSettle();

      expect(_check(tester).onPressed, isNotNull);
      expect(_borderWidth(tester, 'Eu sou professor.'), 2);
      expect(_borderWidth(tester, 'Eu sou estudante.'), 1);
    });

    testWidgets('the right option reports true', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _meaning, onAnswer: answers.add));

      await tester.tap(find.text('Eu sou estudante.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[true]);
    });

    testWidgets('a wrong option reports false', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _meaning, onAnswer: answers.add));

      await tester.tap(find.text('Eu sou professor.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[false]);
    });

    testWidgets('answered wrong highlights the pick and the right option',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _meaning));
      await tester.tap(find.text('Eu sou professor.'));
      await tester.pumpAndSettle();
      final palette = Theme.of(tester.element(find.byType(ExerciseView)))
          .extension<ShirubePalette>()!;

      await _pump(tester, _view(c, _meaning, answered: false));

      expect(_borderColor(tester, 'Eu sou estudante.'),
          palette.strokeOverlayMatch);
      expect(_borderColor(tester, 'Eu sou professor.'), palette.hankoSeal);
      expect(find.text('Conferir'), findsNothing);
      expect(_optionButton(tester, 'Eu sou professor.').onPressed, isNull);
    });

    testWidgets('answered right highlights only the right option',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _meaning));
      await tester.tap(find.text('Eu sou estudante.'));
      await tester.pumpAndSettle();
      final palette = Theme.of(tester.element(find.byType(ExerciseView)))
          .extension<ShirubePalette>()!;

      await _pump(tester, _view(c, _meaning, answered: true));

      expect(_borderColor(tester, 'Eu sou estudante.'),
          palette.strokeOverlayMatch);
      expect(_borderColor(tester, 'Eu sou professor.'), palette.hairline);
    });
  });

  group('BuildExercise', () {
    Finder tile(String t) => find.widgetWithText(ActionChip, t);

    testWidgets('shows the prompt, no sentence, no listen, all tiles',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _build));

      expect(find.text('Monte a frase.'), findsOneWidget);
      expect(find.text('Ouvir'), findsNothing);
      for (final t in <String>['わたし', 'は', 'がくせい', 'を']) {
        expect(tile(t), findsOneWidget);
      }
      expect(find.text('Limpar'), findsOneWidget);
      expect(_check(tester).onPressed, isNull);
      expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Limpar'))
              .onPressed,
          isNull);
    });

    testWidgets('the tile order is stable for a seed and changes with it',
        (tester) async {
      final c = await _controller(NoopAudioService());
      List<String> order() => <String>[
            for (final chip
                in tester.widgetList<ActionChip>(find.byType(ActionChip)))
              ((chip.label as Text).data)!,
          ];
      await _pump(tester, _view(c, _build));
      final first = order();
      await _pump(tester, _view(c, _build));
      expect(order(), first);

      final orders = <String>{first.join()};
      for (var seed = 1; seed < 12; seed++) {
        await _pump(
            tester,
            ExerciseView(
              key: ValueKey<int>(seed),
              controller: c,
              exercise: _build,
              answered: null,
              onAnswer: (_) {},
              seed: seed,
            ));
        orders.add(order().join());
      }
      expect(orders.length, greaterThan(1));
    });

    testWidgets('tapping a tile moves it to the answer row and back',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _build));
      expect(tile('は'), findsOneWidget);

      await tester.tap(tile('は'));
      await tester.pumpAndSettle();

      expect(tile('は'), findsOneWidget);
      final inAnswer = find.descendant(
          of: find.byType(Container).first, matching: tile('は'));
      expect(inAnswer, findsOneWidget);
      expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Limpar'))
              .onPressed,
          isNotNull);

      await tester.tap(tile('は'));
      await tester.pumpAndSettle();

      expect(
          find.descendant(
              of: find.byType(Container).first, matching: tile('は')),
          findsNothing);
      expect(tile('は'), findsOneWidget);
      expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Limpar'))
              .onPressed,
          isNull);
    });

    testWidgets('check needs as many tiles as the answer has blocks',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _build));

      await tester.tap(tile('わたし'));
      await tester.tap(tile('は'));
      await tester.pumpAndSettle();
      expect(_check(tester).onPressed, isNull);

      await tester.tap(tile('がくせい'));
      await tester.pumpAndSettle();
      expect(_check(tester).onPressed, isNotNull);
    });

    testWidgets('the blocks in order report true', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _build, onAnswer: answers.add));

      for (final t in <String>['わたし', 'は', 'がくせい']) {
        await tester.tap(tile(t));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[true]);
    });

    testWidgets('the wrong order reports false', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _build, onAnswer: answers.add));

      for (final t in <String>['は', 'わたし', 'がくせい']) {
        await tester.tap(tile(t));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[false]);
    });

    testWidgets('a decoy tile in the answer reports false', (tester) async {
      final c = await _controller(NoopAudioService());
      final answers = <bool>[];
      await _pump(tester, _view(c, _build, onAnswer: answers.add));

      for (final t in <String>['わたし', 'は', 'を']) {
        await tester.tap(tile(t));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();

      expect(answers, <bool>[false]);
    });

    testWidgets('clear returns every tile', (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _build));
      await tester.tap(tile('わたし'));
      await tester.tap(tile('は'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Limpar'));
      await tester.pumpAndSettle();

      expect(
          find.descendant(
              of: find.byType(Container).first,
              matching: find.byType(ActionChip)),
          findsNothing);
      expect(find.byType(ActionChip), findsNWidgets(4));
      expect(_check(tester).onPressed, isNull);
    });

    testWidgets('once answered the tiles are locked and controls are gone',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await _pump(tester, _view(c, _build));
      await tester.tap(tile('わたし'));
      await tester.pumpAndSettle();

      await _pump(tester, _view(c, _build, answered: false));

      expect(find.text('Conferir'), findsNothing);
      expect(find.text('Limpar'), findsNothing);
      for (final chip
          in tester.widgetList<ActionChip>(find.byType(ActionChip))) {
        expect(chip.onPressed, isNull);
      }
    });
  });

  group('ExerciseFeedback', () {
    Future<void> pumpFeedback(
      WidgetTester tester,
      AppController c,
      LessonExercise e, {
      required bool answered,
      VoidCallback? onNext,
      String? answerText,
      String? why,
    }) =>
        _pump(
            tester,
            ExerciseFeedback(
              controller: c,
              exercise: e,
              answered: answered,
              onNext: onNext ?? () {},
              answerText: answerText,
              why: why,
            ));

    testWidgets('a right answer says so and shows no answer or explanation',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await pumpFeedback(tester, c, _choose, answered: true);

      expect(find.text('Certo!'), findsOneWidget);
      expect(find.textContaining('Resposta certa'), findsNothing);
      expect(find.text('は marca o assunto.'), findsNothing);
      expect(find.text('Continuar'), findsOneWidget);
    });

    testWidgets('a miss on a choose shows the right option and why',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await pumpFeedback(tester, c, _choose, answered: false);

      expect(find.text('Resposta certa: は'), findsOneWidget);
      expect(find.text('は marca o assunto.'), findsOneWidget);
      expect(find.text('Certo!'), findsNothing);
    });

    testWidgets('the explanation follows the UI locale', (tester) async {
      final c = await _controller(NoopAudioService());
      await c.setLocale('en');
      await pumpFeedback(tester, c, _choose, answered: false);

      expect(find.text('Topic.'), findsOneWidget);
    });

    testWidgets('a miss without an explanation shows only the answer',
        (tester) async {
      final c = await _controller(NoopAudioService());
      await pumpFeedback(tester, c, _meaning, answered: false);

      expect(find.text('Resposta certa: Eu sou estudante.'), findsOneWidget);
      expect(find.byType(Text), findsNWidgets(2));
    });

    testWidgets('a meaning answer is shown in the UI locale', (tester) async {
      final c = await _controller(NoopAudioService());
      await c.setLocale('en');
      await pumpFeedback(tester, c, _meaning, answered: false);

      expect(find.text('Right answer: I am a student.'), findsOneWidget);
    });

    testWidgets('a build answer joins the blocks with spaces', (tester) async {
      final c = await _controller(NoopAudioService());
      await pumpFeedback(tester, c, _build, answered: false);

      expect(find.text('Resposta certa: わたし は がくせい'), findsOneWidget);
      expect(find.text('A ordem é assunto, は, nome.'), findsOneWidget);
    });

    testWidgets('answerText and why override the defaults', (tester) async {
      final c = await _controller(NoopAudioService());
      await pumpFeedback(tester, c, _choose,
          answered: false, answerText: 'outra', why: 'porque sim');

      expect(find.text('Resposta certa: outra'), findsOneWidget);
      expect(find.text('porque sim'), findsOneWidget);
      expect(find.text('Resposta certa: は'), findsNothing);
      expect(find.text('は marca o assunto.'), findsNothing);
    });

    testWidgets('why is ignored after a right answer', (tester) async {
      final c = await _controller(NoopAudioService());
      await pumpFeedback(tester, c, _choose, answered: true, why: 'porque sim');

      expect(find.text('porque sim'), findsNothing);
    });

    testWidgets('continue calls onNext in both states', (tester) async {
      final c = await _controller(NoopAudioService());
      var next = 0;
      await pumpFeedback(tester, c, _choose,
          answered: true, onNext: () => next++);
      await tester.tap(find.text('Continuar'));
      expect(next, 1);

      await pumpFeedback(tester, c, _choose,
          answered: false, onNext: () => next++);
      await tester.tap(find.text('Continuar'));
      expect(next, 2);
    });
  });
}
