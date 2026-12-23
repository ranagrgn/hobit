// Deleting an account, with fakes instead of Firebase and SQLite.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/data/local/local_database.dart';
import 'package:hobit/data/remote/buddy_service.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/account_repository.dart';
import 'package:hobit/data/repositories/auth_repository.dart';
import 'package:hobit/data/repositories/avatar_repository.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/views/delete_account_view.dart';
import 'package:provider/provider.dart';

/// Everything the fakes were asked to do, in order.
final _log = <String>[];

/// Steps that fail, with the Firebase error code.
final _failures = <String, String>{};

Future<void> _step(String name) async {
  _log.add(name);
  final code = _failures[name];
  if (code != null) throw FirebaseException(plugin: 'test', code: code);
}

class _Auth extends Fake implements AuthRepository {
  _Auth({required this.hasPassword});
  final bool hasPassword;

  @override
  AppUser? get currentUser =>
      AppUser(uid: 'u1', email: 'sam@example.com', displayName: 'Sam', hasPassword: hasPassword);

  @override
  Future<void> confirmIdentity({String? password}) async {
    _log.add('confirm $password');
    if (hasPassword && password != 'calm2026') {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
  }

  @override
  Future<void> deleteUser() => _step('login');
}

class _Local extends Fake implements LocalDatabase {
  @override
  Future<void> deleteAllFor(String ownerId) => _step('phone $ownerId');
}

class _Remote extends Fake implements FirestoreService {
  @override
  Future<void> deleteUserData(String uid) => _step('habits $uid');
  @override
  Future<void> clearCache() => _step('cache');
}

class _BuddyService extends Fake implements BuddyService {
  @override
  Future<void> deleteAllFor(String uid) => _step('friends $uid');
}

class _Habits extends ChangeNotifier with Fake implements HabitRepository {
  @override
  Future<void> closeSession() => _step('close');
  @override
  Future<void> openForUser(String uid) => _step('reopen');
}

class _Buddies extends ChangeNotifier with Fake implements BuddyRepository {
  @override
  void closeSession() {}
  @override
  void openForUser(AppUser me) {}
}

class _Avatars extends ChangeNotifier with Fake implements AvatarRepository {
  @override
  void closeSession() {}
  @override
  Future<void> openForUser(String uid) async {}
}

void main() {
  setUp(() {
    _log.clear();
    _failures.clear();
  });

  Future<void> open(WidgetTester tester, {bool hasPassword = true}) async {
    final auth = _Auth(hasPassword: hasPassword);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: auth),
          Provider.value(
            value: AccountRepository(
              auth: auth,
              local: _Local(),
              remote: _Remote(),
              buddyService: _BuddyService(),
              habits: _Habits(),
              buddies: _Buddies(),
              avatars: _Avatars(),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (c) =>
                  TextButton(onPressed: () => openDeleteAccount(c), child: const Text('Open')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('deletes cloud, login and phone, in that order', (tester) async {
    await open(tester);
    expect(find.textContaining('sam@example.com'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'calm2026');
    await tapButton(tester, 'Delete my account');

    expect(_log, [
      'confirm calm2026',
      'close',
      'friends u1',
      'habits u1',
      'login',
      'phone u1',
      'cache',
    ]);
    expect(find.byType(DeleteAccountView), findsNothing);
    expect(find.textContaining('were deleted'), findsOneWidget);
  });

  testWidgets('a missing or wrong password deletes nothing', (tester) async {
    await open(tester);
    await tapButton(tester, 'Delete my account');
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(_log, isEmpty);

    await tester.enterText(find.byType(TextField), 'wrong');
    await tapButton(tester, 'Delete my account');
    expect(find.text('That password is not correct.'), findsOneWidget);
    expect(_log, ['confirm wrong']);
  });

  testWidgets('without the new cloud rules the account stays', (tester) async {
    _failures['friends u1'] = 'permission-denied';
    await open(tester);
    await tester.enterText(find.byType(TextField), 'calm2026');
    await tapButton(tester, 'Delete my account');

    expect(find.textContaining('was not deleted'), findsOneWidget);
    expect(_log, ['confirm calm2026', 'close', 'friends u1', 'reopen']);
  });

  testWidgets('a lost connection keeps the phone data for another try', (tester) async {
    _failures['login'] = 'network-request-failed';
    await open(tester);
    await tester.enterText(find.byType(TextField), 'calm2026');
    await tapButton(tester, 'Delete my account');
    expect(find.textContaining('internet connection'), findsOneWidget);
    expect(_log.last, 'reopen');
    expect(_log, isNot(contains('phone u1')));

    _failures.clear();
    await tapButton(tester, 'Delete my account');
    expect(_log.last, 'cache');
    expect(find.byType(DeleteAccountView), findsNothing);
  });

  testWidgets('Google accounts confirm with Google instead of a password', (tester) async {
    await open(tester, hasPassword: false);
    expect(find.byType(TextField), findsNothing);
    await tapButton(tester, 'Delete my account');
    expect(_log.first, 'confirm null');
    expect(_log, contains('login'));
  });

  testWidgets('fits a small phone on its side', (tester) async {
    tester.view.physicalSize = const Size(667, 375);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester);
    await tapButton(tester, 'Keep my account');
    expect(find.byType(DeleteAccountView), findsNothing);
    expect(_log, isEmpty);
  });
}
