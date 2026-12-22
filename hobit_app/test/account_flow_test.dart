// Registering, verifying the email address and resetting the password, with a
// fake account service instead of Firebase.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/password_rules.dart';
import 'package:hobit/data/remote/buddy_service.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/auth_repository.dart';
import 'package:hobit/data/repositories/avatar_repository.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/services/notification_service.dart';
import 'package:hobit/viewmodels/auth_viewmodel.dart';
import 'package:hobit/views/auth_gate.dart';
import 'package:hobit/views/forgot_password_view.dart';
import 'package:hobit/views/intro_view.dart';
import 'package:hobit/views/login_view.dart';
import 'package:hobit/views/verify_email_view.dart';
import 'package:provider/provider.dart';

class _FakeAuth extends Fake implements AuthRepository {
  final users = StreamController<AppUser?>.broadcast();
  final sent = <String>[];
  AppUser? user;
  bool linkOpened = false;
  String? failWith;

  void _maybeFail() {
    if (failWith != null) throw FirebaseAuthException(code: failWith!);
  }

  void _set(AppUser? u) {
    user = u;
    users.add(u);
  }

  @override
  AppUser? get currentUser => user;

  @override
  Stream<AppUser?> authStateChanges() => users.stream;

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _maybeFail();
    // Firebase reports the user before the name has been saved.
    _set(AppUser(uid: 'u1', email: email, emailVerified: false, hasPassword: true));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    _set(AppUser(
        uid: 'u1', email: email, displayName: name, emailVerified: false, hasPassword: true));
  }

  @override
  Future<void> sendEmailVerification() async {
    _maybeFail();
    sent.add('verify ${user!.email}');
  }

  @override
  Future<bool> refreshEmailVerified() async => linkOpened;

  @override
  Future<void> sendPasswordReset(String email) async {
    _maybeFail();
    sent.add('reset ${email.trim()}');
  }

  @override
  Future<void> signOut() async => _set(null);
}

class _FakeBuddies extends ChangeNotifier implements BuddyRepository {
  String? saved;
  String? problem;

  @override
  Future<void> setNickname(String text) async {
    if (problem != null) throw BuddyException(problem!);
    saved = text;
  }

  @override
  void openForUser(AppUser me) {}

  @override
  void closeSession() {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeHabits extends ChangeNotifier implements HabitRepository {
  @override
  Future<void> openForUser(String uid) async {}

  @override
  Future<void> closeSession() async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeFirestore extends Fake implements FirestoreService {
  @override
  Future<void> upsertUserProfile(AppUser user) async {}
  @override
  Future<String?> fetchAvatar(String uid) async => null;
}

class _FakeSettings extends Fake implements SettingsRepository {
  @override
  Future<String?> avatar(String uid) async => null;
}

class _FakeNotifications extends Fake implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation i) => Future<bool>.value(true);
}

void main() {
  late _FakeAuth auth;
  late _FakeBuddies buddies;
  late AuthViewModel vm;

  setUp(() {
    auth = _FakeAuth();
    buddies = _FakeBuddies();
    vm = AuthViewModel(auth);
  });

  Future<void> pump(WidgetTester tester, Widget home) => tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthRepository>.value(value: auth),
            Provider<FirestoreService>.value(value: _FakeFirestore()),
            Provider<NotificationService>.value(value: _FakeNotifications()),
            ChangeNotifierProvider<BuddyRepository>.value(value: buddies),
            ChangeNotifierProvider<HabitRepository>.value(value: _FakeHabits()),
            ChangeNotifierProvider(
              create: (_) => AvatarRepository(
                settings: _FakeSettings(),
                remote: _FakeFirestore(),
                buddies: buddies,
              ),
            ),
            ChangeNotifierProvider(create: (_) => vm),
          ],
          child: MaterialApp(home: home),
        ),
      );

  Future<void> skipIntro(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(IntroView), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(IntroView), findsNothing);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> fillRegister(WidgetTester tester, {String confirm = 'calm2026'}) async {
    await tapText(tester, 'Create one');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Morgan');
    await tester.enterText(fields.at(1), 'alex_m');
    await tester.enterText(fields.at(2), 'alex@example.com');
    await tester.enterText(fields.at(3), 'calm2026');
    await tester.enterText(fields.at(4), confirm);
    await tapText(tester, 'Create account');
  }

  test('password rules', () {
    expect(PasswordRule.allMet('calm2026'), isTrue);
    expect(PasswordRule.allMet('şifreğü1'), isTrue);
    expect(PasswordRule.allMet('calm26'), isFalse); // too short
    expect(PasswordRule.allMet('calmcalm'), isFalse); // no number
    expect(PasswordRule.allMet('20262026'), isFalse); // no letter
  });

  test('an older, shorter password can still log in', () {
    expect(vm.validatePassword('abc123'), isNull);
    vm.toggleMode();
    expect(vm.validatePassword('abc123'), isNotNull);
  });

  testWidgets('registering sends the link and waits on the inbox step', (tester) async {
    await pump(tester, const AuthGate());
    auth.users.add(null);
    await tester.pump();
    await skipIntro(tester);
    await fillRegister(tester);

    expect(find.byType(VerifyEmailView), findsOneWidget);
    expect(find.textContaining('alex@example.com'), findsOneWidget);
    expect(auth.sent, ['verify alex@example.com']);
    expect(buddies.saved, 'alex_m');

    // Logging out from here returns to a clean login form.
    await tapText(tester, 'Wrong address? Log out');
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(IntroView), findsNothing); // only when the app opens
    expect(vm.isLogin, isTrue);
    expect(vm.welcomePending, isFalse);
  });

  testWidgets('different passwords are refused', (tester) async {
    await pump(tester, const LoginView());
    await fillRegister(tester, confirm: 'calm2027');
    expect(find.text('The passwords do not match'), findsOneWidget);
    expect(auth.user, isNull);
  });

  testWidgets('a failed registration stays on the form', (tester) async {
    auth.failWith = 'email-already-in-use';
    await pump(tester, const LoginView());
    await fillRegister(tester);
    expect(find.textContaining('already exists'), findsOneWidget);
    expect(vm.welcomePending, isFalse);
    expect(auth.sent, isEmpty);
  });

  testWidgets('verification step finishes only after the link was opened', (tester) async {
    var done = 0;
    auth.user = const AppUser(uid: 'u1', email: 'a@b.co', emailVerified: false);
    await pump(tester, Scaffold(body: VerifyEmailView(onDone: () => done++, isWelcome: true)));

    await tapText(tester, 'I have verified my email');
    expect(find.textContaining('Not verified yet'), findsOneWidget);
    expect(done, 0);

    // Opened in the mail app: returning to hobit is enough.
    auth.linkOpened = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('a taken nickname is reported', (tester) async {
    buddies.problem = '@alex_m is already taken. Try another one.';
    await pump(tester, const AuthGate());
    auth.users.add(null);
    await tester.pump();
    await skipIntro(tester);
    await fillRegister(tester);
    expect(find.textContaining('already taken'), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // stops the resend countdown
  });

  testWidgets('forgot password sends the link and counts down', (tester) async {
    await pump(tester, const LoginView());
    await tester.enterText(find.byType(TextFormField).first, 'alex@example.com');
    await tapText(tester, 'Forgot password?');
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordView), findsOneWidget);

    await tapText(tester, 'Send reset link');
    expect(auth.sent, ['reset alex@example.com']);
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.textContaining('Send again in'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    await tapText(tester, 'Send again');
    expect(auth.sent, hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('resetting an unknown address does not reveal it', (tester) async {
    auth.failWith = 'user-not-found';
    await pump(tester, const ForgotPasswordView(email: 'nobody@example.com'));
    await tapText(tester, 'Send reset link');
    expect(find.text('Check your inbox'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('screens fit a small phone in landscape', (tester) async {
    tester.view.physicalSize = const Size(667, 375);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    auth.user = const AppUser(uid: 'u1', email: 'a@b.co', emailVerified: false);
    await pump(tester, VerifyEmailView(onDone: () {}, isWelcome: true));
    expect(tester.takeException(), isNull);
    await pump(tester, const ForgotPasswordView());
    expect(tester.takeException(), isNull);
  });

  testWidgets('one email per registration, and a new one points to the newest link',
      (tester) async {
    await pump(tester, const _VerifyHost());
    final done = vm.register(name: 'Alex', email: 'alex@example.com', password: 'calm2026');
    await tester.pump(const Duration(milliseconds: 20));
    await done;
    await tester.pump();
    expect(auth.sent, hasLength(1));

    await tapText(tester, 'I have verified my email');
    expect(find.textContaining('says it has expired'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    await tapText(tester, 'Send again');
    expect(auth.sent, hasLength(2));
    expect(find.textContaining('Open only the newest email'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

class _VerifyHost extends StatelessWidget {
  const _VerifyHost();

  @override
  Widget build(BuildContext context) => VerifyEmailView(onDone: () {}, isWelcome: true);
}
