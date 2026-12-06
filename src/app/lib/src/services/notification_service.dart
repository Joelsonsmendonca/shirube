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

/// Converts a local civil date + wall-clock time to a UTC instant using the
/// device OS timezone (DST-safe without requiring native timezone-name plugins).
DateTime localCivilToUtcInstant(CivilDate date, int hour, int minute) =>
    DateTime(date.year, date.month, date.day, hour, minute).toUtc();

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

  static const int _dailyReminderBaseId = 1001;
  static const int _rollingDays = 7;

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'shirube_daily_reminder_v2',
      'Daily study reminders',
      channelDescription:
          'Offline daily reminders for Japanese writing & review',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
    linux: LinuxNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  String? _lastScheduledSignature;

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

  Future<bool> _ensureNotificationPermission() async {
    if (kIsWeb) return false;
    await _ensureInitialized();
    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final alreadyGranted =
          await androidPlugin?.areNotificationsEnabled() ?? true;
      if (alreadyGranted) return true;
      return await androidPlugin?.requestNotificationsPermission() ?? false;
    }
    return true;
  }

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (!Platform.isAndroid) return AndroidScheduleMode.inexactAllowWhileIdle;
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    try {
      final canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
      if (canExact) return AndroidScheduleMode.exactAllowWhileIdle;
    } on Object {
      // Fall back to inexact alarm when OS disallows exact alarm queries.
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _cancelAllRollingReminders() async {
    for (var i = 0; i < _rollingDays; i++) {
      await _plugin.cancel(_dailyReminderBaseId + i);
    }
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
    final nowWall = LocalWallClock(
      date: CivilDate.fromLocalDateTime(now),
      hour: now.hour,
      minute: now.minute,
    );

    if (!preferences.enabled) {
      if (!kIsWeb &&
          (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
        try {
          await _ensureInitialized();
          if (_lastScheduledSignature != 'disabled') {
            await _cancelAllRollingReminders();
            _lastScheduledSignature = 'disabled';
          }
        } on Object {
          // Best-effort cancellation when disabling reminders.
        }
      }
      return ReminderScheduler.computeNext(
        preferences: preferences,
        nowLocal: nowWall,
        completedToday: completedToday,
        permissionGranted: true,
        lastCompletedDate: lastCompletedDate,
      );
    }

    var permissionGranted = true;
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      try {
        permissionGranted = await _ensureNotificationPermission();
      } on Object {
        permissionGranted = false;
      }
    }

    final decision = ReminderScheduler.computeNext(
      preferences: preferences,
      nowLocal: nowWall,
      completedToday: completedToday,
      permissionGranted: permissionGranted,
      lastCompletedDate: lastCompletedDate,
    );

    if (kIsWeb || !_initialized) {
      return decision;
    }

    try {
      if (decision.action == ReminderAction.schedule &&
          decision.hour != null &&
          decision.minute != null &&
          (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
        final upcomingDates = ReminderScheduler.computeUpcomingDates(
          preferences: preferences,
          nowLocal: nowWall,
          completedToday: completedToday,
          permissionGranted: permissionGranted,
          lastCompletedDate: lastCompletedDate,
          count: _rollingDays,
        );
        final signature =
            '${upcomingDates.map((d) => d.toIsoDate()).join(",")}|'
            '${decision.hour}:${decision.minute}|$title|$body';
        // Avoid tripping Android's NotificationManager rate limiter when
        // rating several cards in a row does not change the schedule.
        if (_lastScheduledSignature == signature) {
          return decision;
        }
        await _cancelAllRollingReminders();
        final scheduleMode = await _resolveAndroidScheduleMode();
        final nowUtc = now.toUtc();

        for (var i = 0; i < upcomingDates.length; i++) {
          final utcInstant = localCivilToUtcInstant(
            upcomingDates[i],
            decision.hour!,
            decision.minute!,
          );
          if (!utcInstant.isAfter(nowUtc)) continue;
          final target = tz.TZDateTime.from(utcInstant, tz.UTC);
          await _plugin.zonedSchedule(
            _dailyReminderBaseId + i,
            title,
            body,
            target,
            _notificationDetails,
            androidScheduleMode: scheduleMode,
          );
        }
        _lastScheduledSignature = signature;
      } else if (_lastScheduledSignature != 'none') {
        await _cancelAllRollingReminders();
        _lastScheduledSignature = 'none';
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
