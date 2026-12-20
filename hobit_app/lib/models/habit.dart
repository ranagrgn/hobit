import '../core/app_dates.dart';

/// A recurring habit owned by one user.
///
/// Fields follow the Milestone 1 data model:
/// habitId, ownerId, title, category, targetValue, repeatDays, reminderTime,
/// updatedAt, isArchived (+ startDate from the two-step creation flow).
class Habit {
  const Habit({
    required this.id,
    required this.ownerId,
    required this.title,
    this.category = 'General',
    this.targetValue = 1,
    required this.repeatDays,
    this.reminderTime,
    this.reminderEnabled = false,
    required this.startDate,
    required this.updatedAt,
    this.isArchived = false,
    this.pendingSync = true,
  });

  final String id;
  final String ownerId;
  final String title;
  final String category;
  final int targetValue;

  /// ISO weekdays: 1 = Monday ... 7 = Sunday.
  final List<int> repeatDays;

  /// "HH:mm" (24h) or null.
  final String? reminderTime;
  final bool reminderEnabled;
  final DateTime startDate;

  /// Milliseconds since epoch. Used for "last write wins" synchronisation.
  final int updatedAt;
  final bool isArchived;

  /// true while the latest local change has not reached Firestore yet.
  final bool pendingSync;

  bool isDueOn(DateTime day) {
    final d = AppDates.dateOnly(day);
    return !isArchived && !d.isBefore(startDate) && repeatDays.contains(d.weekday);
  }

  String get scheduleLabel {
    final days = [...repeatDays]..sort();
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && days.every((d) => d <= 5)) return 'Weekdays';
    if (days.length == 2 && days.contains(6) && days.contains(7)) {
      return 'Weekends';
    }
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days.map((d) => names[d - 1]).join(', ');
  }

  String get subtitle {
    final parts = <String>[scheduleLabel];
    if (reminderEnabled && reminderTime != null) {
      parts.add(AppDates.formatTime(reminderTime!));
    }
    return parts.join(' · ');
  }

  Habit copyWith({
    String? ownerId,
    String? title,
    String? category,
    int? targetValue,
    List<int>? repeatDays,
    String? reminderTime,
    bool clearReminderTime = false,
    bool? reminderEnabled,
    DateTime? startDate,
    int? updatedAt,
    bool? isArchived,
    bool? pendingSync,
  }) {
    return Habit(
      id: id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      category: category ?? this.category,
      targetValue: targetValue ?? this.targetValue,
      repeatDays: repeatDays ?? this.repeatDays,
      reminderTime: clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      startDate: startDate ?? this.startDate,
      updatedAt: updatedAt ?? this.updatedAt,
      isArchived: isArchived ?? this.isArchived,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }

  // ---------- Local database (sqflite) ----------

  Map<String, Object?> toDb() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'category': category,
        'target_value': targetValue,
        'repeat_days': repeatDays.join(','),
        'reminder_time': reminderTime,
        'reminder_enabled': reminderEnabled ? 1 : 0,
        'start_date': AppDates.key(startDate),
        'updated_at': updatedAt,
        'is_archived': isArchived ? 1 : 0,
        'pending_sync': pendingSync ? 1 : 0,
      };

  factory Habit.fromDb(Map<String, Object?> row) => Habit(
        id: row['id'] as String,
        ownerId: row['owner_id'] as String,
        title: row['title'] as String,
        category: (row['category'] as String?) ?? 'General',
        targetValue: (row['target_value'] as int?) ?? 1,
        repeatDays: _parseDays(row['repeat_days'] as String?),
        reminderTime: row['reminder_time'] as String?,
        reminderEnabled: (row['reminder_enabled'] as int? ?? 0) == 1,
        startDate: AppDates.parseKey(row['start_date'] as String),
        updatedAt: row['updated_at'] as int,
        isArchived: (row['is_archived'] as int? ?? 0) == 1,
        pendingSync: (row['pending_sync'] as int? ?? 0) == 1,
      );

  // ---------- Cloud Firestore (JSON-compatible) ----------

  Map<String, dynamic> toFirestore() => {
        'ownerId': ownerId,
        'title': title,
        'category': category,
        'targetValue': targetValue,
        'repeatDays': repeatDays,
        'reminderTime': reminderTime,
        'reminderEnabled': reminderEnabled,
        'startDate': AppDates.key(startDate),
        'updatedAt': updatedAt,
        'isArchived': isArchived,
      };

  factory Habit.fromFirestore(String id, String ownerId, Map<String, dynamic> d) =>
      Habit(
        id: id,
        ownerId: ownerId,
        title: (d['title'] as String?) ?? '',
        category: (d['category'] as String?) ?? 'General',
        targetValue: (d['targetValue'] as num?)?.toInt() ?? 1,
        repeatDays: ((d['repeatDays'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        reminderTime: d['reminderTime'] as String?,
        reminderEnabled: (d['reminderEnabled'] as bool?) ?? false,
        startDate: AppDates.parseKey(
            (d['startDate'] as String?) ?? AppDates.key(DateTime.now())),
        updatedAt: (d['updatedAt'] as num?)?.toInt() ?? 0,
        isArchived: (d['isArchived'] as bool?) ?? false,
        pendingSync: false,
      );

  static List<int> _parseDays(String? s) {
    if (s == null || s.isEmpty) return const [];
    return s.split(',').map(int.parse).toList();
  }
}
