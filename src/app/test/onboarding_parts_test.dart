import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/onboarding_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

class _DeniedReminders implements ReminderService {
  @override
  Future<ReminderScheduleDecision> syncSchedule({
    required ReminderPreferences preferences,
    required bool completedToday,
    required String title,
    required String body,
    CivilDate? lastCompletedDate,
  }) async {
    final now = DateTime.now();
    return ReminderScheduler.computeNext(
      preferences: preferences,
      nowLocal: LocalWallClock(
        date: CivilDate.fromLocalDateTime(now),
        hour: now.hour,
        minute: now.minute,
      ),
      completedToday: completedToday,
      permissionGranted: false,
      lastCompletedDate: lastCompletedDate,
    );
  }
}

final _palette =
    ShirubeTheme.build(ShirubeThemeId.sumiOled).extension<ShirubePalette>()!;

Future<AppController> _pump(
  WidgetTester tester, {
  ReminderService? reminders,
}) async {
  tester.view.physicalSize = const Size(600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: reminders ?? NoopReminderService(),
    vault: MemorySecureVault(),
  );
  await c.initialize();
  addTearDown(c.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: OnboardingScreen(controller: c),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

Future<void> _next(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
  }
}

List<Color> _segments(WidgetTester tester) => tester
    .widgetList<Container>(find.byType(Container))
    .where(
        (w) => w.constraints?.maxWidth == 28 && w.constraints?.maxHeight == 3)
    .map((w) => (w.decoration! as BoxDecoration).color!)
    .toList();

Finder _tile(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(InkWell));

BoxDecoration _tileDecoration(WidgetTester tester, String title) => tester
    .widget<Container>(find
        .descendant(of: _tile(title), matching: find.byType(Container))
        .first)
    .decoration! as BoxDecoration;

bool _selected(WidgetTester tester, String title) =>
    tester.getSemantics(_tile(title)).flagsCollection.isSelected ==
    Tristate.isTrue;

void main() {
  testWidgets('the top bar fills one segment per step reached', (tester) async {
    await _pump(tester);

    expect(_segments(tester), [
      _palette.accentIndigo,
      _palette.hairline,
      _palette.hairline,
      _palette.hairline,
    ]);

    await _next(tester, 2);

    expect(_segments(tester), [
      _palette.accentIndigo,
      _palette.accentIndigo,
      _palette.accentIndigo,
      _palette.hairline,
    ]);
  });

  testWidgets('skip is a text button and back appears only after step one',
      (tester) async {
    await _pump(tester);

    expect(find.widgetWithText(TextButton, 'Pular'), findsOneWidget);
    expect(find.text('Voltar'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Continuar'), findsOneWidget);

    await _next(tester);

    expect(find.widgetWithText(TextButton, 'Pular'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Voltar'), findsOneWidget);
  });

  testWidgets('the selected choice shows a check, accent border and surface',
      (tester) async {
    await _pump(tester);

    final selected = _tileDecoration(tester, 'Português');
    expect(selected.color, _palette.elevatedSurface);
    final selectedBorder = selected.border! as Border;
    expect(selectedBorder.top.color, _palette.accentIndigo);
    expect(selectedBorder.top.width, 1.6);
    expect(_selected(tester, 'Português'), isTrue);
    expect(
      find.descendant(
          of: _tile('Português'), matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );

    final plain = _tileDecoration(tester, 'English');
    expect(plain.color, isNull);
    final plainBorder = plain.border! as Border;
    expect(plainBorder.top.color, _palette.hairline);
    expect(plainBorder.top.width, 1);
    expect(_selected(tester, 'English'), isFalse);
    expect(
      find.descendant(
          of: _tile('English'), matching: find.byIcon(Icons.check_rounded)),
      findsNothing,
    );
  });

  testWidgets('tapping a choice moves the selection and its check',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(
      find.descendant(
          of: _tile('Español'), matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );
    expect(_selected(tester, 'Português'), isFalse);
  });

  testWidgets('level step shows titles and subtitles, selection follows taps',
      (tester) async {
    await _pump(tester);
    await _next(tester);

    expect(find.text('Você já conhece o hiragana?'), findsOneWidget);
    expect(find.text('Começar do zero'), findsOneWidget);
    expect(find.text('Aprenda os sons básicos, uma fileira por vez.'),
        findsOneWidget);
    expect(find.text('Já conheço'), findsOneWidget);
    expect(find.text('Faça um teste de 10 questões e pule o que você já sabe.'),
        findsOneWidget);
    expect(_selected(tester, 'Começar do zero'), isTrue);
    expect(_selected(tester, 'Já conheço'), isFalse);

    await tester.tap(find.text('Já conheço'));
    await tester.pumpAndSettle();

    expect(_selected(tester, 'Começar do zero'), isFalse);
    expect(_selected(tester, 'Já conheço'), isTrue);
  });

  testWidgets('writing step renders both info rows with their icons',
      (tester) async {
    await _pump(tester);
    await _next(tester, 2);

    expect(find.text('Como você vai escrever?'), findsOneWidget);
    for (final (icon, text) in [
      (
        Icons.edit_outlined,
        'Com a caneta, o app ignora a palma da mão assim que a ponta toca a tela.'
      ),
      (
        Icons.touch_app_outlined,
        'Com o dedo, escreva direto na tela. O alternador entre caneta e dedo fica sempre a um toque.'
      ),
    ]) {
      final row =
          find.ancestor(of: find.text(text), matching: find.byType(Row));
      expect(find.descendant(of: row.first, matching: find.byIcon(icon)),
          findsOneWidget);
      expect(
          tester.widget<Icon>(find.byIcon(icon)).color, _palette.accentIndigo);
      expect(tester.widget<Text>(find.text(text)).style!.color,
          _palette.inkPrimary);
    }
    expect(find.text('Sou canhoto'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
  });

  testWidgets('reminder step reveals the time button only when enabled',
      (tester) async {
    final c = await _pump(tester);
    await _next(tester, 3);

    expect(find.text('Quer um lembrete por dia?'), findsOneWidget);
    expect(find.textContaining('Uma notificação no horário'), findsOneWidget);
    expect(find.text('Lembrar todos os dias'), findsOneWidget);
    expect(
        find.text('Tudo funciona sem internet e sem conta.'), findsOneWidget);
    expect(find.text('Finalizar'), findsNothing);
    expect(
        find.widgetWithText(FilledButton, 'Começar a estudar'), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsNothing);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    final time = '${c.reminderHour.toString().padLeft(2, '0')}:'
        '${c.reminderMinute.toString().padLeft(2, '0')}';
    expect(c.reminderEnabled, isTrue);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
    expect(find.text('Mudar horário ($time)'), findsOneWidget);
  });

  testWidgets(
      'denied notification permission is explained on the reminder step',
      (tester) async {
    await _pump(tester, reminders: _DeniedReminders());
    await _next(tester, 3);
    expect(
        find.text(
            'As notificações estão desativadas nas configurações do sistema.'),
        findsNothing);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(
        find.text(
            'As notificações estão desativadas nas configurações do sistema.'),
        findsOneWidget);
  });

  testWidgets('the language step greets in kana above the title',
      (tester) async {
    await _pump(tester);

    expect(find.text('はじめまして'), findsOneWidget);
    expect(find.text('Você pode mudar depois em Ajustes.'), findsOneWidget);
    expect(tester.widget<Text>(find.text('はじめまして')).style!.color,
        _palette.hankoSeal);
  });
}
