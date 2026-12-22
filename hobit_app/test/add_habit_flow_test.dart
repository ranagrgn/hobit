// Creates a habit through the real two-step form and repository; only the
// database, cloud and notifications are faked.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_dates.dart';
import 'package:hobit/data/local/local_database.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/completion.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/services/notification_service.dart';
import 'package:hobit/viewmodels/add_habit_viewmodel.dart';
import 'package:hobit/views/add_habit/add_habit_view.dart';
import 'package:provider/provider.dart';

class _FakeDb extends Fake implements LocalDatabase {
  final habitRows = <String, Habit>{};
  final completionRows = <String, Completion>{};

  @override
  Future<List<Habit>> habits(String ownerId) async => habitRows.values.toList();
  @override
  Future<List<Completion>> completions(String ownerId) async =>
      completionRows.values.toList();
  @override
  Future<void> upsertHabit(Habit habit) async => habitRows[habit.id] = habit;
  @override
  Future<void> upsertCompletion(Completion c) async => completionRows[c.id] = c;
  @override
  Future<String?> getSetting(String ownerId, String key) async => null;
  @override
  Future<void> setSetting(String ownerId, String key, String? value) async {}
}

/// Offline cloud: every write fails, so nothing leaves the "phone".
class _OfflineRemote extends Fake implements FirestoreService {
  @override
  String newId() => 'h1';
  @override
  Future<void> upsertHabit(String uid, Habit habit) async => throw Exception('offline');
  @override
  Future<void> upsertCompletion(String uid, Completion c) async =>
      throw Exception('offline');
}

class _NoNotifications extends Fake implements NotificationService {
  @override
  Future<void> scheduleHabit(Habit habit) async {}
  @override
  Future<void> cancelHabit(String habitId) async {}
}

class _NoBuddies extends ChangeNotifier with Fake implements BuddyRepository {}

Future<HabitRepository> _openRepo() async {
  final db = _FakeDb();
  final repo = HabitRepository(
    local: db,
    remote: _OfflineRemote(),
    notifications: _NoNotifications(),
    settings: SettingsRepository(db),
    buddies: _NoBuddies(),
  );
  await repo.openForUser('u1');
  return repo;
}

void main() {
  group('Day selection', () {
    late AddHabitViewModel vm;
    setUp(() async => vm = AddHabitViewModel(await _openRepo(), _NoBuddies()));

    test('starts empty and tapping adds days', () {
      expect(vm.days, isEmpty);
      vm
        ..toggleDay(1)
        ..toggleDay(3)
        ..toggleDay(5);
      expect(vm.days, {1, 3, 5});
      expect(vm.daysPerWeekLabel, '3 days a week');
      vm.toggleDay(3);
      expect(vm.days, {1, 5});
    });

    test('switching from Every day to Pick days starts empty again', () {
      vm.setScheduleType(ScheduleType.everyDay);
      expect(vm.days.length, 7);
      vm.setScheduleType(ScheduleType.custom);
      expect(vm.days, isEmpty);
    });

    test('tapping Pick days again keeps the chosen days', () {
      vm
        ..toggleDay(2)
        ..setScheduleType(ScheduleType.custom);
      expect(vm.days, {2});
    });

    test('cannot be saved without a day', () async {
      expect(await vm.save(), isFalse);
      expect(vm.daysError, 'Choose at least one day');
    });
  });

  testWidgets('creates "Drink water", 10 times a day, on 3 days', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556); // iPhone size
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final repo = await _openRepo();
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AddHabitViewModel(repo, _NoBuddies()),
      child: const MaterialApp(home: AddHabitView()),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Drink water');
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '10'));
    await tester.tap(find.widgetWithText(ChoiceChip, '10'));
    await tester.pumpAndSettle();
    expect(find.text('10 times a day'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tap one day'), findsOneWidget);

    for (final day in [1, 3, 5]) {
      await tester.tap(find.text(AppDates.weekdayMedium[day - 1]));
    }
    await tester.pumpAndSettle();
    expect(find.text('3 days a week'), findsOneWidget);

    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    final saved = repo.habits.single;
    expect(saved.targetValue, 10);
    expect(saved.repeatDays, [1, 3, 5]);
  });

  test('counter: done only at 10 of 10, minus undoes it', () async {
    final repo = await _openRepo();
    final today = AppDates.today();
    await repo.saveHabit(Habit(
      id: 'water',
      ownerId: 'u1',
      title: 'Drink water',
      targetValue: 10,
      repeatDays: const [1, 2, 3, 4, 5, 6, 7],
      startDate: today,
      updatedAt: 0,
    ));
    final water = repo.habitById('water')!;

    for (var i = 1; i <= 9; i++) {
      await repo.setCount(water, today, i);
    }
    expect(repo.countOn('water', today), 9);
    expect(repo.isCompleted('water', today), isFalse);
    await repo.setCount(water, today, 10);
    expect(repo.isCompleted('water', today), isTrue);
    await repo.setCount(water, today, 9);
    expect(repo.isCompleted('water', today), isFalse);
    await repo.setCount(water, today, 0);
    expect(repo.countOn('water', today), 0);
  });
}
