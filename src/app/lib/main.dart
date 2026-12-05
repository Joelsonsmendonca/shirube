import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/services/ai_tutor_http_client.dart';
import 'src/services/audio_service.dart';
import 'src/services/local_store.dart';
import 'src/services/notification_service.dart';
import 'src/state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SqliteLocalStore.open();
  final controller = AppController(
    store: store,
    audio: OfflineAudioService(),
    reminders: LocalReminderService(),
    vault: OsSecureVault(),
  );
  await controller.initialize();
  runApp(ShirubeApp(controller: controller));
  unawaited(controller.checkForUpdatesOnLaunch());
}
