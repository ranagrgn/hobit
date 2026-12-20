import '../models/habit.dart';
import 'app_dates.dart';

enum DayStatus { noHabits, missed, partial, complete }

/// Pure calculations used by Home, Calendar and Progress screens.
/// Kept free of Flutter/Firebase so it can be unit-tested.
class HabitStats {
  HabitStats(this.habits, this.isCompleted);

  final List<Habit> habits;
  final bool Function(String habitId, DateTime day) isCompleted;

  int dueCount(DateTime day) => habits.where((h) => h.isDueOn(day)).length;

  int doneCount(DateTime day) =>
      habits.where((h) => h.isDueOn(day) && isCompleted(h.id, day)).length;

  DayStatus status(DateTime day) {
    final due = dueCount(day);
    if (due == 0) return DayStatus.noHabits;
    final done = doneCount(day);
    if (done == due) return DayStatus.complete;
    if (done > 0) return DayStatus.partial;
    return DayStatus.missed;
  }

  DateTime? get _earliestStart {
    if (habits.isEmpty) return null;
    return habits
        .map((h) => h.startDate)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  /// Consecutive days (ending today, or yesterday if today is not finished
  /// yet) on which every due habit was completed. Days with no due habits do
  /// not break the streak.
  int currentStreak(DateTime today) {
    final earliest = _earliestStart;
    if (earliest == null) return 0;
    var day = AppDates.dateOnly(today);
    if (status(day) != DayStatus.complete) day = AppDates.addDays(day, -1);
    var streak = 0;
    while (!day.isBefore(earliest)) {
      final s = status(day);
      if (s == DayStatus.complete) {
        streak++;
      } else if (s != DayStatus.noHabits) {
        break;
      }
      day = AppDates.addDays(day, -1);
    }
    return streak;
  }

  int bestStreak(DateTime today) {
    final earliest = _earliestStart;
    if (earliest == null) return 0;
    final end = AppDates.dateOnly(today);
    var best = 0;
    var run = 0;
    for (var day = earliest; !day.isAfter(end); day = AppDates.addDays(day, 1)) {
      final s = status(day);
      if (s == DayStatus.complete) {
        run++;
        if (run > best) best = run;
      } else if (s != DayStatus.noHabits && !AppDates.isSameDay(day, end)) {
        run = 0; // an unfinished *today* does not reset the run
      }
    }
    return best;
  }

  /// Completion rate for the week containing [today], counting only days up
  /// to and including today.
  ({int done, int due}) weekSoFar(DateTime today) {
    final monday = AppDates.startOfWeek(today);
    var done = 0;
    var due = 0;
    for (var i = 0; i < 7; i++) {
      final day = AppDates.addDays(monday, i);
      if (day.isAfter(today)) break;
      due += dueCount(day);
      done += doneCount(day);
    }
    return (done: done, due: due);
  }
}
