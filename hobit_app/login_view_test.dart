import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/data/repositories/auth_repository.dart';
import 'package:hobit/viewmodels/auth_viewmodel.dart';
import 'package:hobit/views/login_view.dart';
import 'package:provider/provider.dart';

/// Never touched: these tests only exercise the form validation.
class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

void main() {
  testWidgets('email error disappears once a valid address is typed', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthViewModel(AuthRepository(_FakeFirebaseAuth())),
        child: const MaterialApp(home: LoginView()),
      ),
    );
    const error = 'Please enter a valid email address';
    final email = find.byType(TextFormField).first;

    await tester.enterText(email, 'wrong-address');
    await tester.pump();
    expect(find.text(error), findsNothing); // no nagging before submit

    final button = find.text('Log in').first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(find.text(error), findsOneWidget);

    await tester.enterText(email, 'someone@example.com');
    await tester.pump();
    expect(find.text(error), findsNothing);
  });
}
