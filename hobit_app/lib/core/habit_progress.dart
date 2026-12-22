import 'dart:math' as math;

/// Daily-goal rules for habits that need more than one tap
/// (for example 10 glasses of water, or 35 prayers a day).
///
/// A habit with a goal of 1 behaves exactly like the original check box.
class HabitProgress {
  HabitProgress._();

  /// Highest daily goal the app accepts.
  static const maxGoal = 99;

  /// The goal that is really used (stored values below 1 count as 1).
  static int goal(int targetValue) => math.max(1, math.min(maxGoal, targetValue));

  /// Keeps a counter between 0 and the goal.
  static int clampCount(int count, int targetValue) =>
      math.max(0, math.min(goal(targetValue), count));

  /// True when today's goal is complete.
  static bool reached(int count, int targetValue) => count >= goal(targetValue);

  /// 0.0 to 1.0, for progress rings and bars.
  static double fraction(int count, int targetValue) =>
      clampCount(count, targetValue) / goal(targetValue);

  /// True when the habit needs several taps a day.
  static bool isCounter(int targetValue) => goal(targetValue) > 1;
}
