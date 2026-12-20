import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

/// Schedules and cancels local reminder notifications.
///
/// Each habit gets one weekly repeating notification per selected weekday.
/// Times are computed in the phone's local time and converted to UTC, so no
/// time-zone lookup package is needed.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _weeklySummaryId = 1;
  static const _testId = 2;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'habit_reminders',
      'Habit reminders',
      channelDescription: 'Reminders for your daily habits',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    if (kIsWeb) return; // local notifications are not supported on web
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
  }

  /// Asks for notification permission (Android 13+ and iOS).
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  Future<void> scheduleHabit(Habit habit) async {
    if (!_ready) return;
    await cancelHabit(habit.id);
    final time = habit.reminderTime;
    if (!habit.reminderEnabled || time == null || habit.isArchived) return;

    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final mode = await _scheduleMode();

    for (final weekday in habit.repeatDays) {
      await _plugin.zonedSchedule(
        id: _idFor(habit.id, weekday),
        title: habit.title,
        body: 'Time for your habit. Small steps, lasting change.',
        scheduledDate: _nextInstance(weekday, hour, minute),
        notificationDetails: _details,
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: habit.id,
      );
    }
  }

  Future<void> cancelHabit(String habitId) async {
    if (!_ready) return;
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: _idFor(habitId, weekday));
    }
  }

  /// Sunday 20:00 "your week at a glance" notification.
  Future<void> setWeeklySummary(bool enabled) async {
    if (!_ready) return;
    await _plugin.cancel(id: _weeklySummaryId);
    if (!enabled) return;
    await _plugin.zonedSchedule(
      id: _weeklySummaryId,
      title: 'Your week at a glance',
      body: 'Open hobit to see how your habits went this week.',
      scheduledDate: _nextInstance(DateTime.sunday, 20, 0),
      notificationDetails: _details,
      androidScheduleMode: await _scheduleMode(),
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> showTestNotification() async {
    if (!_ready) return;
    await _plugin.show(
      id: _testId,
      title: 'hobit',
      body: 'Notifications are working. See you at your next habit!',
      notificationDetails: _details,
    );
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }

  /// Exact alarms need a special permission on Android 12+. If it is not
  /// granted we fall back to inexact alarms (may arrive a few minutes late).
  Future<AndroidScheduleMode> _scheduleMode() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return AndroidScheduleMode.exactAllowWhileIdle;
    final canExact = await android.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  tz.TZDateTime _nextInstance(int weekday, int hour, int minute) {
    final now = DateTime.now();
    var date = DateTime(now.year, now.month, now.day, hour, minute);
    while (date.weekday != weekday || !date.isAfter(now)) {
      date = DateTime(date.year, date.month, date.day + 1, hour, minute);
    }
    return tz.TZDateTime.from(date, tz.UTC);
  }

  /// Stable 32-bit id: hash(habitId) * 8 + weekday.
  int _idFor(String habitId, int weekday) {
    var hash = 0x811c9dc5; // FNV-1a
    for (final unit in habitId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return 100 + (hash % 200000000) * 8 + weekday;
  }
}
