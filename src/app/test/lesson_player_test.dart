import 'dart:convert';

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

import 'support/real_fonts.dart';
import 'support/test_content.dart';

Map<String, String> _loc(String pt) =>
    <String, String>{'en': pt, 'pt-BR': pt, 'es': pt};

final GrammarLesson _lesson =
    StudyContentCodec.parseGrammarLesson(jsonEncode(<String, Object?>{
  'schemaVersion': 2,
  'lesson': <String, Object?>{
    'id': 'ja:grammar:t',
    'language': 'ja',
    'kind': 'grammar',
    'level': 'pre-n5',
    'order': 1,
    'titles': _loc('Frase básica'),
    'steps': <Object?>[
      <String, Object?>{
        'body': _loc('は marca o assunto da frase.'),
        'pattern': 'A は B です',
      },
    ],
    'examples': <Object?>[
      <String, Object?>{
        'sentence': 'わたし は がくせい です。',
        'audio': 't_1',
        'tokens': <Object?>[
          <String, Object?>{
            'surface': 'わたし',
            'reading': 'watashi',
            'gloss': _loc('eu'),
          },
          <String, Object?>{'surface': 'は', 'gloss': _loc('marca o assunto')},
        ],
        'translations': _loc('Eu sou estudante.'),
      },
    ],
    'exercises': <Object?>[
      <String, Object?>{
        'type': 'choose',
        'srsItemId': 'ja:grammar:t:drill_1',
        'prompt': _loc('Escolha a partícula.'),
        'sentence': 'わたし ＿ がくせい です。',
        'options': <String>['は', 'を'],
        'answer': 'は',
        'why': _loc('は marca de quem se fala.'),
      },
      <String, Object?>{
        'type': 'build',
        'srsItemId': 'ja:grammar:t:build_1',
        'prompt': _loc('Eu sou estudante.'),
        'blocks': <String>['わたし', 'は', 'がくせい', 'です'],
        'extra': <String>[],
      },
    ],
  },
}));

class _Audio extends NoopAudioService {
  final played = <String>[];
  @override
  Future<bool> playSentence(String audioId) async {
    played.add(audioId);
    return true;
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final size in <Size>[const Size(900, 700), const Size(360, 740)]) {
    testWidgets(
        'teaches, lets a word be tapped, and asks a miss again (${size.width.toInt()} px)',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final audio = _Audio();
      final store = MemoryLocalStore();
      final c = AppController(
        content: testContent(),
        store: store,
        audio: audio,
        reminders: NoopReminderService(),
        vault: MemorySecureVault(),
        clock: () => DateTime(2026, 12, 5, 10),
      );
      await c.initialize();
      addTearDown(c.dispose);
      await tester.pumpWidget(MaterialApp(
        theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
        home: LessonPlayerScreen(controller: c, lesson: _lesson),
      ));
      await tester.pumpAndSettle();

      expect(find.text('A は B です'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(
          find.text('Toque numa palavra para ver a leitura e o significado.'),
          findsOneWidget);
      // Example screen auto-plays sentence audio on arrival.
      expect(audio.played, <String>['t_1']);
      await tester.tap(find.text('わたし'));
      await tester.pumpAndSettle();
      expect(find.text('わたし (watashi): eu'), findsOneWidget);
      await tester.tap(find.text('Ouvir'));
      await tester.pumpAndSettle();
      expect(audio.played, <String>['t_1', 't_1']);

      // Can step back to the explanation and return forward.
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(find.text('A は B です'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Can open the quick explanation review sheet during an exercise.
      expect(find.byTooltip('Rever explicação'), findsOneWidget);
      await tester.tap(find.byTooltip('Rever explicação'));
      await tester.pumpAndSettle();
      expect(find.text('A は B です'), findsOneWidget);
      await tester.tap(find.byTooltip('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Continuar'), findsNothing);
      await tester.tap(find.text('を'));
      await tester.pumpAndSettle();
      // Selecting an option lets the learner revise before confirming.
      expect(find.text('Resposta certa: は'), findsNothing);
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();
      expect(find.text('Resposta certa: は'), findsOneWidget);
      expect(find.text('は marca de quem se fala.'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      for (final block in <String>['わたし', 'は', 'がくせい', 'です']) {
        await tester.tap(find.text(block).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();
      expect(find.text('Certo!'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('De novo, com calma'), findsOneWidget);
      await tester.tap(find.text('は'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conferir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Aula concluída'), findsOneWidget);
      expect(find.text('1 de 2 certas de primeira.'), findsOneWidget);
      final reviews = (await store.loadState()).reviews;
      expect(
          GrammarProgress.compute(
            lessons: <GrammarLesson>[_lesson],
            coverage: KanaCoverage(const <String>[]),
            knownSymbols: const <String>{},
            reviews: reviews,
          ).single.completed,
          isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
