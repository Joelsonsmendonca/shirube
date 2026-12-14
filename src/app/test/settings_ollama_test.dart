import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/settings_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/services/ollama_model_lister.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

class _FakeLister extends OllamaModelLister {
  _FakeLister(this.result);

  final Object result;

  @override
  Future<List<String>> listModels(String endpointUrl) async {
    final r = result;
    if (r is DomainError) throw r;
    return r as List<String>;
  }
}

Future<void> _open(WidgetTester tester, OllamaModelLister lister) async {
  tester.view.physicalSize = const Size(412, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
  );
  await c.initialize();
  addTearDown(c.dispose);
  await c.saveAiSettings(
    provider: AiProviderKind.ollama,
    endpointUrl: 'http://127.0.0.1:11434',
    model: 'qwen3:8b',
  );
  await tester.pumpWidget(MaterialApp(
    theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
    home: Scaffold(
      body: SettingsScreen(controller: c, ollamaModelLister: lister),
    ),
  ));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Testar conexão'),
    400,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text('Testar conexão'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('installed models are listed and tapping one fills the field',
      (tester) async {
    await _open(tester, _FakeLister(<String>['qwen3:8b', 'llama3.2:3b']));

    await tester.tap(find.text('Testar conexão'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Modelos instalados: 2'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'llama3.2:3b'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'llama3.2:3b'), findsOneWidget);
  });

  testWidgets('a server that is not running explains what to check',
      (tester) async {
    await _open(tester, _FakeLister(const DomainError('AI_OFFLINE')));

    await tester.tap(find.text('Testar conexão'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Confira se ele está rodando'), findsOneWidget);
  });

  testWidgets('a reachable server with no model says how to install one',
      (tester) async {
    await _open(tester, _FakeLister(<String>[]));

    await tester.tap(find.text('Testar conexão'));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('ainda não há modelo instalado'), findsOneWidget);
  });
}
