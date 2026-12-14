import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/placement_harness.dart';

FilledButton _button(WidgetTester tester, String label) => tester.widget(
      find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
    );

void main() {
  testWidgets('all ten questions: five audio, five visual, each well formed',
      (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();

    var audio = 0;
    var visual = 0;
    for (var i = 1; i <= 10; i++) {
      expect(find.text('Questão $i de 10'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        closeTo(i / 10, 1e-9),
      );
      expect(optionTiles, findsNWidgets(4));
      final target = currentTarget(tester, h, 'hiragana');
      expect(optionFor(h, target), findsOneWidget);

      if (isAudioQuestion(h)) {
        audio++;
        expect(find.text('Qual é o som deste kana?'), findsNothing);
        expect(find.text('Ouvir de novo'), findsOneWidget);
        expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
        expect(target.symbol.runes, hasLength(1));
        expect(find.text(target.symbol), findsOneWidget);
        final before = h.audio.readings.length;
        await tester.tap(find.text('Ouvir de novo'));
        await tester.pump();
        expect(h.audio.readings.length, before + 1);
        expect(h.audio.readings.last, target.reading);
      } else {
        visual++;
        expect(find.text('Qual é o som deste kana?'), findsOneWidget);
        expect(find.text('Ouça e toque no kana certo.'), findsNothing);
        expect(find.text('Ouvir de novo'), findsNothing);
        expect(find.text(target.symbol), findsOneWidget);
      }
      await answerCurrent(tester, h, 'hiragana', right: true);
    }
    expect(audio, 5);
    expect(visual, 5);
  });

  testWidgets('an audio question plays its sound on arrival, a visual one not',
      (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'katakana');
    final beforeStart = h.audio.readings.length;
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();

    var heard = beforeStart;
    for (var i = 0; i < 10; i++) {
      final arrived = h.audio.readings.length - heard;
      expect(arrived, isAudioQuestion(h) ? 1 : 0, reason: 'question ${i + 1}');
      final target = currentTarget(tester, h, 'katakana');
      await tester.tap(optionFor(h, target));
      await tester.pump();
      final beforeCheck = h.audio.readings.length;
      await tapCheck(tester, h);
      // Checking plays the answer for both kinds of question.
      expect(h.audio.readings.length, beforeCheck + 1);
      expect(h.audio.readings.last, target.reading);
      heard = h.audio.readings.length;
      await tapNext(tester, h);
      if (i == 9) break;
    }
  });

  testWidgets('check is disabled until an option is picked', (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();

    expect(_button(tester, 'Conferir').onPressed, isNull);
    expect(find.text('Continuar'), findsNothing);

    final target = currentTarget(tester, h, 'hiragana');
    await tester.tap(optionFor(h, target));
    await tester.pump();

    expect(_button(tester, 'Conferir').onPressed, isNotNull);
    expect(find.text('Questão 1 de 10'), findsOneWidget);
  });

  testWidgets('a picked option is highlighted in indigo and the pick can move',
      (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();
    final p = h.palette(tester);
    final target = currentTarget(tester, h, 'hiragana');
    final right = optionFor(h, target);
    final wrong = wrongOption(h, target);

    var d = optionDecoration(tester, right);
    expect((d.border! as Border).top.color, p.hairline);
    expect((d.border! as Border).top.width, 1.5);
    expect(d.color, p.sheetSurface);

    await tester.tap(wrong);
    await tester.pump();
    d = optionDecoration(tester, wrong);
    expect(d.color, p.accentIndigo.withValues(alpha: 0.18));
    expect((d.border! as Border).top.color, p.accentIndigo);
    expect((d.border! as Border).top.width, 2);

    await tester.tap(right);
    await tester.pump();
    expect(
      optionDecoration(tester, right).color,
      p.accentIndigo.withValues(alpha: 0.18),
    );
    final old = optionDecoration(tester, wrong);
    expect(old.color, p.sheetSurface);
    expect((old.border! as Border).top.color, p.hairline);
  });

  testWidgets('a right answer turns the option green and says so',
      (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();
    final p = h.palette(tester);
    final target = currentTarget(tester, h, 'hiragana');
    final right = optionFor(h, target);

    await tester.tap(right);
    await tester.pump();
    await tapCheck(tester, h);

    final d = optionDecoration(tester, right);
    expect(d.color, p.strokeOverlayMatch.withValues(alpha: 0.2));
    expect((d.border! as Border).top.color, p.strokeOverlayMatch);
    expect((d.border! as Border).top.width, 2);
    final msg = find.text(
      'Na mosca! ${target.symbol} (${target.reading})',
    );
    expect(msg, findsOneWidget);
    expect(tester.widget<Text>(msg).style!.color, p.strokeOverlayMatch);
    expect(find.text('Conferir'), findsNothing);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('a wrong answer marks the pick red and reveals the target green',
      (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();
    final p = h.palette(tester);
    final target = currentTarget(tester, h, 'hiragana');
    final wrong = wrongOption(h, target);

    await tester.tap(wrong);
    await tester.pump();
    await tapCheck(tester, h);

    final bad = optionDecoration(tester, wrong);
    expect(bad.color, p.hankoSeal.withValues(alpha: 0.2));
    expect((bad.border! as Border).top.color, p.hankoSeal);
    expect((bad.border! as Border).top.width, 2);
    final good = optionDecoration(tester, optionFor(h, target));
    expect(good.color, p.strokeOverlayMatch.withValues(alpha: 0.2));
    expect((good.border! as Border).top.color, p.strokeOverlayMatch);

    final msg = find.text(
      'Era ${target.symbol} (${target.reading}). Ele volta daqui a pouco.',
    );
    expect(msg, findsOneWidget);
    expect(tester.widget<Text>(msg).style!.color, p.hankoSeal);
  });

  testWidgets(
      'after checking, options are locked and untouched ones stay plain',
      (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();
    final p = h.palette(tester);
    final target = currentTarget(tester, h, 'hiragana');
    final wrong = wrongOption(h, target);

    await tester.tap(optionFor(h, target));
    await tester.pump();
    await tapCheck(tester, h);
    await tester.tap(wrong);
    await tester.pump();

    expect(optionDecoration(tester, wrong).color, p.sheetSurface);
    expect(find.textContaining('Na mosca!'), findsOneWidget);
    expect(find.textContaining('Era '), findsNothing);
  });

  testWidgets('continue resets the next question to unpicked', (tester) async {
    final h = await bootPlacement();
    await openPlacement(tester, h, 'hiragana');
    await tester.tap(find.text(h.t('placement.start_quiz')));
    await tester.pumpAndSettle();
    final target = currentTarget(tester, h, 'hiragana');

    await tester.tap(optionFor(h, target));
    await tester.pump();
    await tapCheck(tester, h);
    await tapNext(tester, h);

    expect(find.text('Questão 2 de 10'), findsOneWidget);
    expect(_button(tester, 'Conferir').onPressed, isNull);
    expect(find.textContaining('Na mosca!'), findsNothing);
    final p = h.palette(tester);
    final next = currentTarget(tester, h, 'hiragana');
    expect(optionDecoration(tester, optionFor(h, next)).color, p.sheetSurface);
  });
}
