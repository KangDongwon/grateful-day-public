import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:gratefulday/l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class DailyReminderSettings {
  const DailyReminderSettings({
    required this.isReminderEnabled,
    required this.reminderTime,
    required this.isSystemNotificationEnabled,
  });

  final bool isReminderEnabled;
  final TimeOfDay reminderTime;
  final bool isSystemNotificationEnabled;
}

abstract class ReminderSettingsService {
  Future<DailyReminderSettings> loadSettings();
  Future<void> setReminderEnabled(bool isEnabled);
  Future<void> setReminderTime(TimeOfDay time);
  Future<bool> requestNotificationPermission();
  Future<bool> isSystemNotificationEnabled();
  Future<void> syncReminderSchedule();
  Future<void> openSystemNotificationSettings();
}

class PlatformReminderSettingsService implements ReminderSettingsService {
  PlatformReminderSettingsService({SharedPreferences? sharedPreferences})
    : _sharedPreferences = sharedPreferences;

  static const _enabledKey = 'daily_reminder_enabled';
  static const _hourKey = 'daily_reminder_hour';
  static const _minuteKey = 'daily_reminder_minute';
  static const _defaultHour = 21;
  static const _defaultMinute = 0;
  static const _notificationId = 1001;
  static const _androidChannelId = 'daily_gratitude_reminder';
  static const _androidChannelName = 'Daily Gratitude Reminder';
  static const _androidChannelDescription =
      'Daily reminder to write your gratitude journal.';

  final SharedPreferences? _sharedPreferences;
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _didInitialize = false;

  @override
  Future<DailyReminderSettings> loadSettings() async {
    final preferences = await _preferences;
    final isReminderEnabled = preferences.getBool(_enabledKey) ?? true;
    final hour = preferences.getInt(_hourKey) ?? _defaultHour;
    final minute = preferences.getInt(_minuteKey) ?? _defaultMinute;

    return DailyReminderSettings(
      isReminderEnabled: isReminderEnabled,
      reminderTime: TimeOfDay(hour: hour, minute: minute),
      isSystemNotificationEnabled: await isSystemNotificationEnabled(),
    );
  }

  @override
  Future<void> setReminderEnabled(bool isEnabled) async {
    final preferences = await _preferences;
    await preferences.setBool(_enabledKey, isEnabled);
    await syncReminderSchedule();
  }

  @override
  Future<void> setReminderTime(TimeOfDay time) async {
    final preferences = await _preferences;
    await preferences.setInt(_hourKey, time.hour);
    await preferences.setInt(_minuteKey, time.minute);
    await syncReminderSchedule();
  }

  @override
  Future<bool> requestNotificationPermission() async {
    debugPrint('ReminderSettingsService.requestNotificationPermission: start');
    final status = await Permission.notification.request();
    debugPrint(
      'ReminderSettingsService.requestNotificationPermission: result=$status',
    );
    final isGranted = switch (status) {
      PermissionStatus.granted => true,
      PermissionStatus.limited => true,
      PermissionStatus.provisional => true,
      _ => false,
    };
    if (isGranted) {
      await syncReminderSchedule();
    } else {
      await _cancelReminder();
    }
    return isGranted;
  }

  @override
  Future<bool> isSystemNotificationEnabled() async {
    final permissionStatus = await Permission.notification.status;
    return switch (permissionStatus) {
      PermissionStatus.granted => true,
      PermissionStatus.limited => true,
      PermissionStatus.provisional => true,
      _ => false,
    };
  }

  @override
  Future<void> syncReminderSchedule() async {
    await _ensureInitialized();
    final settings = await loadSettings();
    if (!settings.isSystemNotificationEnabled || !settings.isReminderEnabled) {
      await _cancelReminder();
      return;
    }

    final notificationText = _notificationTextForCurrentLocale();
    final scheduledDate = _nextInstanceOf(settings.reminderTime);
    await _notificationsPlugin.zonedSchedule(
      _notificationId,
      notificationText.title,
      notificationText.body,
      scheduledDate,
      NotificationDetails(
        android: const AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: _androidChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.wallClockTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> openSystemNotificationSettings() {
    return openAppSettings();
  }

  Future<void> _ensureInitialized() async {
    if (_didInitialize) {
      return;
    }

    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _notificationsPlugin.initialize(initializationSettings);
    _didInitialize = true;
  }

  Future<void> _cancelReminder() async {
    await _ensureInitialized();
    await _notificationsPlugin.cancel(_notificationId);
  }

  tz.TZDateTime _nextInstanceOf(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    return scheduled;
  }

  _ReminderNotificationText _notificationTextForCurrentLocale() {
    final l10n = lookupAppLocalizations(PlatformDispatcher.instance.locale);
    return _ReminderNotificationText(
      title: l10n.alertsReminderNotificationTitle,
      body: l10n.alertsReminderNotificationBody,
    );
  }

  Future<SharedPreferences> get _preferences async {
    return _sharedPreferences ?? SharedPreferences.getInstance();
  }
}

class _ReminderNotificationText {
  const _ReminderNotificationText({required this.title, required this.body});

  final String title;
  final String body;
}
