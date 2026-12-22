import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/views/intro_view.dart';

const _headline = 'Never forget a habit again.';

Future<void> _open(WidgetTester tester, {bool play = true, bool still = false, Size? size}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size ?? const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: IntroGate(play: play, child: const Scaffold(body: Text('login'))),
      ),
    ),
  ));
}

/// Moves time forward in frames; the background never settles on its own.
Future<void> _run(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('plays the story, waits for the button, then shows the login', (tester) async {
    await _open(tester);
    await _run(tester, 2);
    expect(find.bySemanticsLabel('So much to remember.'), findsOneWidget);
    expect(find.text('Get started'), findsNothing);

    await _run(tester, 20);
    expect(find.bySemanticsLabel(_headline), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tester.tap(find.text('Get started'));
    await _run(tester, 1.2);
    expect(find.byType(IntroView), findsNothing);
    expect(find.text('login'), findsOneWidget);
  });

  testWidgets('can be skipped', (tester) async {
    await _open(tester);
    await _run(tester, 1.5);
    await tester.tap(find.text('Skip'));
    await _run(tester, 1.2);
    expect(find.byType(IntroView), findsNothing);
  });

  testWidgets('is not shown when it should not play', (tester) async {
    await _open(tester, play: false);
    expect(find.byType(IntroView), findsNothing);
  });

  testWidgets('stands still with reduced motion', (tester) async {
    await _open(tester, still: true);
    await tester.pumpAndSettle(); // would time out if anything kept moving
    expect(find.bySemanticsLabel(_headline), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.byType(IntroView), findsNothing);
  });

  testWidgets('fits small and landscape screens', (tester) async {
    for (final size in const [Size(320, 568), Size(568, 320), Size(844, 390), Size(1024, 1366)]) {
      await tester.pumpWidget(const SizedBox());
      await _open(tester, size: size);
      await _run(tester, 10); // an overflow would fail the test
      expect(find.text('Get started').hitTestable(), findsOneWidget);
    }
  });
}
