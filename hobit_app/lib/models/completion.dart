import '../core/app_dates.dart';

/// One "I did it" record for a habit on a calendar day.
///
/// The id is deterministic (`habitId_yyyy-MM-dd`) so the same day can never be
/// stored twice, even after offline edits on two devices. Un-checking a habit
/// keeps the record with [isDeleted] = true so the change can be synchronised.
class Completion {
  const Completion({
    required this.habitId,
    required this.ownerId,
    required this.localDate,
    this.achievedValue = 1,
    required this.completedAt,
    this.isDeleted = false,
    required this.updatedAt,
    this.pendingSync = true,
  });

  final String habitId;
  final String ownerId;
  final String localDate; // yyyy-MM-dd
  final int achievedValue;
  final int completedAt;
  final bool isDeleted;
  final int updatedAt;
  final bool pendingSync;

  String get id => idFor(habitId, localDate);

  static String idFor(String habitId, String localDate) => '${habitId}_$localDate';

  static String idForDay(String habitId, DateTime day) =>
      idFor(habitId, AppDates.key(day));

  bool get isDone => !isDeleted;

  Completion copyWith({
    int? achievedValue,
    int? completedAt,
    bool? isDeleted,
    int? updatedAt,
    bool? pendingSync,
  }) =>
      Completion(
        habitId: habitId,
        ownerId: ownerId,
        localDate: localDate,
        achievedValue: achievedValue ?? this.achievedValue,
        completedAt: completedAt ?? this.completedAt,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
        pendingSync: pendingSync ?? this.pendingSync,
      );

  Map<String, Object?> toDb() => {
        'id': id,
        'habit_id': habitId,
        'owner_id': ownerId,
        'local_date': localDate,
        'achieved_value': achievedValue,
        'completed_at': completedAt,
        'is_deleted': isDeleted ? 1 : 0,
        'updated_at': updatedAt,
        'pending_sync': pendingSync ? 1 : 0,
      };

  factory Completion.fromDb(Map<String, Object?> row) => Completion(
        habitId: row['habit_id'] as String,
        ownerId: row['owner_id'] as String,
        localDate: row['local_date'] as String,
        achievedValue: (row['achieved_value'] as int?) ?? 1,
        completedAt: row['completed_at'] as int,
        isDeleted: (row['is_deleted'] as int? ?? 0) == 1,
        updatedAt: row['updated_at'] as int,
        pendingSync: (row['pending_sync'] as int? ?? 0) == 1,
      );

  Map<String, dynamic> toFirestore() => {
        'habitId': habitId,
        'ownerId': ownerId,
        'localDate': localDate,
        'achievedValue': achievedValue,
        'completedAt': completedAt,
        'isDeleted': isDeleted,
        'updatedAt': updatedAt,
      };

  factory Completion.fromFirestore(String ownerId, Map<String, dynamic> d) =>
      Completion(
        habitId: d['habitId'] as String,
        ownerId: ownerId,
        localDate: d['localDate'] as String,
        achievedValue: (d['achievedValue'] as num?)?.toInt() ?? 1,
        completedAt: (d['completedAt'] as num?)?.toInt() ?? 0,
        isDeleted: (d['isDeleted'] as bool?) ?? false,
        updatedAt: (d['updatedAt'] as num?)?.toInt() ?? 0,
        pendingSync: false,
      );
}
