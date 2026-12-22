// Finding a friend by name, nickname or email (no Firebase needed):  flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/core/friend_search.dart';
import 'package:hobit/data/remote/buddy_service.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/habit_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/models/buddy.dart';
import 'package:hobit/models/friend.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/viewmodels/add_habit_viewmodel.dart';
import 'package:hobit/views/add_habit/friend_picker.dart';
import 'package:provider/provider.dart';

const _duygu = Friend(uid: 'd', name: 'Duygu', nickname: 'duygu');

class _FakeService extends Fake implements BuddyService {
  final published = <String>[];
  String? invitedUid;
  bool offline = false;

  @override
  Future<void> publishLookup(AppUser user) async => published.add(user.name);
  @override
  Future<String?> fetchNickname(String uid) async => 'leyla';
  @override
  Stream<List<Buddy>> watchFor(String uid) => const Stream.empty();
  @override
  Future<void> setNickname(String uid, String nickname) async {
    if (nickname == 'duygu') throw BuddyException('@duygu is already taken.');
  }

  @override
  Future<List<Friend>> search(String query) async {
    if (offline) throw BuddyException('Searching needs internet.');
    const me = Friend(uid: 'me', name: 'Leyla');
    return FriendSearch.normalize(query).contains('duy') ? const [_duygu, me] : const [];
  }

  @override
  String newId() => 'b1';
  @override
  Future<void> createInvite({
    required String buddyId,
    required AppUser me,
    required String friendUid,
    required String friendName,
    required String habitTitle,
    required List<int> repeatDays,
    int targetValue = 1,
  }) async =>
      invitedUid = friendUid;
}

class _FakeHabits extends ChangeNotifier with Fake implements HabitRepository {
  Habit? saved;
  @override
  String? get uid => 'me';
  @override
  String newHabitId() => 'h1';
  @override
  Future<void> saveHabit(Habit habit) async => saved = habit;
}

void main() {
  group('Text rules', () {
    test('Turkish letters and capitals do not matter', () {
      expect(FriendSearch.normalize('  GÜR  Işık İpek '), 'gur isik ipek');
      final keys = FriendSearch.keysFor('Leyla Gür');
      expect(keys, containsAll(['le', 'leyla', 'gu', 'gur', 'leyla gur']));
      expect(keys, contains(FriendSearch.keyOf('GÜR')));
    });

    test('very long names can still be found', () {
      const name = 'Abdurrahmanoglugiller Mehmet';
      expect(FriendSearch.keysFor(name), contains(FriendSearch.keyOf(name)));
    });

    test('nickname rules', () {
      expect(FriendSearch.nicknameProblem('@Leyla_1'), isNull);
      expect(FriendSearch.cleanNickname('@Leyla_1'), 'leyla_1');
      expect(FriendSearch.nicknameProblem('ab'), isNotNull);
      expect(FriendSearch.nicknameProblem('ley la'), isNotNull);
    });
  });

  group('Friend picker', () {
    late _FakeService service;
    late _FakeHabits habits;
    late BuddyRepository buddies;
    late AddHabitViewModel vm;

    setUp(() {
      service = _FakeService();
      habits = _FakeHabits();
      buddies = BuddyRepository(service)
        ..openForUser(const AppUser(uid: 'me', email: 'l@example.com', displayName: 'Leyla'));
      vm = AddHabitViewModel(habits, buddies);
    });

    Future<void> search(WidgetTester tester, String text) async {
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: vm,
        child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: FriendPicker()))),
      ));
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }

    testWidgets('finds by name, hides myself, and invites the chosen friend', (tester) async {
      await search(tester, 'Duy');
      expect(find.text('@duygu'), findsOneWidget);
      expect(find.text('Leyla'), findsNothing);

      await tester.tap(find.text('Duygu'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove friend'), findsOneWidget);

      vm
        ..setTitle('Drink water')
        ..toggleDay(1);
      expect(await vm.save(), isTrue);
      expect(service.invitedUid, 'd');
      expect(habits.saved?.buddyId, 'b1');
    });

    testWidgets('unknown person: explains it and offers an invite link', (tester) async {
      await search(tester, 'nobody');
      expect(find.text('No hobit account found for “nobody”.'), findsOneWidget);
      expect(find.text('Send invite link'), findsOneWidget);
      expect(vm.inviteText, allOf(contains('https://'), contains('@leyla')));
    });

    testWidgets('offline is not reported as "no account"', (tester) async {
      service.offline = true;
      await search(tester, 'Duygu');
      expect(find.text('Searching needs internet.'), findsOneWidget);
      expect(find.text('Send invite link'), findsNothing);
    });

    testWidgets('typed but not chosen: the habit is not saved alone', (tester) async {
      await search(tester, 'Duy');
      vm.toggleDay(1);
      expect(await vm.save(), isFalse);
      expect(habits.saved, isNull);
    });
  });

  group('My profile', () {
    test('is published again when the name arrives after registration', () {
      final service = _FakeService();
      BuddyRepository(service)
        ..openForUser(const AppUser(uid: 'me', email: 'lg@example.com'))
        ..openForUser(const AppUser(uid: 'me', email: 'lg@example.com', displayName: 'Leyla'));
      expect(service.published, ['lg', 'Leyla']);
    });

    test('a taken nickname is refused', () async {
      final repo = BuddyRepository(_FakeService())
        ..openForUser(const AppUser(uid: 'me', email: 'l@example.com'));
      await expectLater(repo.setNickname('duygu'), throwsA(isA<BuddyException>()));
      await repo.setNickname('@Leyla_G');
      expect(repo.nickname, 'leyla_g');
    });
  });
}
