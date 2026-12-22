import '../core/app_dates.dart';

class HabitPriority {
  HabitPriority._();

  static const low = 0;
  static const medium = 1;
  static const high = 2;

  static String label(int p) {
    if (p >= high) return 'High';
    if (p <= low) return 'Low';
    return 'Medium';
  }
}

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
    this.priority = HabitPriority.medium,
    this.isDeleted = false,
    this.buddyId,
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

  /// How important the habit is: 0 = low, 1 = medium, 2 = high.
  final int priority;

  /// Soft delete flag (kept so the deletion can be synchronised).
  final bool isDeleted;

  /// Shared "duo streak" document id when the habit is done with a friend.
  final String? buddyId;

  bool get isActive => !isArchived && !isDeleted;

  bool isDueOn(DateTime day) {
    final d = AppDates.dateOnly(day);
    return isActive && !d.isBefore(startDate) && repeatDays.contains(d.weekday);
  }

  String get scheduleLabel {
    final days = [...repeatDays]..sort();
    if (days.length == 7) return 'Every day';
    if (days.length == 5 && days.every((d) => d <= 5)) return 'Weekdays';
    if (days.length == 2 && days.contains(6) && days.contains(7)) {
      return 'Weekends';
    }
    // One day reads as a weekly habit: "Every Monday".
    if (days.length == 1) return 'Every ${AppDates.weekdayLong[days.first - 1]}';
    return days.map((d) => AppDates.weekdayMedium[d - 1]).join(', ');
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
    int? priority,
    bool? isDeleted,
    String? buddyId,
    bool clearBuddy = false,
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
      priority: priority ?? this.priority,
      isDeleted: isDeleted ?? this.isDeleted,
      buddyId: clearBuddy ? null : (buddyId ?? this.buddyId),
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
        'priority': priority,
        'is_deleted': isDeleted ? 1 : 0,
        'buddy_id': buddyId,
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
        priority: (row['priority'] as int?) ?? HabitPriority.medium,
        isDeleted: (row['is_deleted'] as int? ?? 0) == 1,
        buddyId: row['buddy_id'] as String?,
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
        'priority': priority,
        'isDeleted': isDeleted,
        'buddyId': buddyId,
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
        priority: (d['priority'] as num?)?.toInt() ?? HabitPriority.medium,
        isDeleted: (d['isDeleted'] as bool?) ?? false,
        buddyId: d['buddyId'] as String?,
      );

  static List<int> _parseDays(String? s) {
    if (s == null || s.isEmpty) return const [];
    return s.split(',').map(int.parse).toList();
  }
}
