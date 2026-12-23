// Widget tests for the counter on the habit row (no Firebase needed):  flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/views/widgets/habit_tile.dart';

final _water = Habit(
  id: 'water',
  ownerId: 'u1',
  title: 'Drink water',
  targetValue: 10,
  repeatDays: const [1, 2, 3, 4, 5, 6, 7],
  startDate: DateTime(2026, 11, 1),
  updatedAt: 0,
);

Widget _app({
  required int target,
  required int count,
  VoidCallback? onToggle,
  VoidCallback? onIncrement,
  VoidCallback? onDecrement,
}) =>
    MaterialApp(
      home: Scaffold(
        body: HabitTile(
          habit: _water,
          done: count >= target,
          target: target,
          count: count,
          onToggle: onToggle ?? () {},
          onIncrement: onIncrement,
          onDecrement: onDecrement,
        ),
      ),
    );

void main() {
  testWidgets('counter habit shows "4 / 10 today" and a progress ring', (tester) async {
    await tester.pumpWidget(_app(target: 10, count: 4));
    await tester.pumpAndSettle();

    expect(find.text('4 / 10 today'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('tapping the row adds one and does not toggle', (tester) async {
    var adds = 0;
    var toggles = 0;
    await tester.pumpWidget(_app(
      target: 10,
      count: 4,
      onIncrement: () => adds++,
      onToggle: () => toggles++,
    ));

    await tester.tap(find.text('Drink water'));
    await tester.pump();

    expect(adds, 1);
    expect(toggles, 0);
  });

  testWidgets('the "Add 1" button adds one', (tester) async {
    var adds = 0;
    await tester.pumpWidget(_app(target: 10, count: 4, onIncrement: () => adds++));
    await tester.tap(find.text('Add 1'));
    expect(adds, 1);
  });

  testWidgets('the minus button removes one, and only shows when count > 0', (tester) async {
    var removes = 0;
    await tester.pumpWidget(_app(target: 10, count: 0, onDecrement: () => removes++));
    expect(find.byTooltip('Remove one'), findsNothing);

    await tester.pumpWidget(_app(target: 10, count: 3, onDecrement: () => removes++));
    await tester.tap(find.byTooltip('Remove one'));
    await tester.pump();

    expect(removes, 1);
  });

  testWidgets('goal reached shows a check mark', (tester) async {
    await tester.pumpWidget(_app(target: 10, count: 10));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('10 / 10 today'), findsOneWidget);
  });

  testWidgets('a simple habit (goal 1) still toggles with one tap', (tester) async {
    var toggles = 0;
    await tester.pumpWidget(_app(target: 1, count: 0, onToggle: () => toggles++));

    await tester.tap(find.text('Drink water'));
    await tester.pump();

    expect(toggles, 1);
    expect(find.textContaining('today'), findsNothing);
  });
}
