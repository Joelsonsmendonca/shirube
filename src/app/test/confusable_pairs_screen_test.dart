import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/widgets/mnemonic_visual_overlay.dart';

import 'support/confusable_harness.dart';

void main() {
  testWidgets('empty state names the script and offers every pair',
      (tester) async {
    final c = await confusableController(RecordingAudio(), studyAAndO: false);
    await openConfusable(tester, c);

    expect(find.text('Treino de pares confusos'), findsOneWidget);
    expect(find.text('Poucos pares estudados ainda'), findsOneWidget);
    expect(
      find.text(
        'Avance mais um pouco na trilha ou toque abaixo para treinar todos '
        'os pares de ${c.t('home.hiragana')}.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.compare_arrows_rounded), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(FilledButton),
            matching: find.text('Incluir todos')),
        findsOneWidget);
    expect(find.textContaining('Ouça e toque'), findsNothing);
  });

  testWidgets('the empty state names katakana when that script is chosen',
      (tester) async {
    final c = await confusableController(RecordingAudio(), studyAAndO: false);
    await openConfusable(tester, c, script: 'katakana');

    expect(
      find.text(
        'Avance mais um pouco na trilha ou toque abaixo para treinar todos '
        'os pares de ${c.t('home.katakana')}.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the empty-state button starts a round with all pairs',
      (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio, studyAAndO: false);
    await openConfusable(tester, c);
    expect(audio.readings, isEmpty);

    await tester.tap(find.descendant(
        of: find.byType(FilledButton), matching: find.text('Incluir todos')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ouça e toque no caractere'), findsOneWidget);
    expect(find.text('Treino de pares confusos (1/10)'), findsOneWidget);
    expect(audio.readings, hasLength(1));
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
    expect(chips.map((chip) => chip.selected), <bool>[false, true]);
  });

  testWidgets('question view shows hint, prompt, replay and unanswered tiles',
      (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);

    expect(find.text('Treino de pares confusos (1/2)'), findsOneWidget);
    expect(find.text('あ · お'), findsOneWidget);
    final reading = promptReading(tester);
    expect(<String>['a', 'o'], contains(reading));
    expect(audio.readings, <String>[reading]);
    expect(find.text('Ouvir de novo'), findsOneWidget);
    expect(find.text('Avançar'), findsNothing);
    expect(find.byType(MnemonicVisualOverlay), findsNothing);
    expect(find.text('a'), findsNothing);
    final palette = screenPalette(tester);
    for (final symbol in <String>['あ', 'お']) {
      expect(tileBorder(tester, symbol), palette.hairline);
      expect(tileBorderWidth(tester, symbol), 1);
    }
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
    expect(chips.map((chip) => chip.selected), <bool>[true, false]);
    expect(
      tester
          .widget<SegmentedButton<String>>(
            find.byType(SegmentedButton<String>),
          )
          .selected,
      <String>{'hiragana'},
    );
  });

  testWidgets('replay button plays the target reading again', (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);
    final reading = promptReading(tester);

    await tester.tap(find.text('Ouvir de novo'));
    await tester.pump();

    expect(audio.readings, <String>[reading, reading]);
  });

  testWidgets('a correct pick marks the target, praises and shows mnemonic',
      (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);
    final reading = promptReading(tester);
    final target = itemByReading(c, reading);
    final other = itemByReading(c, reading == 'a' ? 'o' : 'a');

    await answerWith(tester, target);

    final palette = screenPalette(tester);
    expect(tileBorder(tester, target.symbol), palette.strokeOverlayMatch);
    expect(tileBorderWidth(tester, target.symbol), 2);
    expect(tileBorder(tester, other.symbol), palette.hairline);
    expect(tileBorderWidth(tester, other.symbol), 1);
    expect(find.byType(MnemonicVisualOverlay), findsOneWidget);
    expect(find.text(target.reading), findsOneWidget);
    expect(find.text(other.reading), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(target.reading)).style!.color,
      palette.strokeOverlayMatch,
    );
    expect(
      tester.widget<Text>(find.text(other.reading)).style!.color,
      palette.inkSecondary,
    );
    final praise = tester.widget<Text>(find.text('Acertou em cheio!'));
    expect(praise.style!.color, palette.strokeOverlayMatch);
    expect(find.text(c.mnemonicForItem(target)), findsOneWidget);
    expect(find.text('Avançar'), findsOneWidget);
    expect(audio.readings, <String>[reading, reading]);
  });

  testWidgets('a wrong pick marks both tiles and names the right answer',
      (tester) async {
    final c = await confusableController(RecordingAudio());
    await openConfusable(tester, c);
    final reading = promptReading(tester);
    final target = itemByReading(c, reading);
    final wrong = itemByReading(c, reading == 'a' ? 'o' : 'a');

    await answerWith(tester, wrong);

    final palette = screenPalette(tester);
    expect(tileBorder(tester, target.symbol), palette.strokeOverlayMatch);
    expect(tileBorderWidth(tester, target.symbol), 2);
    expect(tileBorder(tester, wrong.symbol), palette.hankoSeal);
    expect(tileBorderWidth(tester, wrong.symbol), 2);
    expect(find.byType(MnemonicVisualOverlay), findsOneWidget);
    final message = tester.widget<Text>(find.text(
      'Esse é ${wrong.symbol} (${wrong.reading}). '
      'O alvo era ${target.symbol} (${target.reading})',
    ));
    expect(message.style!.color, palette.hankoSeal);
    expect(find.text('Acertou em cheio!'), findsNothing);
    expect(find.text(c.mnemonicForItem(target)), findsOneWidget);
  });

  testWidgets('a second tap after answering changes nothing', (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);
    final reading = promptReading(tester);
    final target = itemByReading(c, reading);
    final wrong = itemByReading(c, reading == 'a' ? 'o' : 'a');
    await answerWith(tester, target);

    await tester.tap(find.text(wrong.symbol));
    await tester.pumpAndSettle();

    expect(find.text('Acertou em cheio!'), findsOneWidget);
    expect(tileBorder(tester, wrong.symbol), screenPalette(tester).hairline);
    expect(audio.readings, hasLength(2));
  });

  testWidgets('next advances to question 2 with a fresh unanswered view',
      (tester) async {
    final audio = RecordingAudio();
    final c = await confusableController(audio);
    await openConfusable(tester, c);
    final first = promptReading(tester);
    await answerWith(tester, itemByReading(c, first));

    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();

    expect(find.text('Treino de pares confusos (2/2)'), findsOneWidget);
    expect(find.text('Acertou em cheio!'), findsNothing);
    expect(find.text('Avançar'), findsNothing);
    expect(find.byType(MnemonicVisualOverlay), findsNothing);
    expect(audio.readings, hasLength(3));
    expect(audio.readings.last, promptReading(tester));
    expect(tileBorder(tester, 'あ'), screenPalette(tester).hairline);
  });
}
