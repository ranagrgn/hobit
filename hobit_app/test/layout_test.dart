// Layout on a 6.1" iPhone: roomy when upright; on its side the calendar fits
// without scrolling and the four tabs are evenly spaced.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_colors.dart';
import 'package:hobit/core/app_dates.dart';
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
import 'package:hobit/viewmodels/add_habit_viewmodel.dart';
import 'package:hobit/viewmodels/theme_viewmodel.dart';
import 'package:hobit/views/add_habit/add_habit_view.dart';
import 'package:hobit/views/calendar_view.dart';
import 'package:hobit/views/main_shell.dart';
import 'package:hobit/views/widgets/add_habit_button.dart';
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
  Future<String?> getSetting(String ownerId, String key) async =>
      key == 'guideSeen' ? 'true' : null;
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

/// Same control sizes as buildAppTheme(), which needs the network for its font.
ThemeData _theme({required bool compact}) {
  final button = Size.fromHeight(compact ? 46 : 52);
  return ThemeData(
    fontFamily: 'Roboto',
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
    scaffoldBackgroundColor: AppColors.background,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      isDense: compact,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 12 : 16),
      border: const OutlineInputBorder(),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: button),
    ),
  );
}

/// iPhone 16 with the Dynamic Island and home indicator.
void _iPhone16(WidgetTester tester, {bool onItsSide = false}) {
  final insets = onItsSide
      ? const FakeViewPadding(left: 177, right: 177, bottom: 63)
      : const FakeViewPadding(top: 177, bottom: 102);
  tester.view
    ..physicalSize = onItsSide ? const Size(2556, 1179) : const Size(1179, 2556)
    ..devicePixelRatio = 3
    ..padding = insets
    ..viewPadding = insets;
  addTearDown(tester.view.reset);
}

Future<void> _pumpShell(WidgetTester tester, {required bool compact}) async {
  final repo = await _openRepo([
    _habit('Drink water', target: 10),
    _habit('Evening walk'),
    _habit('Read 10 pages'),
    _habit('Stretch'),
    _habit('Send the weekly mail', days: [AppDates.today().weekday]),
  ]);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: _Auth()),
        Provider<SettingsRepository>.value(value: SettingsRepository(_Db())),
        Provider<NotificationService>.value(value: _Notifications()),
        ChangeNotifierProvider<HabitRepository>.value(value: repo),
        ChangeNotifierProvider<BuddyRepository>(create: (_) => _Buddies()),
        ChangeNotifierProvider(create: (_) => ThemeViewModel(SettingsRepository(_Db()))),
        ChangeNotifierProvider(
          create: (_) => AvatarRepository(
            settings: SettingsRepository(_Db()),
            remote: _Offline(),
            buddies: _Buddies(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _theme(compact: compact),
        home: const MainShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _tabs = ['Home', 'Calendar', 'Progress', 'Settings'];

Finder _tab(String name) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == name);

void _expectNoScroll(WidgetTester tester, {required Finder inside}) {
  final vertical = tester
      .stateList<ScrollableState>(find.descendant(of: inside, matching: find.byType(Scrollable)))
      .where(
        (s) =>
            s.position.axis == Axis.vertical && s.widget.physics is! NeverScrollableScrollPhysics,
      );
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

  testWidgets('upright: icon-only tabs and a big add button', (tester) async {
    _iPhone16(tester);
    await _pumpShell(tester, compact: false);
    expect(tester.getSize(find.byType(AddHabitButton)).height, greaterThanOrEqualTo(60));

    for (final tab in _tabs) {
      expect(find.text(tab), findsNothing);
      await tester.tap(_tab(tab));
      await tester.pumpAndSettle();
    }

    await tester.tap(_tab('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AddHabitButton));
    await tester.pumpAndSettle();
    expect(find.byType(AddHabitView), findsOneWidget);
  });

  testWidgets('on its side: tabs evenly spaced, calendar fits every month', (tester) async {
    _iPhone16(tester, onItsSide: true);
    await _pumpShell(tester, compact: true);

    final y = [for (final t in _tabs) tester.getCenter(_tab(t)).dy];
    for (var i = 1; i < 3; i++) {
      expect(y[i + 1] - y[i], moreOrLessEquals(y[1] - y[0], epsilon: 0.5));
    }
    expect(y.last - y.first, greaterThan(200));

    for (final tab in _tabs) {
      await tester.tap(_tab(tab));
      await tester.pumpAndSettle();
    }

    await tester.tap(_tab('Calendar'));
    // A year of months contains both five and six week ones.
    for (var month = 0; month < 12; month++) {
      await tester.pumpAndSettle();
      _expectNoScroll(tester, inside: find.byType(CalendarView));
      await tester.tap(find.byTooltip('Previous month'));
    }
  });

  testWidgets('the add button moves, and rests when motion is reduced', (tester) async {
    Widget button({required bool still}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: Center(child: AddHabitButton(onPressed: () {})),
      ),
    );
    await tester.pumpWidget(button(still: false));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(button(still: true));
    await tester.pump(const Duration(seconds: 10));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('tapping the add button shows the tick first and opens once', (tester) async {
    var opened = 0;
    await tester.pumpWidget(MaterialApp(
      home: Center(child: AddHabitButton(onPressed: () => opened++)),
    ));
    await tester.tap(find.byType(AddHabitButton));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(AddHabitButton));
    expect(opened, 0);
    await tester.pumpAndSettle();
    expect(opened, 1);

    // Ready for the next habit.
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byType(AddHabitButton));
    await tester.pumpAndSettle();
    expect(opened, 2);
  });

  testWidgets('one day makes an "every Monday" habit', (tester) async {
    _iPhone16(tester);
    final repo = await _openRepo();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AddHabitViewModel(repo, _Buddies()),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(compact: false),
          home: const AddHabitView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Send the weekly mail');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    expect(find.text('Every Monday'), findsOneWidget);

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
}
