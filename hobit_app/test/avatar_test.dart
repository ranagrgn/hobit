// Making an avatar, keeping it on the phone and showing it to duo friends.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hobit/data/remote/buddy_service.dart';
import 'package:hobit/data/remote/firestore_service.dart';
import 'package:hobit/data/repositories/avatar_repository.dart';
import 'package:hobit/data/repositories/buddy_repository.dart';
import 'package:hobit/data/repositories/settings_repository.dart';
import 'package:hobit/models/app_user.dart';
import 'package:hobit/models/avatar.dart';
import 'package:hobit/models/buddy.dart';
import 'package:hobit/models/habit.dart';
import 'package:hobit/views/avatar_view.dart';
import 'package:hobit/views/widgets/avatar_painter.dart';
import 'package:hobit/views/widgets/habit_tile.dart';
import 'package:hobit/views/widgets/hobit_avatar.dart';
import 'package:provider/provider.dart';

const _me = AppUser(uid: 'me', email: 'l@example.com', displayName: 'Leyla');
const _cap = Avatar(hat: AvatarHat.cap);
const _king = Avatar(hat: AvatarHat.crown);

class _Settings extends Fake implements SettingsRepository {
  final saved = <String, String>{};
  @override
  Future<String?> avatar(String uid) async => saved[uid];
  @override
  Future<void> setAvatar(String uid, String code) async => saved[uid] = code;
}

class _Cloud extends Fake implements FirestoreService {
  final saved = <String, String>{};
  bool offline = false;
  Completer<void>? wait;
  @override
  Future<String?> fetchAvatar(String uid) async {
    await wait?.future;
    if (offline) throw Exception('offline');
    return saved[uid];
  }

  @override
  Future<void> saveAvatar(String uid, String code) async {
    if (offline) throw Exception('offline');
    saved[uid] = code;
  }
}

class _Duos extends Fake implements BuddyService {
  final stream = StreamController<List<Buddy>>.broadcast(sync: true);
  final sent = <String>[];
  bool refuse = false;
  @override
  Future<void> publishLookup(AppUser user) async {}
  @override
  Future<String?> fetchNickname(String uid) async => null;
  @override
  Stream<List<Buddy>> watchFor(String uid) => stream.stream;
  @override
  Future<void> setAvatar({
    required String buddyId,
    required String uid,
    required String code,
  }) async {
    sent.add('$buddyId $uid $code');
    if (refuse) throw Exception('permission-denied');
  }
}

Buddy _duo(String id, {String status = Buddy.active, String by = 'me', Object? avatars}) =>
    Buddy.fromFirestore(id, {
      'members': ['me', 'd'],
      'memberNames': {'me': 'Leyla', 'd': 'Duygu'},
      'habitTitle': 'Drink water',
      'status': status,
      'invitedBy': by,
      'avatars': ?avatars,
    });

void main() {
  late _Settings settings;
  late _Cloud cloud;
  late _Duos duos;
  late BuddyRepository buddies;
  late AvatarRepository avatars;

  setUp(() {
    settings = _Settings();
    cloud = _Cloud();
    duos = _Duos();
    buddies = BuddyRepository(duos)..openForUser(_me);
    avatars = AvatarRepository(settings: settings, remote: cloud, buddies: buddies);
  });

  group('Saved text', () {
    test('every choice survives saving', () {
      for (final hat in AvatarHat.values) {
        for (final extra in AvatarExtra.values) {
          final a = Avatar(color: AvatarColor.lime, hair: AvatarHair.none, hat: hat, extra: extra);
          expect(Avatar.tryParse(a.code), a);
        }
      }
    });

    test('bad text is no avatar, an unknown part is the first choice', () {
      for (final bad in [null, '', 'cat', '1.2', '1.0.0.0.0.0.0.0.0.x']) {
        expect(Avatar.tryParse(bad), isNull);
      }
      final odd = Avatar.tryParse('1.0.0.0.0.0.99.0.-1.0');
      expect(odd?.hat, AvatarHat.none);
      expect(odd?.skin, AvatarSkin.light);
    });
  });

  group('My avatar', () {
    test('an old account has none', () async {
      await avatars.openForUser('me');
      expect(avatars.avatar, isNull);
      expect(settings.saved, isEmpty);
      expect(cloud.saved, isEmpty);
    });

    test('works without the cloud and is backed up later', () async {
      cloud.offline = true;
      await avatars.openForUser('me');
      await avatars.save(_cap);
      avatars.closeSession();
      expect(avatars.avatar, isNull);

      await avatars.openForUser('me');
      expect(avatars.avatar, _cap);

      cloud.offline = false;
      avatars.closeSession();
      await avatars.openForUser('me');
      expect(cloud.saved['me'], _cap.code);
    });

    test('comes back on a new phone', () async {
      cloud.saved['me'] = _king.code;
      await avatars.openForUser('me');
      expect(avatars.avatar, _king);
      expect(settings.saved['me'], _king.code);
    });

    test('a late answer from the cloud does not undo a new choice', () async {
      cloud
        ..saved['me'] = _king.code
        ..wait = Completer();
      final opening = avatars.openForUser('me');
      await avatars.save(_cap);
      cloud.wait!.complete();
      await opening;
      expect(avatars.avatar, _cap);
      expect(settings.saved['me'], _cap.code);
    });
  });

  group('Duo friends', () {
    test('get my avatar once per change, also when the write is refused', () async {
      duos.refuse = true;
      await avatars.openForUser('me');
      await avatars.save(_cap);
      final list = [
        _duo('a'),
        _duo('sent', status: Buddy.pending),
        _duo('received', status: Buddy.pending, by: 'd'),
        _duo('over', status: Buddy.ended),
        _duo('has', avatars: {'me': _cap.code}),
      ];
      duos.stream
        ..add(list)
        ..add(list);
      expect(duos.sent, ['a me ${_cap.code}', 'sent me ${_cap.code}']);

      duos.sent.clear();
      await avatars.save(_king);
      expect(duos.sent, hasLength(3));
      duos.sent.clear();
      await avatars.save(_cap);
      expect(duos.sent, hasLength(2));
    });

    test('nothing is sent before I make one', () async {
      await avatars.openForUser('me');
      duos.stream.add([_duo('a')]);
      expect(duos.sent, isEmpty);
    });

    test("a friend's avatar is read, and a broken one is ignored", () {
      expect(buddies.friendAvatar(_duo('a', avatars: {'d': _king.code})), _king);
      expect(buddies.friendAvatar(_duo('a')), isNull);
      expect(buddies.friendAvatar(_duo('a', avatars: {'d': 5})), isNull);
      expect(buddies.friendAvatar(_duo('a', avatars: 'x')), isNull);
    });

    testWidgets('the habit row shows it', (tester) async {
      Widget tile(Avatar? a) => MaterialApp(
            home: Scaffold(
              body: HabitTile(
                habit: Habit(
                  id: 'h',
                  ownerId: 'me',
                  title: 'Drink water',
                  repeatDays: const [1],
                  startDate: DateTime(2026),
                  updatedAt: 0,
                ),
                done: false,
                onToggle: () {},
                duoText: 'With Duygu',
                duoAvatar: a,
              ),
            ),
          );
      await tester.pumpWidget(tile(null));
      expect(find.byType(HobitAvatar), findsNothing);
      await tester.pumpWidget(tile(_king));
      expect(tester.widget<HobitAvatar>(find.byType(HobitAvatar)).avatar, _king);
    });
  });

  group('Editor', () {
    for (final (name, size) in [
      ('upright', const Size(393, 852)),
      ('small phone', const Size(320, 568)),
      ('on its side', const Size(852, 393)),
    ]) {
      testWidgets('$name: choose, cancel, and save', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await avatars.openForUser('me');
        await tester.pumpWidget(ChangeNotifierProvider.value(
          value: avatars,
          child: MaterialApp(
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(onPressed: () => openAvatar(c), child: const Text('open')),
              ),
            ),
          ),
        ));

        Future<void> openAndPickCrown() async {
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Hat'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Hat'));
          await tester.pumpAndSettle();
          final crown = find.bySemanticsLabel('Hat: crown');
          await tester.scrollUntilVisible(
            crown,
            40,
            scrollable: find.descendant(of: find.byType(GridView), matching: find.byType(Scrollable)),
          );
          await tester.pumpAndSettle();
          await tester.tap(crown);
          await tester.pumpAndSettle();
        }

        await openAndPickCrown();
        await tester.tap(size.height < 500 ? find.byTooltip('Back') : find.text('Back'));
        await tester.pumpAndSettle();
        expect(avatars.avatar, isNull);

        await openAndPickCrown();
        await tester.tap(find.text('Save avatar'));
        await tester.pumpAndSettle();
        expect(avatars.avatar?.hat, AvatarHat.crown);
        expect(find.text('Your avatar is saved'), findsOneWidget);
      });
    }
  });

  group('Movement', () {
    Widget app({required int cheers, bool hidden = false, bool still = false}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: IndexedStack(
              index: hidden ? 1 : 0,
              children: [
                Center(child: HobitAvatar(avatar: _king, size: 50, live: true, cheers: cheers)),
                const SizedBox(),
              ],
            ),
          ),
        );

    /// Whether anything moves within the next [seconds].
    Future<bool> moves(WidgetTester tester, {int seconds = 6}) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (tester.hasRunningAnimations) return true;
      }
      return false;
    }

    testWidgets('moves now and then, with rests in between', (tester) async {
      await tester.pumpWidget(app(cheers: 0));
      expect(tester.hasRunningAnimations, isFalse);
      expect(await moves(tester), isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(await moves(tester), isTrue);
    });

    testWidgets('is happy about one more finished habit, not one less', (tester) async {
      await tester.pumpWidget(app(cheers: 1));
      await tester.pumpWidget(app(cheers: 2));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(cheers: 1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('rests on a hidden tab and when motion is reduced', (tester) async {
      await tester.pumpWidget(app(cheers: 0, hidden: true));
      expect(await moves(tester), isFalse);
      await tester.pumpWidget(app(cheers: 1, still: true));
      expect(await moves(tester), isFalse);
      await tester.pumpWidget(app(cheers: 1));
      expect(await moves(tester), isTrue);
    });

    testWidgets("rests with the iPhone's Reduce Motion", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(app(cheers: 0));
      await tester.pumpWidget(app(cheers: 1));
      expect(await moves(tester), isFalse);
    });

    testWidgets('every look can be painted in every movement', (tester) async {
      final all = [
        for (final v in AvatarHair.values) _king.copyWith(hair: v),
        for (final v in AvatarEyes.values) _king.copyWith(eyes: v),
        for (final v in AvatarMouth.values) _king.copyWith(mouth: v),
        for (final v in AvatarBeard.values) _king.copyWith(beard: v),
        for (final v in AvatarHat.values) _king.copyWith(hat: v),
        for (final v in AvatarGlasses.values) _king.copyWith(glasses: v),
        for (final v in AvatarExtra.values) _king.copyWith(extra: v),
      ];
      for (final act in AvatarAct.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Wrap(
              children: [
                for (final (i, a) in all.indexed)
                  CustomPaint(
                    size: const Size.square(40),
                    painter: AvatarPainter(
                      a,
                      act: act,
                      idle: const AlwaysStoppedAnimation(0.3),
                      joy: AlwaysStoppedAnimation(i.isEven ? 0.0 : 0.3),
                    ),
                  ),
              ],
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
