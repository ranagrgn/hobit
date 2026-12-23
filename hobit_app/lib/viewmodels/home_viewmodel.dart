import 'package:flutter/foundation.dart';

import '../core/app_dates.dart';
import '../core/habit_progress.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../models/avatar.dart';
import '../models/buddy.dart';
import '../models/habit.dart';

/// What the habit row shows about a shared duo streak.
class DuoInfo {
  const DuoInfo({required this.text, required this.friendDone, this.avatar});

  final String text;
  final bool friendDone;

  /// The friend's avatar, or null when they have none.
  final Avatar? avatar;
}

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._repo, this._buddies) {
    _repo.addListener(notifyListeners);
    _buddies.addListener(notifyListeners);
  }

  final HabitRepository _repo;
  final BuddyRepository _buddies;
  DateTime _selectedDay = AppDates.today();

  /// Habits removed in the UI right away (swipe), before the async delete ends.
  final Set<String> _hidden = {};

  /// How long a freshly completed habit stays where it is (so the check
  /// animation can be seen) before it slides down to the finished group.
  static const settleDelay = Duration(milliseconds: 900);

  /// Habits that were just checked and have not moved down yet.
  final Set<String> _settling = {};

  /// How many times each habit has moved down. It becomes part of the tile's
  /// key, so a moved tile is rebuilt at its new place and plays its entrance.
  final Map<String, int> _moves = {};

  /// Habits that moved a moment ago (they play the entrance animation).
  final Set<String> _justMoved = {};
  bool _disposed = false;

  DateTime get selectedDay => _selectedDay;
  DateTime get today => AppDates.today();
  bool get isToday => AppDates.isSameDay(_selectedDay, today);
  bool get isFuture => _selectedDay.isAfter(today);

  bool get isSyncing => _repo.isSyncing;
  String? get syncError => _repo.syncError;
  bool get hasAnyHabit => _repo.habits.isNotEmpty;

  List<DateTime> get weekDays {
    final monday = AppDates.startOfWeek(_selectedDay);
    return List.generate(7, (i) => AppDates.addDays(monday, i));
  }

  List<Habit> get dueHabits {
    final list = _repo.habits
        .where((h) => h.isDueOn(_selectedDay) && !_hidden.contains(h.id))
        .toList();
    list.sort((a, b) {
      // unfinished first (a just-checked habit waits a moment)
      final da = _isSettledDone(a) ? 1 : 0;
      final db = _isSettledDone(b) ? 1 : 0;
      if (da != db) return da - db;
      // then most important first
      if (a.priority != b.priority) return b.priority - a.priority;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return list;
  }

  /// Monthly and one-time habits that are not due today, soonest first.
  /// Without this list they would be out of sight until their day.
  List<({Habit habit, DateTime date})> get comingUp {
    if (!isToday) return const [];
    final tomorrow = AppDates.addDays(today, 1);
    final list = <({Habit habit, DateTime date})>[];
    for (final h in _repo.habits) {
      if (h.repeat == HabitRepeat.weekly || h.isDueOn(today) || _hidden.contains(h.id)) continue;
      final date = h.nextDueDate(tomorrow);
      if (date != null) list.add((habit: h, date: date));
    }
    return list..sort((a, b) => a.date.compareTo(b.date));
  }

  bool isDone(Habit h) => _repo.isCompleted(h.id, _selectedDay);

  /// Daily goal of a habit (1 for a simple check box).
  int targetOf(Habit h) => HabitProgress.goal(h.targetValue);

  /// How many times the habit was done on the selected day.
  int countOf(Habit h) => _repo.countOn(h.id, _selectedDay);

  Future<void> increment(Habit h) async {
    final next = countOf(h) + 1;
    if (!isDone(h) && next >= targetOf(h)) _settleLater(h.id);
    await _repo.setCount(h, _selectedDay, next);
  }

  Future<void> decrement(Habit h) async {
    _settling.remove(h.id);
    await _repo.setCount(h, _selectedDay, countOf(h) - 1);
  }

  bool _isSettledDone(Habit h) => isDone(h) && !_settling.contains(h.id);

  /// Key for the habit's row: changes once when the row moves down.
  String tileKey(Habit h) => '${h.id}#${_moves[h.id] ?? 0}';

  /// True while the row should play its "arrived at the bottom" animation.
  bool justMoved(Habit h) => _justMoved.contains(h.id);

  int get doneCount => dueHabits.where(isDone).length;
  int get dueCount => dueHabits.length;

  /// Partly done counter habits count partly (3 of 10 glasses = 0.3).
  double get progress {
    final list = dueHabits;
    if (list.isEmpty) return 0;
    final sum = list.fold<double>(
      0,
      (total, h) => total + HabitProgress.fraction(countOf(h), h.targetValue),
    );
    return sum / list.length;
  }

  String get progressTitle =>
      dueCount == 0 ? 'No habits today' : '$doneCount of $dueCount habits';

  String get progressMessage {
    if (dueCount == 0) return 'Enjoy the rest, or add a new habit.';
    if (isFuture) return 'Plan ahead. You can check these off on the day.';
    if (doneCount == dueCount) return 'All done. Small steps, lasting change.';
    if (doneCount == 0) {
      return isToday ? 'Did one already? Tap its button.' : 'Nothing checked this day.';
    }
    return "You're showing up. Keep going.";
  }

  // ---------- Duo streaks ----------

  List<Buddy> get incomingInvites => _buddies.incomingInvites;

  String inviterName(Buddy b) => _buddies.friendName(b);

  DuoInfo? duoInfo(Habit h) {
    final b = _buddies.byId(h.buddyId);
    if (b == null) return null;
    final friend = _buddies.friendName(b);
    final avatar = _buddies.friendAvatar(b);
    if (b.isPending) {
      return DuoInfo(text: 'Waiting for $friend to accept', friendDone: false, avatar: avatar);
    }
    if (!b.isActive) {
      return DuoInfo(text: 'Duo with $friend ended', friendDone: false, avatar: avatar);
    }
    final streak = _buddies.streak(b);
    final done = _buddies.friendDone(b, _selectedDay);
    final dayWord = streak == 1 ? 'day' : 'days';
    return DuoInfo(
      text: 'With $friend · $streak $dayWord duo streak${done ? ' · $friend ✓' : ''}',
      friendDone: done,
      avatar: avatar,
    );
  }

  /// Accepting creates the same habit in my list, linked to the shared streak.
  Future<void> acceptInvite(Buddy b) async {
    final habit = Habit(
      id: _repo.newHabitId(),
      ownerId: _repo.uid ?? '',
      title: b.habitTitle,
      repeatDays: b.repeatDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : b.repeatDays,
      startDate: AppDates.today(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      targetValue: b.targetValue,
      buddyId: b.id,
    );
    await _repo.saveHabit(habit);
    await _buddies.accept(b);
  }

  Future<void> declineInvite(Buddy b) => _buddies.decline(b);

  // ---------- Day selection ----------

  void selectDay(DateTime day) {
    _selectedDay = AppDates.dateOnly(day);
    notifyListeners();
  }

  void shiftWeek(int weeks) {
    _selectedDay = AppDates.addDays(_selectedDay, 7 * weeks);
    notifyListeners();
  }

  Future<void> toggle(Habit habit) async {
    final id = habit.id;
    if (isDone(habit)) {
      // un-checking: it goes back up at once
      _settling.remove(id);
    } else {
      _settleLater(id);
    }
    await _repo.toggleCompletion(habit, _selectedDay);
  }

  /// Keeps a just-completed habit in place while its animation plays.
  void _settleLater(String id) {
    if (isFuture) return;
    _settling.add(id);
    Future.delayed(settleDelay, () => _moveDown(id));
  }

  void _moveDown(String id) {
    if (_disposed || !_settling.remove(id)) return;
    _moves[id] = (_moves[id] ?? 0) + 1;
    _justMoved.add(id);
    notifyListeners();
    Future.delayed(const Duration(seconds: 1), () => _justMoved.remove(id));
  }

  Future<void> archive(Habit habit) => _repo.archiveHabit(habit);

  Future<void> delete(Habit habit) {
    _hidden.add(habit.id);
    notifyListeners();
    return _repo.deleteHabit(habit);
  }

  Future<void> undoDelete(Habit habit) {
    _hidden.remove(habit.id);
    return _repo.restoreHabit(habit);
  }

  Future<void> refresh() => _repo.syncNow();

  @override
  void dispose() {
    _disposed = true;
    _repo.removeListener(notifyListeners);
    _buddies.removeListener(notifyListeners);
    super.dispose();
  }
}
