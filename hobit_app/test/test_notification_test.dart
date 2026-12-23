// "Send a test notification" must not claim success without permission.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/auth_repository.dart';
import 'package:hobit/data/repositories/avatar_repository.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/services/notification_service.dart';
import 'package:hobit/viewmodels/settings_viewmodel.dart';
import 'package:hobit/viewmodels/theme_viewmodel.dart';
import 'package:hobit/views/settings_view.dart';
import 'package:provider/provider.dart';

class _Auth extends Fake implements AuthRepository {
  @override
  AppUser? get currentUser => const AppUser(uid: 'u', email: 'l@example.com');
}

class _Habits extends ChangeNotifier with Fake implements HabitRepository {
  @override
  String? get uid => null;
  @override
  bool get isSyncing => false;
  @override
  String? get syncError => null;
  @override
  int get pendingChanges => 0;
  @override
  DateTime? get lastSyncedAt => null;
}

class _Buddies extends ChangeNotifier with Fake implements BuddyRepository {
  @override
  String? get nickname => null;
}

class _Firestore extends Fake implements FirestoreService {}

class _Settings extends Fake implements SettingsRepository {}

class _Notifications extends Fake implements NotificationService {
  _Notifications(this.allowed);
  final bool allowed;
  int shown = 0;
  @override
  Future<bool> requestPermission() async => allowed;
  @override
  Future<void> showTestNotification() async => shown++;
}

Future<_Notifications> _tapTest(WidgetTester tester, {required bool allowed}) async {
  final notifications = _Notifications(allowed);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeViewModel(_Settings())),
      ChangeNotifierProvider(
        create: (_) => AvatarRepository(
          settings: _Settings(),
          remote: _Firestore(),
          buddies: _Buddies(),
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => SettingsViewModel(
          auth: _Auth(),
          habits: _Habits(),
          settings: _Settings(),
          notifications: notifications,
          buddies: _Buddies(),
        ),
      ),
    ],
    child: MaterialApp(home: Scaffold(body: SettingsView(onBack: () {}, onShowGuide: () {}))),
  ));
  final row = find.text('Send a test notification');
  await tester.scrollUntilVisible(row, 100, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
  return notifications;
}

void main() {
  testWidgets('allowed: sends it and says so', (tester) async {
    final n = await _tapTest(tester, allowed: true);
    expect(n.shown, 1);
    expect(find.text('Test notification sent'), findsOneWidget);
  });

  testWidgets('not allowed: explains where to turn notifications on', (tester) async {
    final n = await _tapTest(tester, allowed: false);
    expect(n.shown, 0);
    expect(find.text('Test notification sent'), findsNothing);
    expect(find.textContaining('Notifications are off'), findsOneWidget);
  });
}
