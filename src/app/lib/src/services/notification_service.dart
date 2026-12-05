import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shirube_core/shirube_core.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

abstract interface class ReminderService {
  Future<ReminderScheduleDecision> syncSchedule({
    required ReminderPreferences preferences,
    required bool completedToday,
    required String title,
    required String body,
    CivilDate? lastCompletedDate,
  });
}

class NoopReminderService implements ReminderService {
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
      permissionGranted: true,
      lastCompletedDate: lastCompletedDate,
    );
  }
}

class LocalReminderService implements ReminderService {
  LocalReminderService() : _plugin = FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 1001;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized || kIsWeb) return;
    tzdata.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const linuxInit =
        LinuxInitializationSettings(defaultActionName: 'Open Shirube');
    const settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
      linux: linuxInit,
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  @override
  Future<ReminderScheduleDecision> syncSchedule({
    required ReminderPreferences preferences,
    required bool completedToday,
    required String title,
    required String body,
    CivilDate? lastCompletedDate,
  }) async {
    final now = DateTime.now();
    var permissionGranted = true;

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      try {
        await _ensureInitialized();
        if (Platform.isAndroid) {
          final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
          permissionGranted =
              await androidPlugin?.requestNotificationsPermission() ?? true;
        }
      } on Object {
        permissionGranted = false;
      }
    }

    final decision = ReminderScheduler.computeNext(
      preferences: preferences,
      nowLocal: LocalWallClock(
        date: CivilDate.fromLocalDateTime(now),
        hour: now.hour,
        minute: now.minute,
      ),
      completedToday: completedToday,
      permissionGranted: permissionGranted,
      lastCompletedDate: lastCompletedDate,
    );

    if (kIsWeb || !_initialized) {
      return decision;
    }

    try {
      if (decision.action != ReminderAction.schedule ||
          decision.cancelTodayPending) {
        await _plugin.cancel(_dailyReminderId);
      }

      if (decision.action == ReminderAction.schedule &&
          decision.triggerDate != null &&
          decision.hour != null &&
          decision.minute != null &&
          (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
        final target = tz.TZDateTime(
          tz.local,
          decision.triggerDate!.year,
          decision.triggerDate!.month,
          decision.triggerDate!.day,
          decision.hour!,
          decision.minute!,
        );
        const details = NotificationDetails(
          android: AndroidNotificationDetails(
            'shirube_daily_practice',
            'Daily writing reminders',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        );
        await _plugin.zonedSchedule(
          _dailyReminderId,
          title,
          body,
          target,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } on Object {
      // Never crash the study session if OS notification scheduling is unavailable.
      return const ReminderScheduleDecision(
        action: ReminderAction.permissionDenied,
        cancelTodayPending: false,
        triggerDate: null,
        hour: null,
        minute: null,
      );
    }

    return decision;
  }
}
