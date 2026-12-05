import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Syncs streak and due FSRS review counts to the native Android home-screen widget
/// and reads deep-link routes when launched from a widget tap.
class PlatformWidgetService {
  static const MethodChannel _channel =
      MethodChannel('org.shirube.shirube_app/platform_bridge');

  Future<void> updateHomeWidget({
    required int streakDays,
    required int dueCount,
    required String streakLabel,
    required String dueLabel,
    required String ctaLabel,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>(
        'updateHomeWidget',
        <String, Object?>{
          'streakDays': streakDays,
          'dueCount': dueCount,
          'streakLabel': streakLabel,
          'dueLabel': dueLabel,
          'ctaLabel': ctaLabel,
        },
      );
    } on Object {
      // Widget update is best-effort; never disrupt study flows or tests.
    }
  }

  Future<String?> consumeInitialRoute() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('consumeInitialRoute');
    } on Object {
      return null;
    }
  }
}
