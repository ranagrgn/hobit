// Dark mode: readable everywhere, chosen in Settings and remembered.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/app_colors.dart';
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
import 'package:hobit/views/main_shell.dart';
import 'package:provider/provider.dart';

class _Db extends Fake implements LocalDatabase {
  final rows = <String, Habit>{};
  final settings = <String, String?>{'u1/guideSeen': 'true'};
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

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

Future<ThemeViewModel> _pumpShell(WidgetTester tester, _Db db) async {
  tester.view
    ..physicalSize = const Size(1179, 2556)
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
  await tester.pumpAndSettle();
  return theme;
}

Finder _tab(String name) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == name);

HobitColors _colors(WidgetTester tester) => tester.element(find.byType(MainShell)).colors;

void main() {
  setUpAll(() async {
    final icons =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    for (final (family, files) in [
      (
        'Inter',
        [
          for (final w in ['Regular', 'Medium', 'SemiBold']) 'assets/fonts/Inter-$w.ttf',
        ],
      ),
      ('MaterialIcons', [icons]),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(File(f).readAsBytes().then((b) => ByteData.sublistView(b)));
      }
      await loader.load();
    }
  });

  test('text is readable on every dark colour', () {
    final c = HobitColors.dark;
    for (final ground in [c.background, c.card, c.sage, c.secondary]) {
      expect(_contrast(c.textPrimary, ground), greaterThan(7));
      expect(_contrast(c.textSecondary, ground), greaterThan(4.5));
      expect(_contrast(c.primary, ground), greaterThan(4.5));
    }
    expect(_contrast(c.textPrimary, c.highlight), greaterThan(4.5));
    expect(_contrast(c.onPrimary, c.primary), greaterThan(4.5));
    expect(_contrast(c.onPrimary, c.error), greaterThan(4.5));
    expect(_contrast(c.error, c.card), greaterThan(4.5));
    expect(_contrast(c.error, c.errorSoft), greaterThan(4.5));
    expect(_contrast(c.urgent.ink, c.urgent.fill), greaterThan(4.5));
    for (final pair in c.pairs) {
      expect(_contrast(c.textPrimary, pair.fill), greaterThan(7));
      expect(_contrast(c.textSecondary, pair.fill), greaterThan(4.5));
      expect(_contrast(c.primary, pair.fill), greaterThan(4.5));
      expect(_contrast(pair.ink, pair.fill), greaterThan(3));
      expect(_contrast(c.onPrimary, pair.ink), greaterThan(4.5));
    }
  });

  testWidgets('the choice in Settings changes the colours and is remembered', (tester) async {
    final db = _Db();
    await _pumpShell(tester, db);
    expect(_colors(tester), HobitColors.light);

    await tester.tap(_tab('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(_colors(tester), HobitColors.dark);
    // Still on Settings.
    expect(find.text('Dark'), findsOneWidget);

    final restarted = ThemeViewModel(SettingsRepository(db));
    await restarted.load();
    expect(restarted.mode, ThemeMode.dark);
    await restarted.setMode(ThemeMode.system);
    await restarted.load();
    expect(restarted.mode, ThemeMode.system);
  });

  testWidgets('"System" follows the phone', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _pumpShell(tester, _Db());
    expect(_colors(tester), HobitColors.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(_colors(tester), HobitColors.dark);
  });

  testWidgets('every tab is readable in the dark', (tester) async {
    final semantics = tester.ensureSemantics();
    final theme = await _pumpShell(tester, _Db());
    await theme.setMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    for (final tab in ['Home', 'Calendar', 'Progress', 'Settings']) {
      await tester.tap(_tab(tab));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline), reason: tab);
    }
    semantics.dispose();
  });
}
