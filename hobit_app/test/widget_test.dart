// Unit tests for the pure logic (no Firebase needed):  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_dates.dart';
import 'package:hobit/core/habit_stats.dart';
import 'package:hobit/models/buddy.dart';
import 'package:hobit/models/habit.dart';

Habit _habit(String id, {List<int> days = const [1, 2, 3, 4, 5, 6, 7], DateTime? start}) =>
    Habit(
      id: id,
      ownerId: 'u1',
      title: id,
      repeatDays: days,
      startDate: start ?? DateTime(2026, 11, 1),
      updatedAt: 0,
    );

void main() {
  group('AppDates', () {
    test('key and parseKey round-trip', () {
      final d = DateTime(2026, 12, 5);
      expect(AppDates.key(d), '2026-12-05');
      expect(AppDates.parseKey('2026-12-05'), d);
    });

    test('startOfWeek returns Monday', () {
      // 16 Dec 2026 is a Wednesday
      expect(AppDates.startOfWeek(DateTime(2026, 12, 16)), DateTime(2026, 12, 14));
    });

    test('formatTime uses 12h clock', () {
      expect(AppDates.formatTime('20:00'), '8:00 PM');
      expect(AppDates.formatTime('00:05'), '12:05 AM');
    });
  });

  group('Habit', () {
    test('isDueOn respects repeat days and start date', () {
      final h = _habit('read', days: const [1, 3, 5], start: DateTime(2026, 12, 14));
      expect(h.isDueOn(DateTime(2026, 12, 14)), isTrue); // Monday
      expect(h.isDueOn(DateTime(2026, 12, 15)), isFalse); // Tuesday
      expect(h.isDueOn(DateTime(2026, 12, 7)), isFalse); // before start
    });

    test('scheduleLabel', () {
      expect(_habit('a').scheduleLabel, 'Every day');
      expect(_habit('b', days: const [1, 2, 3, 4, 5]).scheduleLabel, 'Weekdays');
    });
  });

  group('HabitStats', () {
    final habits = [_habit('a'), _habit('b')];

    test('status and streaks', () {
      final done = <String>{
        'a_2026-12-10', 'b_2026-12-10',
        'a_2026-12-11', 'b_2026-12-11',
        'a_2026-12-12', // b missing -> partial
        'a_2026-12-13', 'b_2026-12-13',
        'a_2026-12-14', 'b_2026-12-14',
      };
      bool isDone(String id, DateTime d) => done.contains('${id}_${AppDates.key(d)}');
      final stats = HabitStats(habits, isDone);

      expect(stats.status(DateTime(2026, 12, 12)), DayStatus.partial);
      expect(stats.status(DateTime(2026, 12, 13)), DayStatus.complete);
      // today (15th) not finished yet -> streak counts 13th and 14th
      expect(stats.currentStreak(DateTime(2026, 12, 15)), 2);
      expect(stats.bestStreak(DateTime(2026, 12, 15)), 2);
    });
  });

  group('Duo streak', () {
    test('counts days where both friends checked in', () {
      final b = Buddy(
        id: 'x',
        members: const ['me', 'leyla'],
        memberNames: const {'me': 'Duygu', 'leyla': 'Leyla'},
        habitTitle: 'Read',
        repeatDays: const [1, 2, 3, 4, 5, 6, 7],
        status: Buddy.active,
        invitedBy: 'me',
        checkins: const {
          '2026-12-18': {'me': true, 'leyla': true},
          '2026-12-19': {'me': true, 'leyla': false}, // breaks here
          '2026-12-20': {'me': true, 'leyla': true},
          '2026-12-21': {'me': true, 'leyla': true},
          '2026-12-22': {'me': true}, // today, Leyla not yet
        },
      );
      expect(b.streak(DateTime(2026, 12, 22)), 2);
      expect(b.otherUid('me'), 'leyla');
    });
  });

  group('Priority', () {
    test('labels', () {
      expect(HabitPriority.label(HabitPriority.high), 'High');
      expect(HabitPriority.label(HabitPriority.low), 'Low');
      expect(HabitPriority.label(HabitPriority.medium), 'Medium');
    });

    test('deleted habits are never due', () {
      final h = _habit('gone').copyWith(isDeleted: true);
      expect(h.isDueOn(DateTime(2026, 12, 21)), isFalse);
    });
  });
}
