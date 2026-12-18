import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/services/ai_tutor_http_client.dart';
import 'src/services/audio_service.dart';
import 'src/services/linux_self_update.dart';
import 'src/services/local_store.dart';
import 'src/services/notification_service.dart';
import 'src/services/study_content_loader.dart';
import 'src/services/voice_recorder.dart';
import 'src/state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SqliteLocalStore.open();
  final content = await loadStudyContent(rootBundle);
  final audioManifest = await loadAudioManifest(rootBundle);
  final controller = AppController(
    content: content,
    store: store,
    audio: OfflineAudioService(audioManifest),
    reminders: LocalReminderService(),
    vault: OsSecureVault(),
    voiceRecorder: DeviceVoiceRecorder.system(),
  );
  await controller.initialize();
  runApp(ShirubeApp(controller: controller));
  if (!kIsWeb && Platform.isLinux) {
    unawaited(LinuxSelfUpdate.forRunningApp().cleanupPreviousInstall());
  }
  unawaited(controller.checkForUpdatesOnLaunch());
}
