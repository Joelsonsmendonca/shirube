import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/settings_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';

import 'support/test_content.dart';

void main() {
  Future<AppController> launch(String? command) async {
    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => DateTime(2026, 12, 5, 10),
      resolveMcpCommand: (_) => command,
    );
    await c.initialize();
    await c.completeOnboarding();
    return c;
  }

  Future<void> openSettings(WidgetTester tester, AppController c) async {
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();
    tester.takeException();
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
  }

  testWidgets('a desktop install shows the MCP command and copies it',
      (tester) async {
    const command = '"/opt/shirube/mcp/bin/shirube_mcp" --db "/x/shirube.db"';
    final c = await launch(command);
    addTearDown(c.dispose);
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await openSettings(tester, c);
    final scrollable = find
        .descendant(
            of: find.byType(SettingsScreen), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('Copiar comando'), 200,
        scrollable: scrollable);
    expect(find.text('Servidor MCP local'), findsOneWidget);
    expect(find.text(command), findsOneWidget);
    await tester.ensureVisible(find.text('Copiar comando'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copiar comando'));
    await tester.pumpAndSettle();
    expect(find.text('Comando copiado'), findsOneWidget);
    expect(copied, <Object?>[
      <String, Object?>{'text': command},
    ]);
  });

  testWidgets('phones and source builds show no MCP section', (tester) async {
    final c = await launch(null);
    addTearDown(c.dispose);
    await openSettings(tester, c);
    expect(find.text('Servidor MCP local', skipOffstage: false), findsNothing);
  });
}
