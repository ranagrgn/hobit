import 'package:flutter/foundation.dart';

import '../core/app_dates.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../models/avatar.dart';

class DayBar {
  const DayBar({required this.label, required this.done, required this.due, required this.isFuture});

  final String label;
  final int done;
  final int due;
  final bool isFuture;
}

class ProgressViewModel extends ChangeNotifier {
  ProgressViewModel(this._repo, this._buddies) {
    _repo.addListener(notifyListeners);
    _buddies.addListener(notifyListeners);
  }

  final HabitRepository _repo;
  final BuddyRepository _buddies;

  /// Active duo streaks: (habit title, friend name and avatar, streak, friend done today).
  List<({String title, String friend, Avatar? avatar, int streak, bool friendToday})> get duos => [
        for (final b in _buddies.activeBuddies)
          (
            title: b.habitTitle,
            friend: _buddies.friendName(b),
            avatar: _buddies.friendAvatar(b),
            streak: _buddies.streak(b),
            friendToday: _buddies.friendDone(b, AppDates.today()),
          ),
      ];

  DateTime get _today => AppDates.today();
  DateTime get _monday => AppDates.startOfWeek(_today);

  String get weekRange => AppDates.weekRange(_monday);

  ({int done, int due}) get _week => _repo.stats.weekSoFar(_today);

  int get weekDone => _week.done;
  int get weekDue => _week.due;

  int get weekPercent => weekDue == 0 ? 0 : ((weekDone / weekDue) * 100).round();

  String get weekCaption => weekDue == 0
      ? 'No habits due yet this week'
      : '$weekDone of $weekDue habits due so far';

  List<DayBar> get bars {
    final stats = _repo.stats;
    return List.generate(7, (i) {
      final day = AppDates.addDays(_monday, i);
      final future = day.isAfter(_today);
      return DayBar(
        label: AppDates.weekdayShort[i],
        done: future ? 0 : stats.doneCount(day),
        due: stats.dueCount(day),
        isFuture: future,
      );
    });
  }

  int get chartMax {
    final m = bars.fold<int>(0, (acc, b) => b.due > acc ? b.due : acc);
    return m < 3 ? 3 : m;
  }

  int get currentStreak => _repo.stats.currentStreak(_today);
  int get bestStreak => _repo.stats.bestStreak(_today);

  String dayLabel(int n) => n == 1 ? '1 day' : '$n days';

  String get encouragementTitle {
    if (weekDue == 0) return 'Ready when you are.';
    if (weekPercent >= 80) return 'Progress, not perfection.';
    if (weekPercent >= 40) return 'You are building momentum.';
    return 'Every day is a new start.';
  }

  String get encouragementBody {
    if (weekDue == 0) return 'Add a habit to start tracking your week.';
    if (weekPercent >= 80) {
      return 'You have checked in on most days this week. Keep your momentum going.';
    }
    if (weekPercent >= 40) return 'Half way there. One small step today keeps the chain going.';
    return 'Pick the easiest habit on your list and do just that one today.';
  }

  bool get hasHabits => _repo.habits.isNotEmpty;

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    _buddies.removeListener(notifyListeners);
    super.dispose();
  }
}
