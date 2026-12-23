// The iPhone-style time wheels:  flutter test
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/views/widgets/time_wheel.dart';

void main() {
  const evening = TimeOfDay(hour: 20, minute: 0);

  /// Opens the sheet; the returned list holds the answer once it is closed.
  Future<List<TimeOfDay?>> open(WidgetTester tester, Size size, {bool use24h = true}) async {
    // Before the size: only a change of the view makes MediaQuery read it again.
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = use24h;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
    final answers = <TimeOfDay?>[];
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => answers.add(await pickTime(c, initialTime: evening)),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return answers;
  }

  for (final (name, size) in [
    ('upright', const Size(393, 852)),
    ('small phone', const Size(320, 568)),
    ('on its side', const Size(852, 393)),
  ]) {
    testWidgets('$name: turning the wheels chooses another time', (tester) async {
      final answers = await open(tester, size);
      final wheels = find.byType(CupertinoPicker);
      expect(wheels, findsNWidgets(2)); // hour, minute

      await tester.drag(wheels.at(0), const Offset(0, 64), warnIfMissed: false); // earlier
      await tester.pumpAndSettle();
      await tester.drag(wheels.at(1), const Offset(0, -96), warnIfMissed: false); // later
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(answers.single!.hour, lessThan(20));
      expect(answers.single!.minute, inInclusiveRange(1, 10));
    });
  }

  testWidgets('has an AM/PM wheel when the phone uses 12 hours', (tester) async {
    final answers = await open(tester, const Size(393, 852), use24h: false);
    expect(find.byType(CupertinoPicker), findsNWidgets(3));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(answers, [evening]);
  });

  testWidgets('Cancel keeps the old time', (tester) async {
    final answers = await open(tester, const Size(393, 852));
    await tester.drag(find.byType(CupertinoPicker).first, const Offset(0, 64), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(answers, [null]);
  });
}
