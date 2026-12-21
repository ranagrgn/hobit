import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/app_dates.dart';
import '../../core/habit_stats.dart';
import '../../models/buddy.dart';
import '../../models/completion.dart';
import '../../models/habit.dart';
import '../../services/notification_service.dart';
import '../local/local_database.dart';
import '../remote/firestore_service.dart';
import 'buddy_repository.dart';
import 'settings_repository.dart';

/// Single source of truth for habits and completions.
///
/// * Every change is written to the local SQLite database first, so the app
///   works offline.
/// * Changed records are flagged `pendingSync` and pushed to Firestore when
///   possible.
/// * On sign-in (and on "Sync now") remote records are pulled and merged with
///   "last write wins" on `updatedAt`.
class HabitRepository extends ChangeNotifier {
  HabitRepository({
    required this._local,
    required this._remote,
    required this._notifications,
    required this._settings,
    required this._buddies,
  });

  final LocalDatabase _local;
  final FirestoreService _remote;
  final NotificationService _notifications;
  final SettingsRepository _settings;
  final BuddyRepository _buddies;

  static const _networkTimeout = Duration(seconds: 8);

  String? _uid;
  List<Habit> _habits = [];
  final Map<String, Completion> _completions = {};
  bool _syncing = false;
  bool _pushing = false;
  String? _syncError;
  DateTime? _lastSyncedAt;

  String? get uid => _uid;
  bool get isSyncing => _syncing;
  String? get syncError => _syncError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Active (not archived, not deleted) habits.
  List<Habit> get habits => List.unmodifiable(_habits.where((h) => h.isActive));

  int get pendingChanges =>
      _habits.where((h) => h.pendingSync).length +
      _completions.values.where((c) => c.pendingSync).length;

  bool isCompleted(String habitId, DateTime day) =>
      _completions[Completion.idForDay(habitId, day)]?.isDone ?? false;

  HabitStats get stats => HabitStats(habits, isCompleted);

  Habit? habitById(String id) {
    for (final h in _habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  // ---------- Session ----------

  Future<void> openForUser(String uid) async {
    if (_uid == uid) return;
    _uid = uid;
    _syncError = null;
    await _reloadLocal();
    _lastSyncedAt = await _settings.lastSyncedAt(uid);
    notifyListeners();
    await rescheduleAllReminders();
    unawaited(syncNow());
  }

  Future<void> closeSession() async {
    _uid = null;
    _habits = [];
    _completions.clear();
    _syncError = null;
    _lastSyncedAt = null;
    await _notifications.cancelAll();
    notifyListeners();
  }

  String newHabitId() => _remote.newId();

  // ---------- Writes ----------

  Future<void> saveHabit(Habit habit) async {
    final uid = _requireUid();
    final saved = habit.copyWith(
      ownerId: uid,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      pendingSync: true,
    );
    await _local.upsertHabit(saved);
    await _reloadLocal();
    notifyListeners();
    await _scheduleIfAllowed(saved);
    unawaited(_pushPendingSafely());
  }

  Future<void> archiveHabit(Habit habit) async {
    await saveHabit(habit.copyWith(isArchived: true));
    await _notifications.cancelHabit(habit.id);
  }

  /// Soft-deletes the habit (synchronised like any other change) and cancels
  /// its reminders. A shared duo streak is ended for both friends.
  Future<void> deleteHabit(Habit habit) async {
    await saveHabit(habit.copyWith(isDeleted: true));
    await _notifications.cancelHabit(habit.id);
    final buddyId = habit.buddyId;
    if (buddyId != null) {
      unawaited(_buddies.leave(buddyId).catchError((Object _) {}));
    }
  }

  /// Undo for [deleteHabit] (used by the snackbar).
  Future<void> restoreHabit(Habit habit) async {
    await saveHabit(habit.copyWith(isDeleted: false));
    final buddyId = habit.buddyId;
    if (buddyId != null) {
      unawaited(_buddies.accept(_buddies.byId(buddyId) ?? _placeholderBuddy(buddyId))
          .catchError((Object _) {}));
    }
  }

  Future<void> toggleCompletion(Habit habit, DateTime day) async {
    final uid = _requireUid();
    final d = AppDates.dateOnly(day);
    if (d.isAfter(AppDates.today())) return; // can't complete the future
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = _completions[Completion.idForDay(habit.id, d)];

    final Completion next;
    if (existing == null) {
      next = Completion(
        habitId: habit.id,
        ownerId: uid,
        localDate: AppDates.key(d),
        achievedValue: habit.targetValue,
        completedAt: now,
        updatedAt: now,
      );
    } else {
      final nowDone = existing.isDeleted; // toggling
      next = existing.copyWith(
        isDeleted: !nowDone,
        completedAt: nowDone ? now : existing.completedAt,
        updatedAt: now,
        pendingSync: true,
      );
    }

    _completions[next.id] = next; // optimistic UI update
    notifyListeners();
    await _local.upsertCompletion(next);
    unawaited(_pushPendingSafely());

    final buddyId = habit.buddyId;
    if (buddyId != null) {
      unawaited(_buddies.checkIn(buddyId, d, next.isDone).catchError((Object e) {
        debugPrint('Duo check-in failed: $e');
      }));
    }
  }

  // ---------- Sync ----------

  Future<void> syncNow() async {
    final uid = _uid;
    if (uid == null || _syncing) return;
    _syncing = true;
    _syncError = null;
    notifyListeners();
    try {
      await _pushPending();
      await _pullRemote(uid);
      _lastSyncedAt = DateTime.now();
      await _settings.setLastSyncedAt(uid, _lastSyncedAt!);
      await rescheduleAllReminders();
    } on TimeoutException {
      _syncError = 'You are offline. Changes are saved on this phone '
          'and will sync when you are back online.';
    } catch (e) {
      debugPrint('Sync failed: $e');
      _syncError = 'Sync failed. Your data is safe on this phone.';
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> rescheduleAllReminders() async {
    final uid = _uid;
    if (uid == null) return;
    final enabled = await _settings.dailyReminders(uid);
    for (final h in _habits) {
      if (enabled && !h.isArchived) {
        await _notifications.scheduleHabit(h);
      } else {
        await _notifications.cancelHabit(h.id);
      }
    }
  }

  Future<void> _scheduleIfAllowed(Habit habit) async {
    final uid = _uid;
    if (uid == null) return;
    if (await _settings.dailyReminders(uid)) {
      await _notifications.scheduleHabit(habit);
    } else {
      await _notifications.cancelHabit(habit.id);
    }
  }

  Future<void> _pushPendingSafely() async {
    try {
      await _pushPending();
    } catch (_) {
      // Stays pending; Firestore also keeps its own offline write queue.
    }
  }

  Future<void> _pushPending() async {
    final uid = _uid;
    if (uid == null || _pushing) return;
    _pushing = true;
    var changed = false;
    try {
      for (final h in _habits.where((h) => h.pendingSync).toList()) {
        await _remote.upsertHabit(uid, h).timeout(_networkTimeout);
        await _local.setHabitSynced(h.id, h.updatedAt);
        changed = true;
      }
      for (final c in _completions.values.where((c) => c.pendingSync).toList()) {
        await _remote.upsertCompletion(uid, c).timeout(_networkTimeout);
        await _local.setCompletionSynced(c.id, c.updatedAt);
        changed = true;
      }
    } finally {
      _pushing = false;
      if (changed && _uid == uid) {
        await _reloadLocal();
        notifyListeners();
      }
    }
  }

  Future<void> _pullRemote(String uid) async {
    final remoteHabits = await _remote.fetchHabits(uid).timeout(_networkTimeout);
    final localHabits = {for (final h in _habits) h.id: h};
    for (final r in remoteHabits) {
      final l = localHabits[r.id];
      if (l == null || r.updatedAt > l.updatedAt) {
        await _local.upsertHabit(r);
      }
    }

    final remoteCompletions =
        await _remote.fetchCompletions(uid).timeout(_networkTimeout);
    for (final r in remoteCompletions) {
      final l = _completions[r.id];
      if (l == null || r.updatedAt > l.updatedAt) {
        await _local.upsertCompletion(r);
      }
    }
    await _reloadLocal();
  }

  Future<void> _reloadLocal() async {
    final uid = _uid;
    if (uid == null) return;
    _habits = await _local.habits(uid);
    final list = await _local.completions(uid);
    _completions
      ..clear()
      ..addEntries(list.map((c) => MapEntry(c.id, c)));
  }

  Buddy _placeholderBuddy(String id) => Buddy(
        id: id,
        members: const [],
        memberNames: const {},
        habitTitle: '',
        repeatDays: const [],
        status: Buddy.ended,
        invitedBy: '',
        checkins: const {},
      );

  String _requireUid() {
    final uid = _uid;
    if (uid == null) throw StateError('No signed-in user');
    return uid;
  }
}
