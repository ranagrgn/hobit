import 'package:flutter/material.dart';

import '../core/app_dates.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../models/app_user.dart';
import '../services/notification_service.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this._auth,
    required this._habits,
    required this._settings,
    required this._notifications,
    required this._buddies,
  }) {
    _habits.addListener(notifyListeners);
    _buddies.addListener(notifyListeners);
    _load();
  }

  final AuthRepository _auth;
  final HabitRepository _habits;
  final SettingsRepository _settings;
  final NotificationService _notifications;
  final BuddyRepository _buddies;

  bool _loaded = false;
  bool _dailyReminders = true;
  String _reminderTime = '20:00';
  bool _weeklySummary = false;

  bool get loaded => _loaded;
  AppUser? get user => _auth.currentUser;

  /// True for password accounts whose verification link was never opened.
  bool get needsVerification => (user?.hasPassword ?? false) && !user!.emailVerified;

  /// Shows the current state again after the verification screen closes.
  void refreshUser() => notifyListeners();

  String? get nickname => _buddies.nickname;

  /// Throws a BuddyException with a readable reason, e.g. when it is taken.
  Future<void> setNickname(String value) => _buddies.setNickname(value);

  bool get dailyReminders => _dailyReminders;
  bool get weeklySummary => _weeklySummary;
  String get reminderTimeLabel => AppDates.formatTime(_reminderTime);
  TimeOfDay get reminderTime {
    final p = _reminderTime.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  bool get isSyncing => _habits.isSyncing;
  String? get syncError => _habits.syncError;
  int get pendingChanges => _habits.pendingChanges;

  String get syncStatus {
    if (_habits.isSyncing) return 'Syncing…';
    final last = _habits.lastSyncedAt;
    if (last == null) return 'Not synced yet';
    final t = AppDates.formatTime(AppDates.timeKey(last.hour, last.minute));
    final day = AppDates.isSameDay(last, DateTime.now()) ? 'today' : AppDates.shortDate(last);
    return 'Last synced $day at $t';
  }

  String? get _uid => _habits.uid;

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) return;
    _dailyReminders = await _settings.dailyReminders(uid);
    _reminderTime = await _settings.defaultReminderTime(uid);
    _weeklySummary = await _settings.weeklySummary(uid);
    _loaded = true;
    notifyListeners();
  }

  Future<void> setDailyReminders(bool value) async {
    final uid = _uid;
    if (uid == null) return;
    _dailyReminders = value;
    notifyListeners();
    if (value) await _notifications.requestPermission();
    await _settings.setDailyReminders(uid, value);
    await _habits.rescheduleAllReminders();
  }

  Future<void> setReminderTime(TimeOfDay t) async {
    final uid = _uid;
    if (uid == null) return;
    _reminderTime = AppDates.timeKey(t.hour, t.minute);
    notifyListeners();
    await _settings.setDefaultReminderTime(uid, _reminderTime);
  }

  Future<void> setWeeklySummary(bool value) async {
    final uid = _uid;
    if (uid == null) return;
    _weeklySummary = value;
    notifyListeners();
    if (value) await _notifications.requestPermission();
    await _settings.setWeeklySummary(uid, value);
    await _notifications.setWeeklySummary(value);
  }

  /// Returns false when notifications are not allowed on this phone.
  Future<bool> sendTestNotification() async {
    if (!await _notifications.requestPermission()) return false;
    await _notifications.showTestNotification();
    return true;
  }

  Future<void> syncNow() => _habits.syncNow();

  Future<void> signOut() async {
    await _habits.closeSession();
    await _auth.signOut();
  }

  @override
  void dispose() {
    _habits.removeListener(notifyListeners);
    _buddies.removeListener(notifyListeners);
    super.dispose();
  }
}
