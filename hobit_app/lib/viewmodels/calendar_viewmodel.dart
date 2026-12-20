import 'package:flutter/foundation.dart';

import '../core/app_dates.dart';
import '../core/habit_stats.dart';
import '../data/repositories/habit_repository.dart';

class CalendarViewModel extends ChangeNotifier {
  CalendarViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final HabitRepository _repo;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  DateTime get month => _month;
  DateTime get today => AppDates.today();

  String get monthTitle =>
      '${AppDates.monthNames[_month.month - 1]} ${_month.year}';

  bool get isCurrentMonth =>
      _month.year == today.year && _month.month == today.month;

  /// Cells for a Monday-first grid; `null` = empty leading cell.
  List<DateTime?> get cells {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1;
    return [
      ...List<DateTime?>.filled(leading, null),
      for (var d = 1; d <= daysInMonth; d++) DateTime(_month.year, _month.month, d),
    ];
  }

  DayStatus statusOf(DateTime day) {
    if (day.isAfter(today)) return DayStatus.noHabits;
    return _repo.stats.status(day);
  }

  bool isToday(DateTime day) => AppDates.isSameDay(day, today);

  /// Days in the visible month (up to today) where every due habit was done.
  int get perfectDays {
    final stats = _repo.stats;
    var count = 0;
    for (final d in cells.whereType<DateTime>()) {
      if (d.isAfter(today)) break;
      if (stats.status(d) == DayStatus.complete) count++;
    }
    return count;
  }

  void previousMonth() {
    _month = DateTime(_month.year, _month.month - 1);
    notifyListeners();
  }

  void nextMonth() {
    _month = DateTime(_month.year, _month.month + 1);
    notifyListeners();
  }

  void goToToday() {
    _month = DateTime(today.year, today.month);
    notifyListeners();
  }

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}
