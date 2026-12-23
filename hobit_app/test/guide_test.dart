// The first-use guide on top of the real Home:  flutter test

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_dates.dart';
import 'package:hobit/core/app_theme.dart';
import 'package:hobit/data/local/local_database.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/auth_repository.dart';
import 'package:hobit/data/repositories/avatar_repository.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/models/buddy.dart';
import 'package:hobit/models/completion.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/services/notification_service.dart';
import 'package:hobit/viewmodels/theme_viewmodel.dart';
import 'package:hobit/views/guide_view.dart';
import 'package:hobit/views/main_shell.dart';
import 'package:hobit/views/widgets/add_habit_button.dart';
import 'package:hobit/views/widgets/habit_tile.dart';
import 'package:provider/provider.dart';

class _Db extends Fake implements LocalDatabase {
  final rows = <String, Habit>{};
  final settings = <String, String?>{};
  @override
  Future<List<Habit>> habits(String ownerId) async => rows.values.toList();
  @override
  Future<List<Completion>> completions(String ownerId) async => [];
  @override
  Future<void> upsertHabit(Habit habit) async => rows[habit.id] = habit;
  @override
  Future<String?> getSetting(String ownerId, String key) async => settings['$ownerId/$key'];
  @override
  Future<void> setSetting(String ownerId, String key, String? value) async =>
      settings['$ownerId/$key'] = value;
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

Habit _habit(String title, {int target = 1, List<int> days = const [1, 2, 3, 4, 5, 6, 7]}) => Habit(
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

Future<void> _pumpShell(WidgetTester tester, _Db db, {Size size = const Size(393, 852)}) async {
  tester.view
    ..physicalSize = size * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final settings = SettingsRepository(db);
  final theme = ThemeViewModel(settings);
  await theme.load();
  final repo = await _openRepo([
    _habit('Drink water', target: 10),
    _habit('Evening walk'),
    _habit('Read 10 pages'),
    _habit('Stretch'),
  ]);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: _Auth()),
        Provider<SettingsRepository>.value(value: settings),
        Provider<NotificationService>.value(value: _Notifications()),
        ChangeNotifierProvider<HabitRepository>.value(value: repo),
        ChangeNotifierProvider<BuddyRepository>(create: (_) => _Buddies()),
        ChangeNotifierProvider.value(value: theme),
        ChangeNotifierProvider(
          create: (_) =>
              AvatarRepository(settings: settings, remote: _Offline(), buddies: _Buddies()),
        ),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          theme: buildAppTheme(),
          darkTheme: buildAppTheme(dark: true),
          themeMode: context.watch<ThemeViewModel>().mode,
          home: const MainShell(),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Finder _tab(String name) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == name);

/// The ring around the lit button never stops, so pumpAndSettle would not end.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  for (final (name, size) in [
    ('upright', const Size(393, 852)),
    ('small phone', const Size(320, 568)),
    ('on its side', const Size(852, 393)),
  ]) {
    testWidgets('$name: add, practise, ready, and never again', (tester) async {
      final db = _Db();
      await _pumpShell(tester, db, size: size);
      expect(find.text('Add a habit here'), findsOneWidget);
      final next = find.text('Next');
      // The card leaves the lit button free.
      expect(
        tester.getRect(next).bottom,
        lessThan(tester.getRect(find.byType(AddHabitButton)).top),
      );

      await _tap(tester, next);
      final practice = find.descendant(
        of: find.byType(GuideView),
        matching: find.byType(HabitTile),
      );
      await _tap(tester, next); // not before the habit was tapped
      expect(practice, findsOneWidget);
      await _tap(tester, practice);
      expect(find.text('Just like that!'), findsOneWidget);
      await _tap(tester, next);
      expect(find.text("You're all set!"), findsOneWidget);
      expect(db.settings['u1/guideSeen'], isNull);

      await _tap(tester, find.text("Let's go"));
      expect(find.byType(GuideView), findsNothing);
      expect(db.rows, isEmpty); // the practice habit is not saved

      await tester.pumpWidget(const SizedBox());
      await _pumpShell(tester, db, size: size);
      expect(find.byType(GuideView), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Skip closes it, Settings opens it again on Home', (tester) async {
    final db = _Db();
    await _pumpShell(tester, db);
    await _tap(tester, find.text('Skip'));
    expect(find.byType(GuideView), findsNothing);
    expect(db.settings['u1/guideSeen'], 'true');

    await _tap(tester, _tab('Settings'));
    final row = find.text('How hobit works');
    await tester.dragUntilVisible(
      row,
      find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.vertical),
      const Offset(0, -150),
    );
    await _settle(tester);
    await tester.ensureVisible(row);
    await _tap(tester, row);
    expect(find.text('Add a habit here'), findsOneWidget);
    // Taps on the lit button land on the guide, which goes on.
    await tester.tapAt(tester.getCenter(find.byType(AddHabitButton)));
    await _settle(tester);
    expect(find.text('Did it? Tap it.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scrolls with very large text, and rests with reduced motion', (tester) async {
    tester.platformDispatcher
      ..textScaleFactorTestValue = 2.5
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    tester.view
      ..physicalSize = const Size(852, 393)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: GuideView(addButtonKey: GlobalKey(), onFinished: () {}),
      ),
    );
    await tester.pumpAndSettle(); // ends: nothing moves
    await tester.ensureVisible(find.text('Next'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
