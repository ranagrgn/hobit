// Habits on a fixed date: every month (credit card on the 20th) or one time
// (a doctor's appointment). Only the database, cloud and notifications are faked.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_dates.dart';
import 'package:hobit/core/habit_stats.dart';
import 'package:hobit/data/local/local_database.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/completion.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/services/notification_service.dart';
import 'package:hobit/viewmodels/add_habit_viewmodel.dart';
import 'package:hobit/viewmodels/home_viewmodel.dart';
import 'package:hobit/views/add_habit/add_habit_view.dart';
import 'package:provider/provider.dart';

class _Db extends Fake implements LocalDatabase {
  final rows = <String, Habit>{};
  @override
  Future<List<Habit>> habits(String ownerId) async => rows.values.toList();
  @override
  Future<List<Completion>> completions(String ownerId) async => [];
  @override
  Future<void> upsertHabit(Habit habit) async => rows[habit.id] = habit;
  @override
  Future<String?> getSetting(String ownerId, String key) async => null;
}

class _Offline extends Fake implements FirestoreService {
  int _next = 0;
  @override
  String newId() => 'new${_next++}';
  @override
  Future<void> upsertHabit(String uid, Habit habit) async => throw Exception('offline');
}

class _Notifications extends Fake implements NotificationService {
  @override
  Future<void> scheduleHabit(Habit habit) async {}
  @override
  Future<void> cancelHabit(String habitId) async {}
}

class _Buddies extends ChangeNotifier with Fake implements BuddyRepository {}

Future<HabitRepository> _openRepo() async {
  final db = _Db();
  final repo = HabitRepository(
    local: db,
    remote: _Offline(),
    notifications: _Notifications(),
    settings: SettingsRepository(db),
    buddies: _Buddies(),
  );
  await repo.openForUser('u1');
  return repo;
}

Habit _monthly(int day, {DateTime? start}) => Habit(
      id: 'card',
      ownerId: 'u1',
      title: 'Pay the credit card',
      repeat: HabitRepeat.monthly,
      monthDay: day,
      repeatDays: const [],
      reminderEnabled: true,
      reminderTime: '09:00',
      startDate: start ?? DateTime(2026, 12, 22),
      updatedAt: 1,
    );

Habit _once(DateTime day) => Habit(
      id: 'doctor',
      ownerId: 'u1',
      title: 'Doctor',
      repeat: HabitRepeat.once,
      repeatDays: const [],
      reminderEnabled: true,
      reminderTime: '09:00',
      startDate: day,
      updatedAt: 1,
    );

List<String> _dueDays(Habit h, DateTime from, int days) => [
      for (var i = 0; i < days; i++)
        if (h.isDueOn(AppDates.addDays(from, i))) AppDates.key(AppDates.addDays(from, i)),
    ];

void main() {
  group('Due days', () {
    test('monthly on the 20th, never before the start date', () {
      expect(_dueDays(_monthly(20), DateTime(2026, 12, 1), 100),
          ['2027-01-20', '2027-02-20']);
    });

    test('monthly on the 31st uses the last day of shorter months', () {
      expect(_dueDays(_monthly(31), DateTime(2026, 12, 1), 151),
          ['2026-12-31', '2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30']);
      expect(_monthly(30).isDueOn(DateTime(2028, 2, 29)), isTrue); // leap year
    });

    test('one time is due on its day only', () {
      expect(_dueDays(_once(DateTime(2026, 12, 28)), DateTime(2026, 12, 1), 400), ['2026-12-28']);
    });

    test('nextDueDate finds every month and ends for a past one-time habit', () {
      final h = _monthly(31, start: DateTime(2026, 1, 31));
      expect(h.nextDueDate(DateTime(2027, 2, 1)), DateTime(2027, 2, 28));
      expect(h.nextDueDate(DateTime(2027, 3, 1)), DateTime(2027, 3, 31));
      final doctor = _once(DateTime(2026, 12, 28));
      expect(doctor.nextDueDate(DateTime(2026, 1, 1)), DateTime(2026, 12, 28));
      expect(doctor.nextDueDate(DateTime(2026, 12, 29)), isNull);
    });

    test('labels', () {
      expect(_monthly(20).subtitle, 'Monthly on the 20th · 9:00 AM');
      expect(_once(DateTime(2026, 12, 28)).scheduleLabel, 'Mon, 28 Dec 2026');
      expect([1, 2, 3, 11, 12, 13, 21, 22, 23, 31].map(AppDates.ordinal).join(' '),
          '1st 2nd 3rd 11th 12th 13th 21st 22nd 23rd 31st');
    });
  });

  test('days without a due habit do not break the streak', () {
    final done = {'2026-11-20', '2026-12-20'};
    final stats = HabitStats(
      [_monthly(20, start: DateTime(2026, 11, 1))],
      (_, d) => done.contains(AppDates.key(d)),
    );
    expect(stats.currentStreak(DateTime(2026, 12, 22)), 2);
    expect(stats.status(DateTime(2026, 12, 19)), DayStatus.noHabits);
    expect(stats.status(DateTime(2026, 12, 20)), DayStatus.complete);
    expect(stats.weekSoFar(DateTime(2026, 12, 20)), (done: 1, due: 1));
  });

  group('Reminders', () {
    test('monthly: the next three real dates, short months included', () {
      expect(NotificationService.upcomingReminders(_monthly(31), DateTime(2027, 1, 31, 10)), [
        DateTime(2027, 2, 28, 9),
        DateTime(2027, 3, 31, 9),
        DateTime(2027, 4, 30, 9),
      ]);
    });

    test('one time: once, and nothing after it has passed', () {
      final h = _once(DateTime(2026, 12, 28));
      expect(NotificationService.upcomingReminders(h, DateTime(2026, 12, 28, 8)),
          [DateTime(2026, 12, 28, 9)]);
      expect(NotificationService.upcomingReminders(h, DateTime(2026, 12, 28, 9, 1)), isEmpty);
    });
  });

  group('Stored data', () {
    test('survives the phone database and Firestore', () {
      for (final h in [_monthly(20), _once(DateTime(2026, 12, 28))]) {
        for (final copy in [
          Habit.fromDb(h.toDb()),
          Habit.fromFirestore(h.id, 'u1', h.toFirestore()),
        ]) {
          expect(copy.repeat, h.repeat);
          expect(copy.monthDay, h.monthDay);
          expect(copy.scheduleLabel, h.scheduleLabel);
        }
      }
    });

    test('habits saved by older versions stay weekly', () {
      final old = _monthly(1).copyWith(repeat: HabitRepeat.weekly, repeatDays: [1, 3]);
      final row = old.toDb()
        ..remove('repeat_type')
        ..remove('month_day');
      final doc = old.toFirestore()
        ..remove('repeat')
        ..remove('monthDay');
      for (final h in [Habit.fromDb(row), Habit.fromFirestore('x', 'u1', doc)]) {
        expect(h.repeat, HabitRepeat.weekly);
        expect(h.scheduleLabel, 'Mon, Wed');
      }
    });
  });

  test('"Coming up" lists waiting habits, soonest first', () async {
    final repo = await _openRepo();
    final today = AppDates.today();
    final soon = AppDates.addDays(today, 6);
    Habit once(String id, DateTime day) =>
        Habit.fromDb({..._once(day).toDb(), 'id': id});
    for (final h in [
      once('doctor', soon),
      _monthly(AppDates.addDays(today, 3).day, start: today),
      once('today', today),
      once('past', AppDates.addDays(today, -2)),
    ]) {
      await repo.saveHabit(h);
    }
    final vm = HomeViewModel(repo, _Buddies());
    expect(vm.comingUp.map((e) => e.habit.id), ['card', 'doctor']);
    vm.selectDay(soon);
    expect(vm.comingUp, isEmpty);
    expect(vm.dueHabits.map((h) => h.id), contains('doctor'));
  });

  test('changing a weekly habit to one time and back keeps its start date', () async {
    final repo = await _openRepo();
    final start = AppDates.addDays(AppDates.today(), -30);
    await repo.saveHabit(Habit(
      id: 'run',
      ownerId: 'u1',
      title: 'Run',
      repeatDays: const [1],
      startDate: start,
      updatedAt: 1,
    ));
    final vm = AddHabitViewModel(repo, _Buddies(), existing: repo.habitById('run'))
      ..setScheduleType(ScheduleType.once);
    expect(vm.onceDate, AppDates.today());
    vm
      ..setScheduleType(ScheduleType.custom)
      ..toggleDay(2);
    expect(await vm.save(), isTrue);
    expect(repo.habitById('run')!.startDate, start);
    expect(repo.habitById('run')!.repeatDays, [2]);
  });

  test('a duo habit stays weekly', () async {
    final duo = _monthly(1).copyWith(
        repeat: HabitRepeat.weekly, repeatDays: [1], buddyId: 'b1');
    expect(AddHabitViewModel(await _openRepo(), _Buddies(), existing: duo).canUseDates, isFalse);
  });

  group('The form', () {
    for (final onItsSide in [false, true]) {
      final how = onItsSide ? 'on its side' : 'upright';

      Future<HabitRepository> openStepTwo(WidgetTester tester, String title) async {
        tester.view.physicalSize = onItsSide ? const Size(2556, 1179) : const Size(1179, 2556);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final repo = await _openRepo();
        await tester.pumpWidget(ChangeNotifierProvider(
          create: (_) => AddHabitViewModel(repo, _Buddies()),
          child: const MaterialApp(home: AddHabitView()),
        ));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, title);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        return repo;
      }

      testWidgets('credit card on the 20th of every month, $how', (tester) async {
        final repo = await openStepTwo(tester, 'Pay the credit card');
        await tester.tap(find.text('Every month'));
        await tester.pumpAndSettle();
        expect(find.text('Mon'), findsNothing);
        expect(find.textContaining('friend'), findsNothing);
        await tester.tap(find.textContaining('On the '));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('20'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('20'));
        await tester.pumpAndSettle();
        expect(find.text('On the 20th'), findsOneWidget);
        await tester.tap(find.text('Save habit'));
        await tester.pumpAndSettle();
        final h = repo.habits.single;
        expect((h.repeat, h.monthDay, h.repeatDays.length), (HabitRepeat.monthly, 20, 0));
      });

      testWidgets('an appointment tomorrow, one time, $how', (tester) async {
        final repo = await openStepTwo(tester, 'Doctor');
        await tester.tap(find.text('One time'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();
        final tomorrow = AppDates.addDays(AppDates.today(), 1);
        if (tomorrow.month != AppDates.today().month) {
          await tester.tap(find.byTooltip('Next month'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('${tomorrow.day}'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text(AppDates.longDate(tomorrow)), findsOneWidget);
        await tester.tap(find.text('Save habit'));
        await tester.pumpAndSettle();
        final h = repo.habits.single;
        expect((h.repeat, h.startDate), (HabitRepeat.once, tomorrow));
      });
    }
  });
}
