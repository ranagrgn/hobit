import '../core/app_dates.dart';
import 'avatar.dart';

/// A habit shared by two friends ("duo streak").
///
/// Stored in Firestore at `buddies/{id}`. Each friend has their own Habit in
/// their own data; this document only records who checked in on which day:
///
///   checkins: { "2026-12-21": { "<uidA>": true, "<uidB>": true }, ... }
class Buddy {
  const Buddy({
    required this.id,
    required this.members,
    required this.memberNames,
    required this.habitTitle,
    required this.repeatDays,
    required this.status,
    required this.invitedBy,
    required this.checkins,
    this.targetValue = 1,
    this.avatars = const {},
  });

  static const pending = 'pending';
  static const active = 'active';
  static const declined = 'declined';
  static const ended = 'ended';

  final String id;
  final List<String> members;
  final Map<String, String> memberNames;
  final String habitTitle;
  final List<int> repeatDays;
  final String status;
  final String invitedBy;
  final Map<String, Map<String, bool>> checkins;

  /// Daily goal of the shared habit (1 = simple check-off).
  final int targetValue;

  /// Avatars by uid. Missing for friends who have not made one.
  final Map<String, Avatar> avatars;

  bool get isPending => status == pending;
  bool get isActive => status == active;

  String otherUid(String myUid) =>
      members.firstWhere((m) => m != myUid, orElse: () => myUid);

  String nameOf(String uid) => memberNames[uid] ?? 'Your friend';

  bool didCheckIn(String uid, DateTime day) =>
      checkins[AppDates.key(day)]?[uid] ?? false;

  bool _isDue(DateTime day) => repeatDays.isEmpty || repeatDays.contains(day.weekday);

  bool _bothDone(DateTime day) => members.every((m) => didCheckIn(m, day));

  /// Consecutive scheduled days on which *both* friends checked in, ending
  /// today (or yesterday while today is still open).
  int streak(DateTime today) {
    var day = AppDates.dateOnly(today);
    if (!_isDue(day) || !_bothDone(day)) day = AppDates.addDays(day, -1);
    var count = 0;
    // Look back at most one year.
    for (var i = 0; i < 366; i++) {
      if (_isDue(day)) {
        if (!_bothDone(day)) break;
        count++;
      }
      day = AppDates.addDays(day, -1);
    }
    return count;
  }

  factory Buddy.fromFirestore(String id, Map<String, dynamic> d) {
    final rawCheckins = (d['checkins'] as Map?) ?? const {};
    final checkins = <String, Map<String, bool>>{};
    rawCheckins.forEach((date, value) {
      if (value is Map) {
        checkins[date as String] = value.map(
          (uid, done) => MapEntry(uid as String, done == true),
        );
      }
    });
    final avatars = <String, Avatar>{};
    if (d['avatars'] case final Map<dynamic, dynamic> raw) {
      raw.forEach((uid, code) {
        final avatar = code is String ? Avatar.tryParse(code) : null;
        if (avatar != null) avatars[uid as String] = avatar;
      });
    }
    return Buddy(
      id: id,
      members: ((d['members'] as List?) ?? const []).cast<String>(),
      memberNames: ((d['memberNames'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k as String, (v ?? '') as String)),
      habitTitle: (d['habitTitle'] as String?) ?? 'Shared habit',
      repeatDays: ((d['repeatDays'] as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      status: (d['status'] as String?) ?? pending,
      invitedBy: (d['invitedBy'] as String?) ?? '',
      checkins: checkins,
      targetValue: (d['targetValue'] as num?)?.toInt() ?? 1,
      avatars: avatars,
    );
  }
}
