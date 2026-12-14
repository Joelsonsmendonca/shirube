import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/confusable_pairs_screen.dart';

import 'support/confusable_harness.dart';

void main() {
  testWidgets('summary shows the score, the icon and both actions',
      (tester) async {
    final c = await confusableController(RecordingAudio());
    await openConfusable(tester, c);
    await answerWith(tester, itemByReading(c, promptReading(tester)));
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();
    final second = promptReading(tester);
    await answerWith(tester, itemByReading(c, second == 'a' ? 'o' : 'a'));
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();

    expect(find.text('Rodada concluída: 1/2 acertos'), findsOneWidget);
    expect(find.text('Treino de pares confusos'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
    expect(find.text('Nova rodada'), findsOneWidget);
    expect(find.text('Estudar'), findsOneWidget);
    expect(find.byType(SegmentedButton<String>), findsNothing);
    expect(find.textContaining('Ouça e toque'), findsNothing);
  });

  testWidgets('summary counts a perfect round as 2/2', (tester) async {
    final c = await confusableController(RecordingAudio());
    await openConfusable(tester, c);
    for (var i = 0; i < 2; i++) {
      await answerWith(tester, itemByReading(c, promptReading(tester)));
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Rodada concluída: 2/2 acertos'), findsOneWidget);
  });

  testWidgets('new round resets the score, index and audio', (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);
    for (var i = 0; i < 2; i++) {
      await answerWith(tester, itemByReading(c, promptReading(tester)));
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
    }
    final before = audio.readings.length;

    await tester.tap(find.text('Nova rodada'));
    await tester.pumpAndSettle();

    expect(find.text('Treino de pares confusos (1/2)'), findsOneWidget);
    expect(find.text('Rodada concluída: 2/2 acertos'), findsNothing);
    expect(find.text('Acertou em cheio!'), findsNothing);
    expect(audio.readings, hasLength(before + 1));
    await answerWith(tester, itemByReading(c, promptReading(tester)));
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();
    await answerWith(tester, itemByReading(c, promptReading(tester)));
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();
    expect(find.text('Rodada concluída: 2/2 acertos'), findsOneWidget);
  });

  testWidgets('the summary home button leaves the screen', (tester) async {
    final c = await confusableController(RecordingAudio());
    await openConfusable(tester, c);
    for (var i = 0; i < 2; i++) {
      await answerWith(tester, itemByReading(c, promptReading(tester)));
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Estudar'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfusablePairsScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('switching to katakana restarts the round in that script',
      (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);
    await answerWith(tester, itemByReading(c, promptReading(tester)));

    await tester.tap(find.text(c.t('home.katakana')));
    await tester.pumpAndSettle();

    expect(find.text('Poucos pares estudados ainda'), findsOneWidget);
    expect(
      tester
          .widget<SegmentedButton<String>>(
            find.byType(SegmentedButton<String>),
          )
          .selected,
      <String>{'katakana'},
    );
    expect(
      find.textContaining('os pares de ${c.t('home.katakana')}.'),
      findsOneWidget,
    );

    await tester.tap(find.text(c.t('home.hiragana')));
    await tester.pumpAndSettle();

    expect(find.text('Treino de pares confusos (1/2)'), findsOneWidget);
    expect(find.text('Acertou em cheio!'), findsNothing);
  });

  testWidgets('include all widens the round and studied only narrows it back',
      (tester) async {
    final c = await confusableController(RecordingAudio());
    await openConfusable(tester, c);
    expect(find.text('Treino de pares confusos (1/2)'), findsOneWidget);

    await tester.tap(find.text('Incluir todos'));
    await tester.pumpAndSettle();
    expect(find.text('Treino de pares confusos (1/10)'), findsOneWidget);

    await tester.tap(find.text('Só estudados'));
    await tester.pumpAndSettle();
    expect(find.text('Treino de pares confusos (1/2)'), findsOneWidget);
  });

  testWidgets('katakana opens directly with every pair when included',
      (tester) async {
    final c = await confusableController(RecordingAudio(), studyAAndO: false);
    await openConfusable(tester, c, script: 'katakana');

    await tester.tap(find.text('Incluir todos').last);
    await tester.pumpAndSettle();

    expect(find.text('Treino de pares confusos (1/10)'), findsOneWidget);
    expect(
      tester
          .widget<SegmentedButton<String>>(
            find.byType(SegmentedButton<String>),
          )
          .selected,
      <String>{'katakana'},
    );
  });
}
