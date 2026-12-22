import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/app_dates.dart';
import '../../core/friend_search.dart';
import '../../models/app_user.dart';
import '../../models/avatar.dart';
import '../../models/buddy.dart';
import '../../models/friend.dart';
import '../remote/buddy_service.dart';

/// Live list of the user's duo streaks and invitations.
class BuddyRepository extends ChangeNotifier {
  BuddyRepository(this._service);

  final BuddyService _service;

  AppUser? _me;
  StreamSubscription<List<Buddy>>? _sub;
  List<Buddy> _buddies = [];
  String? _nickname;
  Avatar? _myAvatar;

  /// The avatar last sent to each duo, so a refused write is not repeated.
  final Map<String, Avatar> _sentAvatars = {};

  String? get uid => _me?.uid;
  String get myName => _me?.name ?? '';

  /// My unique nickname, or null when not chosen (or not loaded) yet.
  String? get nickname => _nickname;

  /// Invitations other people sent to me that I have not answered yet.
  List<Buddy> get incomingInvites => _buddies
      .where((b) => b.isPending && b.invitedBy != _me?.uid)
      .toList();

  List<Buddy> get activeBuddies => _buddies.where((b) => b.isActive).toList();

  Buddy? byId(String? id) {
    if (id == null) return null;
    for (final b in _buddies) {
      if (b.id == id) return b;
    }
    return null;
  }

  void openForUser(AppUser me) {
    final old = _me;
    if (old?.uid == me.uid) {
      if (old!.name == me.name) return;
      // The name arrives a moment after registration: publish it again.
      _me = me;
      _publish(me);
      return;
    }
    _sub?.cancel();
    _me = me;
    _buddies = [];
    _nickname = null;
    _myAvatar = null;
    _sentAvatars.clear();
    _publish(me);
    unawaited(_loadNickname(me.uid));
    _sub = _service.watchFor(me.uid).listen(
      (list) {
        _buddies = list;
        _sendAvatar();
        notifyListeners();
      },
      onError: (Object e) => debugPrint('Buddy stream error: $e'),
    );
    notifyListeners();
  }

  void _publish(AppUser me) {
    unawaited(_service.publishLookup(me).catchError((Object e) {
      debugPrint('publishLookup failed: $e');
    }));
  }

  Future<void> _loadNickname(String uid) async {
    try {
      final value = await _service.fetchNickname(uid);
      if (_me?.uid != uid || value == null) return;
      _nickname = value;
      notifyListeners();
    } catch (e) {
      debugPrint('Loading the nickname failed: $e');
    }
  }

  /// Shows my avatar to my duo friends, now and in duos that start later.
  void shareAvatar(Avatar avatar) {
    _myAvatar = avatar;
    _sendAvatar();
  }

  void _sendAvatar() {
    final uid = _me?.uid;
    final avatar = _myAvatar;
    if (uid == null || avatar == null) return;
    for (final b in _buddies) {
      final shared = b.isActive || (b.isPending && b.invitedBy == uid);
      if (!shared || b.avatars[uid] == avatar || _sentAvatars[b.id] == avatar) continue;
      _sentAvatars[b.id] = avatar;
      unawaited(_service
          .setAvatar(buddyId: b.id, uid: uid, code: avatar.code)
          .catchError((Object e) => debugPrint('Sharing the avatar failed: $e')));
    }
  }

  /// Saves a new nickname. Throws a [BuddyException] with a readable reason.
  Future<void> setNickname(String text) async {
    final me = _me;
    if (me == null) throw BuddyException('Please log in again.');
    final problem = FriendSearch.nicknameProblem(text);
    if (problem != null) throw BuddyException(problem);
    final value = FriendSearch.cleanNickname(text);
    await _service.setNickname(me.uid, value);
    if (_me?.uid != me.uid) return;
    _nickname = value;
    notifyListeners();
  }

  /// People matching a name, "@nickname" or email address, without myself.
  Future<List<Friend>> searchFriends(String query) async {
    final found = await _service.search(query);
    return found.where((f) => f.uid != _me?.uid).toList();
  }

  void closeSession() {
    _sub?.cancel();
    _sub = null;
    _me = null;
    _buddies = [];
    _nickname = null;
    _myAvatar = null;
    _sentAvatars.clear();
    notifyListeners();
  }

  /// Creates the invitation for a friend picked in the search.
  /// Returns the new buddy id to store on the habit.
  Future<String> invite({
    required Friend friend,
    required String habitTitle,
    required List<int> repeatDays,
    int targetValue = 1,
  }) async {
    final me = _me;
    if (me == null) throw BuddyException('Please log in again.');
    if (friend.uid == me.uid) {
      throw BuddyException('You cannot invite yourself.');
    }
    final id = _service.newId();
    try {
      await _service.createInvite(
        buddyId: id,
        me: me,
        friendUid: friend.uid,
        friendName: friend.name,
        habitTitle: habitTitle,
        repeatDays: repeatDays,
        targetValue: targetValue,
      );
    } catch (_) {
      throw BuddyException('Could not send the invitation. Check your connection.');
    }
    return id;
  }

  Future<void> accept(Buddy b) => _service.setStatus(b.id, Buddy.active);

  Future<void> decline(Buddy b) => _service.setStatus(b.id, Buddy.declined);

  Future<void> leave(String buddyId) => _service.setStatus(buddyId, Buddy.ended);

  Future<void> checkIn(String buddyId, DateTime day, bool done) async {
    final me = _me;
    if (me == null) return;
    await _service.setCheckin(
      buddyId: buddyId,
      uid: me.uid,
      dateKey: AppDates.key(day),
      done: done,
    );
  }

  String friendName(Buddy b) => b.nameOf(b.otherUid(_me?.uid ?? ''));

  /// Null when my friend has not made an avatar yet.
  Avatar? friendAvatar(Buddy b) => b.avatars[b.otherUid(_me?.uid ?? '')];

  bool friendDone(Buddy b, DateTime day) => b.didCheckIn(b.otherUid(_me?.uid ?? ''), day);

  int streak(Buddy b) => b.streak(AppDates.today());

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
