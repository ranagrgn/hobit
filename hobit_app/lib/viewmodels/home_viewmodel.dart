import 'package:flutter/foundation.dart';

import '../core/app_dates.dart';
import '../core/habit_progress.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../models/buddy.dart';
import '../models/habit.dart';

/// What the habit row shows about a shared duo streak.
class DuoInfo {
  const DuoInfo({required this.text, required this.friendDone});

  final String text;
  final bool friendDone;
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
      // unfinished first, then alphabetical
      final da = isDone(a) ? 1 : 0;
      final db = isDone(b) ? 1 : 0;
      if (da != db) return da - db;
      // then most important first
      if (a.priority != b.priority) return b.priority - a.priority;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return list;
  }

  bool isDone(Habit h) => _repo.isCompleted(h.id, _selectedDay);

  /// Daily goal of a habit (1 for a simple check box).
  int targetOf(Habit h) => HabitProgress.goal(h.targetValue);

  /// How many times the habit was done on the selected day.
  int countOf(Habit h) => _repo.countOn(h.id, _selectedDay);

  Future<void> increment(Habit h) => _repo.setCount(h, _selectedDay, countOf(h) + 1);

  Future<void> decrement(Habit h) => _repo.setCount(h, _selectedDay, countOf(h) - 1);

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
    if (doneCount == 0) return isToday ? 'A fresh start. Pick one to begin.' : 'Nothing checked this day.';
    return "You're showing up. Keep going.";
  }

  // ---------- Duo streaks ----------

  List<Buddy> get incomingInvites => _buddies.incomingInvites;

  String inviterName(Buddy b) => _buddies.friendName(b);

  DuoInfo? duoInfo(Habit h) {
    final b = _buddies.byId(h.buddyId);
    if (b == null) return null;
    final friend = _buddies.friendName(b);
    if (b.isPending) {
      return DuoInfo(text: 'Waiting for $friend to accept', friendDone: false);
    }
    if (!b.isActive) {
      return DuoInfo(text: 'Duo with $friend ended', friendDone: false);
    }
    final streak = _buddies.streak(b);
    final done = _buddies.friendDone(b, _selectedDay);
    final dayWord = streak == 1 ? 'day' : 'days';
    return DuoInfo(
      text: 'With $friend · $streak $dayWord duo streak${done ? ' · $friend ✓' : ''}',
      friendDone: done,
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

  Future<void> toggle(Habit habit) => _repo.toggleCompletion(habit, _selectedDay);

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
    _repo.removeListener(notifyListeners);
    _buddies.removeListener(notifyListeners);
    super.dispose();
  }
}
