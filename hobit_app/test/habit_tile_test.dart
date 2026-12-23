// Widget tests for the completion animation (no Firebase needed):  flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/views/widgets/habit_tile.dart';

final _habit = Habit(
  id: 'read',
  ownerId: 'u1',
  title: 'Read 10 pages',
  repeatDays: const [1, 2, 3, 4, 5, 6, 7],
  startDate: DateTime(2026, 11, 1),
  updatedAt: 0,
);

Widget _app({required bool done, bool animateIn = false, VoidCallback? onToggle}) => MaterialApp(
      home: Scaffold(
        body: HabitTile(
          habit: _habit,
          done: done,
          animateIn: animateIn,
          onToggle: onToggle ?? () {},
        ),
      ),
    );

/// The tile's own fade (the app and routes have FadeTransitions too).
FadeTransition _tileFade(WidgetTester tester) => tester.widget<FadeTransition>(
      find.descendant(of: find.byType(HabitTile), matching: find.byType(FadeTransition)).first,
    );

void main() {
  testWidgets('tapping the tile calls onToggle', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(done: false, onToggle: () => taps++));
    await tester.tap(find.text('Read 10 pages'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('completing a habit plays the pop animation and finishes', (tester) async {
    await tester.pumpWidget(_app(done: false));
    expect(find.byIcon(Icons.check), findsNothing);

    await tester.pumpWidget(_app(done: true));
    await tester.pump(const Duration(milliseconds: 100)); // animation is running
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.pumpAndSettle(); // must end, not loop forever
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('animateIn starts transparent and ends fully visible', (tester) async {
    await tester.pumpWidget(_app(done: true, animateIn: true));
    expect(_tileFade(tester).opacity.value, lessThan(1.0));

    await tester.pumpAndSettle();
    expect(_tileFade(tester).opacity.value, 1.0);
  });

  testWidgets('without animateIn the tile is visible at once', (tester) async {
    await tester.pumpWidget(_app(done: false));
    expect(_tileFade(tester).opacity.value, 1.0);
  });
}
