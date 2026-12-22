import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/app_dates.dart';
import '../../models/app_user.dart';
import '../../models/buddy.dart';
import '../remote/buddy_service.dart';

/// Live list of the user's duo streaks and invitations.
class BuddyRepository extends ChangeNotifier {
  BuddyRepository(this._service);

  final BuddyService _service;

  AppUser? _me;
  StreamSubscription<List<Buddy>>? _sub;
  List<Buddy> _buddies = [];

  String? get uid => _me?.uid;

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
    if (_me?.uid == me.uid) return;
    _sub?.cancel();
    _me = me;
    _buddies = [];
    unawaited(_service.publishLookup(me).catchError((Object e) {
      debugPrint('publishLookup failed: $e');
    }));
    _sub = _service.watchFor(me.uid).listen(
      (list) {
        _buddies = list;
        notifyListeners();
      },
      onError: (Object e) => debugPrint('Buddy stream error: $e'),
    );
    notifyListeners();
  }

  void closeSession() {
    _sub?.cancel();
    _sub = null;
    _me = null;
    _buddies = [];
    notifyListeners();
  }

  /// Validates the friend's email and creates the invitation.
  /// Returns the new buddy id to store on the habit.
  Future<String> invite({
    required String friendEmail,
    required String habitTitle,
    required List<int> repeatDays,
    int targetValue = 1,
  }) async {
    final me = _me;
    if (me == null) throw BuddyException('Please log in again.');
    if (friendEmail.trim().toLowerCase() == me.email.trim().toLowerCase()) {
      throw BuddyException('You cannot invite yourself.');
    }
    final friend = await _service.findByEmail(friendEmail);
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

  bool friendDone(Buddy b, DateTime day) => b.didCheckIn(b.otherUid(_me?.uid ?? ''), day);

  int streak(Buddy b) => b.streak(AppDates.today());

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
