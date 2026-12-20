import 'package:flutter/foundation.dart';

import '../core/app_dates.dart';
import '../data/repositories/habit_repository.dart';
import '../models/habit.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final HabitRepository _repo;
  DateTime _selectedDay = AppDates.today();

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
    final list = _repo.habits.where((h) => h.isDueOn(_selectedDay)).toList();
    list.sort((a, b) {
      // unfinished first, then alphabetical
      final da = isDone(a) ? 1 : 0;
      final db = isDone(b) ? 1 : 0;
      if (da != db) return da - db;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return list;
  }

  bool isDone(Habit h) => _repo.isCompleted(h.id, _selectedDay);

  int get doneCount => dueHabits.where(isDone).length;
  int get dueCount => dueHabits.length;
  double get progress => dueCount == 0 ? 0 : doneCount / dueCount;

  String get progressTitle =>
      dueCount == 0 ? 'No habits today' : '$doneCount of $dueCount habits';

  String get progressMessage {
    if (dueCount == 0) return 'Enjoy the rest, or add a new habit.';
    if (isFuture) return 'Plan ahead. You can check these off on the day.';
    if (doneCount == dueCount) return 'All done. Small steps, lasting change.';
    if (doneCount == 0) return isToday ? 'A fresh start. Pick one to begin.' : 'Nothing checked this day.';
    return "You're showing up. Keep going.";
  }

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

  Future<void> refresh() => _repo.syncNow();

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}
