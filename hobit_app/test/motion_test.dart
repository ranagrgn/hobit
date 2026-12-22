// Colours stay readable, and animations play only when they should.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_colors.dart';
import 'package:hobit/views/widgets/celebration.dart';
import 'package:hobit/views/widgets/motion.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

Widget _app(Widget child, {bool still = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: child,
  ),
);

void main() {
  test('text is readable on every colour', () {
    expect(_contrast(AppColors.primary, Colors.white), greaterThan(4.5));
    expect(_contrast(AppColors.primary, AppColors.background), greaterThan(4.5));
    expect(_contrast(AppColors.primary, AppColors.sage), greaterThan(4));
    for (final c in AppColors.cardGradient) {
      expect(_contrast(Colors.white, c), greaterThan(4.5));
    }
    for (final pair in AppColors.colorPairs) {
      expect(_contrast(AppColors.textPrimary, pair.fill), greaterThan(7));
      expect(_contrast(AppColors.textSecondary, pair.fill), greaterThan(4.5));
      // Outlines and icons.
      expect(_contrast(pair.ink, Colors.white), greaterThan(3));
      expect(_contrast(pair.ink, pair.fill), greaterThan(3));
    }
  });

  testWidgets('confetti only for checking off the last habit', (tester) async {
    final today = DateTime(2026, 12, 22);
    Future<bool> celebrates(
      (DateTime, int, int) from,
      (DateTime, int, int) to, {
      bool still = false,
    }) async {
      for (final (day, done, due) in [from, to]) {
        await tester.pumpWidget(
          _app(
            still: still,
            DayCelebration(day: day, done: done, due: due, child: const SizedBox()),
          ),
        );
      }
      final running = tester.hasRunningAnimations;
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      return running;
    }

    expect(await celebrates((today, 2, 3), (today, 3, 3)), isTrue);
    expect(await celebrates((today, 1, 3), (today, 2, 3)), isFalse);
    expect(await celebrates((today, 0, 0), (today, 3, 3)), isFalse); // data loaded
    expect(await celebrates((today, 2, 3), (today, 2, 2)), isFalse); // habit deleted
    expect(await celebrates((DateTime(2026, 12, 21), 2, 3), (today, 3, 3)), isFalse);
    expect(await celebrates((today, 2, 3), (today, 3, 3), still: true), isFalse);
  });

  testWidgets('with reduced motion everything is in place at once', (tester) async {
    await tester.pumpWidget(
      _app(
        still: true,
        TabPages(
          index: 0,
          children: [
            Appear(order: 5, child: CountUp(value: 40, builder: (_, v) => Text('${v.round()}'))),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('40'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    final opacity = find.descendant(of: find.byType(Appear), matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity).opacity, 1);
  });

  testWidgets('"Reduce Motion" on the iPhone is respected', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      reduceMotion: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    late bool still;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => RespectReduceMotion(child: child!),
        home: Builder(
          builder: (context) {
            still = context.isStill;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(still, isTrue);
  });
}
