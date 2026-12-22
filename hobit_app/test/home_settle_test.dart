// A finished habit waits for its animation, then moves down:  flutter test
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/viewmodels/home_viewmodel.dart';

Habit _habit(String id, int target) => Habit(
      id: id,
      ownerId: 'u1',
      title: id,
      targetValue: target,
      repeatDays: const [1, 2, 3, 4, 5, 6, 7],
      startDate: DateTime(2026),
      updatedAt: 0,
    );

class _FakeHabits extends ChangeNotifier with Fake implements HabitRepository {
  final _counts = <String, int>{};
  @override
  final habits = [_habit('a water', 3), _habit('b read', 1)];
  @override
  int countOn(String habitId, DateTime day) => _counts[habitId] ?? 0;
  @override
  bool isCompleted(String habitId, DateTime day) =>
      countOn(habitId, day) >= habits.firstWhere((h) => h.id == habitId).targetValue;
  @override
  Future<void> setCount(Habit habit, DateTime day, int count) async {
    _counts[habit.id] = count;
    notifyListeners();
  }
}

class _FakeBuddies extends ChangeNotifier with Fake implements BuddyRepository {}

void main() {
  testWidgets('counter habit moves down only after reaching its goal', (tester) async {
    final vm = HomeViewModel(_FakeHabits(), _FakeBuddies());
    final water = vm.dueHabits.first;
    expect(water.id, 'a water');

    await vm.increment(water);
    await vm.increment(water);
    await tester.pump(const Duration(seconds: 2));
    expect(vm.dueHabits.first.id, 'a water'); // 2 of 3: stays

    await vm.increment(water);
    expect(vm.isDone(water), isTrue);
    expect(vm.dueHabits.first.id, 'a water'); // animation still playing
    await tester.pump(HomeViewModel.settleDelay);
    expect(vm.dueHabits.last.id, 'a water');
    expect(vm.justMoved(water), isTrue);

    await vm.decrement(water);
    expect(vm.dueHabits.first.id, 'a water'); // back up at once
    await tester.pump(const Duration(seconds: 2));
    vm.dispose();
  });
}
