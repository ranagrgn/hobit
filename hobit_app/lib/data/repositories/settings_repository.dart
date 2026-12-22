import '../local/local_database.dart';

/// Per-user preferences stored on the device.
class SettingsRepository {
  SettingsRepository(this._db);

  final LocalDatabase _db;

  static const _dailyReminders = 'dailyReminders';
  static const _defaultReminderTime = 'defaultReminderTime';
  static const _weeklySummary = 'weeklySummary';
  static const _avatar = 'avatar';
  static const _lastSyncedAt = 'lastSyncedAt';

  Future<bool> dailyReminders(String uid) async =>
      (await _db.getSetting(uid, _dailyReminders)) != 'false';

  Future<void> setDailyReminders(String uid, bool value) =>
      _db.setSetting(uid, _dailyReminders, value.toString());

  Future<String> defaultReminderTime(String uid) async =>
      (await _db.getSetting(uid, _defaultReminderTime)) ?? '20:00';

  Future<void> setDefaultReminderTime(String uid, String hhmm) =>
      _db.setSetting(uid, _defaultReminderTime, hhmm);

  Future<bool> weeklySummary(String uid) async =>
      (await _db.getSetting(uid, _weeklySummary)) == 'true';

  Future<void> setWeeklySummary(String uid, bool value) =>
      _db.setSetting(uid, _weeklySummary, value.toString());

  Future<String?> avatar(String uid) => _db.getSetting(uid, _avatar);

  Future<void> setAvatar(String uid, String code) => _db.setSetting(uid, _avatar, code);

  Future<DateTime?> lastSyncedAt(String uid) async {
    final v = await _db.getSetting(uid, _lastSyncedAt);
    if (v == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(int.parse(v));
  }

  Future<void> setLastSyncedAt(String uid, DateTime time) =>
      _db.setSetting(uid, _lastSyncedAt, time.millisecondsSinceEpoch.toString());
}
