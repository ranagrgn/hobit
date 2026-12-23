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
  static const _guideSeen = 'guideSeen';
  static const _themeMode = 'themeMode';

  /// Owner of the settings that belong to the phone, not to an account.
  static const _phone = 'phone';

  /// "light", "dark" or null to follow the phone. Also used before log in.
  Future<String?> themeMode() => _db.getSetting(_phone, _themeMode);

  Future<void> setThemeMode(String? mode) => _db.setSetting(_phone, _themeMode, mode);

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

  /// Whether this user has finished or skipped the first-use guide.
  Future<bool> guideSeen(String uid) async =>
      (await _db.getSetting(uid, _guideSeen)) == 'true';

  Future<void> setGuideSeen(String uid) => _db.setSetting(uid, _guideSeen, 'true');

  Future<DateTime?> lastSyncedAt(String uid) async {
    final v = await _db.getSetting(uid, _lastSyncedAt);
    if (v == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(int.parse(v));
  }

  Future<void> setLastSyncedAt(String uid, DateTime time) =>
      _db.setSetting(uid, _lastSyncedAt, time.millisecondsSinceEpoch.toString());
}
