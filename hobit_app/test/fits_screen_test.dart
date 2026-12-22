// The four tabs, both "Add habit" steps and the login form must fit on a
// 6.1" iPhone without scrolling.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_colors.dart';
import 'package:hobit/core/app_dates.dart';
import 'package:hobit/data/local/local_database.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/auth_repository.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/models/buddy.dart';
import 'package:hobit/models/completion.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/services/notification_service.dart';
import 'package:hobit/viewmodels/add_habit_viewmodel.dart';
import 'package:hobit/viewmodels/auth_viewmodel.dart';
import 'package:hobit/views/add_habit/add_habit_view.dart';
import 'package:hobit/views/login_view.dart';
import 'package:hobit/views/main_shell.dart';
import 'package:provider/provider.dart';

class _Db extends Fake implements LocalDatabase {
  final rows = <String, Habit>{};
  @override
  Future<List<Habit>> habits(String ownerId) async => rows.values.toList();
  @override
  Future<List<Completion>> completions(String ownerId) async => [];
  @override
  Future<void> upsertHabit(Habit habit) async => rows[habit.id] = habit;
  @override
  Future<String?> getSetting(String ownerId, String key) async => null;
  @override
  Future<void> setSetting(String ownerId, String key, String? value) async {}
}

class _Offline extends Fake implements FirestoreService {
  int _next = 0;
  @override
  String newId() => 'new${_next++}';
  @override
  Future<void> upsertHabit(String uid, Habit habit) async => throw Exception('offline');
  @override
  Future<List<Habit>> fetchHabits(String uid) async => [];
  @override
  Future<List<Completion>> fetchCompletions(String uid) async => [];
}

class _Notifications extends Fake implements NotificationService {
  @override
  Future<void> scheduleHabit(Habit habit) async {}
  @override
  Future<void> cancelHabit(String habitId) async {}
}

class _Auth extends Fake implements AuthRepository {
  @override
  AppUser? get currentUser =>
      const AppUser(uid: 'u1', email: 'sam@example.com', displayName: 'Sam', hasPassword: true);
  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();
}

class _Buddies extends ChangeNotifier with Fake implements BuddyRepository {
  @override
  String? get nickname => 'sam';
  @override
  List<Buddy> get incomingInvites => const [];
  @override
  List<Buddy> get activeBuddies => const [];
  @override
  Buddy? byId(String? id) => null;
}

Habit _habit(String title, {int target = 1, List<int> days = const [1, 2, 3, 4, 5, 6, 7]}) =>
    Habit(
      id: title,
      ownerId: 'u1',
      title: title,
      targetValue: target,
      repeatDays: days,
      startDate: AppDates.addDays(AppDates.today(), -20),
      reminderEnabled: true,
      reminderTime: '20:00',
      updatedAt: 0,
      pendingSync: false,
    );

Future<HabitRepository> _openRepo([List<Habit> habits = const []]) async {
  final db = _Db();
  for (final h in habits) {
    db.rows[h.id] = h;
  }
  final repo = HabitRepository(
    local: db,
    remote: _Offline(),
    notifications: _Notifications(),
    settings: SettingsRepository(db),
    buddies: _Buddies(),
  );
  await repo.openForUser('u1');
  return repo;
}

/// Same control sizes as buildAppTheme(), which needs the network for its font.
final _theme = ThemeData(
  fontFamily: 'Roboto',
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
  scaffoldBackgroundColor: AppColors.background,
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    isDense: true,
    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(46))),
  outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46))),
);

/// iPhone 16: 393 x 852 with the Dynamic Island and home indicator.
void _iPhone16(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1179, 2556)
    ..devicePixelRatio = 3
    ..padding = const FakeViewPadding(top: 177, bottom: 102)
    ..viewPadding = const FakeViewPadding(top: 177, bottom: 102);
  addTearDown(tester.view.reset);
}

void _expectNoScroll(WidgetTester tester) {
  final vertical = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) => s.position.axis == Axis.vertical && s.widget.physics is! NeverScrollableScrollPhysics);
  expect(vertical, isNotEmpty);
  for (final s in vertical) {
    expect(s.position.maxScrollExtent, 0);
  }
}

void main() {
  setUpAll(() async {
    // Real letter widths; the default test font is much wider.
    final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    for (final (family, files) in [
      ('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']),
      ('MaterialIcons', ['MaterialIcons-Regular.otf']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(File('$fonts/$f').readAsBytes().then((b) => ByteData.sublistView(b)));
      }
      await loader.load();
    }
  });

  testWidgets('the four tabs fit and show no text labels', (tester) async {
    _iPhone16(tester);
    final repo = await _openRepo([
      _habit('Drink water', target: 10),
      _habit('Evening walk'),
      _habit('Read 10 pages'),
      _habit('Stretch'),
      _habit('Send the weekly mail', days: [AppDates.today().weekday]),
    ]);
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: _Auth()),
        Provider<SettingsRepository>.value(value: SettingsRepository(_Db())),
        Provider<NotificationService>.value(value: _Notifications()),
        ChangeNotifierProvider<HabitRepository>.value(value: repo),
        ChangeNotifierProvider<BuddyRepository>(create: (_) => _Buddies()),
      ],
      child: MaterialApp(debugShowCheckedModeBanner: false, theme: _theme, home: const MainShell()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Every ${AppDates.weekdayLong[AppDates.today().weekday - 1]} · 8:00 PM'),
        findsOneWidget);

    for (final tab in ['Home', 'Calendar', 'Progress', 'Settings']) {
      expect(find.text(tab), findsNothing);
      await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == tab));
      await tester.pumpAndSettle();
      _expectNoScroll(tester);
    }
  });

  testWidgets('add habit fits, and one day makes an "every Monday" habit', (tester) async {
    _iPhone16(tester);
    final repo = await _openRepo();
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AddHabitViewModel(repo, _Buddies()),
      child: MaterialApp(
          debugShowCheckedModeBanner: false, theme: _theme, home: const AddHabitView()),
    ));
    await tester.pumpAndSettle();
    _expectNoScroll(tester);

    await tester.enterText(find.byType(TextField).first, 'Send the weekly mail');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    expect(find.text('Every Monday'), findsOneWidget);
    _expectNoScroll(tester);

    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    expect(repo.habits.single.repeatDays, [DateTime.monday]);
    expect(repo.habits.single.scheduleLabel, 'Every Monday');
  });

  test('saving says when a habit that is not due today starts', () async {
    final vm = AddHabitViewModel(await _openRepo(), _Buddies());
    final today = AppDates.today();
    vm.toggleDay(today.weekday);
    expect(vm.savedMessage, 'Habit saved. You got this!');
    final tomorrow = AppDates.addDays(today, 1);
    vm
      ..toggleDay(today.weekday)
      ..toggleDay(tomorrow.weekday);
    expect(vm.savedMessage, 'Habit saved. It starts on ${AppDates.longDate(tomorrow)}.');
  });

  testWidgets('login and sign-up fit', (tester) async {
    _iPhone16(tester);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AuthViewModel(_Auth()),
      child: MaterialApp(debugShowCheckedModeBanner: false, theme: _theme, home: const LoginView()),
    ));
    await tester.pumpAndSettle();
    _expectNoScroll(tester);
    await tester.tap(find.text('Create one'));
    await tester.pumpAndSettle();
    _expectNoScroll(tester);
  });
}
