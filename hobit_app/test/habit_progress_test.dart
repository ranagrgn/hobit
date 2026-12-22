// Unit tests for counter habits (10 glasses of water, 35 prayers):  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/habit_progress.dart';
import 'package:hobit/models/buddy.dart';

void main() {
  group('HabitProgress', () {
    test('goal is at least 1 and at most 99', () {
      expect(HabitProgress.goal(0), 1);
      expect(HabitProgress.goal(-4), 1);
      expect(HabitProgress.goal(10), 10);
      expect(HabitProgress.goal(500), 99);
    });

    test('count stays between 0 and the goal', () {
      expect(HabitProgress.clampCount(-1, 10), 0);
      expect(HabitProgress.clampCount(4, 10), 4);
      expect(HabitProgress.clampCount(11, 10), 10);
      expect(HabitProgress.clampCount(40, 35), 35);
    });

    test('reached only at the goal', () {
      expect(HabitProgress.reached(9, 10), isFalse);
      expect(HabitProgress.reached(10, 10), isTrue);
      expect(HabitProgress.reached(1, 1), isTrue);
      expect(HabitProgress.reached(0, 1), isFalse);
    });

    test('fraction for the progress ring', () {
      expect(HabitProgress.fraction(0, 10), 0);
      expect(HabitProgress.fraction(5, 10), 0.5);
      expect(HabitProgress.fraction(35, 35), 1);
      expect(HabitProgress.fraction(99, 10), 1);
    });

    test('isCounter', () {
      expect(HabitProgress.isCounter(1), isFalse);
      expect(HabitProgress.isCounter(2), isTrue);
    });
  });

  group('Buddy goal', () {
    Map<String, dynamic> doc([Object? target]) => {
          'members': ['a', 'b'],
          'memberNames': {'a': 'Leyla', 'b': 'Duygu'},
          'habitTitle': 'Drink water',
          'repeatDays': [1, 2, 3, 4, 5, 6, 7],
          'status': 'pending',
          'invitedBy': 'a',
          'checkins': <String, dynamic>{},
          'targetValue': ?target,
        };

    test('is read from the invitation', () {
      expect(Buddy.fromFirestore('x', doc(10)).targetValue, 10);
    });

    test('defaults to 1 for invitations made before counters existed', () {
      expect(Buddy.fromFirestore('x', doc()).targetValue, 1);
    });
  });
}
