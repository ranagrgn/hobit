import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/friend_search.dart';
import '../../models/app_user.dart';
import '../../models/buddy.dart';
import '../../models/friend.dart';
import 'firestore_service.dart';

class BuddyException implements Exception {
  BuddyException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Firestore access for duo streaks.
///
///   userLookup/{email}  -> { uid, name }   (find a friend by email)
///   profiles/{uid}      -> { name, nameKeys, nickname }   (find by name)
///   nicknames/{name}    -> { uid }   (keeps nicknames unique)
///   buddies/{buddyId}   -> Buddy
class BuddyService {
  BuddyService([FirebaseFirestore? firestore])
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _timeout = Duration(seconds: 10);
  static const _maxResults = 10;

  CollectionReference<Map<String, dynamic>> get _buddies => _db.collection('buddies');

  String newId() => _buddies.doc().id;

  CollectionReference<Map<String, dynamic>> get _profiles => _db.collection('profiles');

  CollectionReference<Map<String, dynamic>> get _nicknames => _db.collection('nicknames');

  /// Makes the signed-in user findable by email address and by name.
  /// The public profile never contains the email address.
  Future<void> publishLookup(AppUser user) async {
    final email = user.email.trim().toLowerCase();
    await Future.wait([
      if (email.isNotEmpty)
        _db.collection('userLookup').doc(email).set({'uid': user.uid, 'name': user.name}),
      _profiles.doc(user.uid).set({
        'name': user.name,
        'nameKeys': FriendSearch.keysFor(user.name),
      }, SetOptions(merge: true)),
    ]);
  }

  Future<String?> fetchNickname(String uid) async =>
      (await _profiles.doc(uid).get().timeout(_timeout)).data()?['nickname'] as String?;

  /// Reserves [nickname] for [uid] and frees the old one. Both happen in one
  /// transaction, so two people can never get the same nickname.
  Future<void> setNickname(String uid, String nickname) async {
    try {
      await _db.runTransaction<void>((tx) async {
        final profileRef = _profiles.doc(uid);
        final claimRef = _nicknames.doc(nickname);
        final profile = await tx.get(profileRef);
        final claim = await tx.get(claimRef);
        if (claim.exists && claim.data()?['uid'] != uid) {
          throw BuddyException('@$nickname is already taken. Try another one.');
        }
        final old = profile.data()?['nickname'] as String?;
        tx.set(claimRef, {'uid': uid});
        tx.set(profileRef, {'nickname': nickname}, SetOptions(merge: true));
        if (old != null && old != nickname) tx.delete(_nicknames.doc(old));
      }, timeout: _timeout);
    } on BuddyException {
      rethrow;
    } catch (e) {
      throw _friendly(e, 'Could not save the nickname. Check your connection.');
    }
  }

  /// Finds people by full email address, "@nickname" or (part of) a name.
  /// An empty list means that nobody was found.
  Future<List<Friend>> search(String query) async {
    try {
      if (FriendSearch.isEmail(query)) return await _byEmail(query);
      final nickname = FriendSearch.cleanNickname(query);
      if (nickname.length < FriendSearch.minQuery) return const [];
      final results = await Future.wait([
        _profiles
            .where('nickname', isGreaterThanOrEqualTo: nickname)
            .where('nickname', isLessThan: '$nickname\uf8ff')
            .limit(_maxResults)
            .get(),
        if (!query.trim().startsWith('@'))
          _profiles
              .where('nameKeys', arrayContains: FriendSearch.keyOf(query))
              .limit(_maxResults)
              .get(),
      ]).timeout(_timeout);
      final found = <String, Friend>{};
      for (final doc in results.expand((r) => r.docs)) {
        found[doc.id] = Friend(
          uid: doc.id,
          name: (doc.data()['name'] as String?) ?? 'hobit user',
          nickname: doc.data()['nickname'] as String?,
        );
      }
      return found.values.toList();
    } catch (e) {
      throw _friendly(e, 'Searching for a friend needs an internet connection.');
    }
  }

  Future<List<Friend>> _byEmail(String email) async {
    final key = email.trim().toLowerCase();
    final snap = await _db.collection('userLookup').doc(key).get().timeout(_timeout);
    final data = snap.data();
    if (data == null) return const [];
    return [Friend(uid: data['uid'] as String, name: (data['name'] as String?) ?? key)];
  }

  BuddyException _friendly(Object e, String fallback) =>
      e is FirebaseException && e.code == 'permission-denied'
          ? BuddyException('Friend search is not switched on in the cloud yet. '
              'You can still add a friend by email.')
          : BuddyException(fallback);

  Stream<List<Buddy>> watchFor(String uid) => _buddies
      .where('members', arrayContains: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => Buddy.fromFirestore(d.id, d.data())).toList());

  Future<void> createInvite({
    required String buddyId,
    required AppUser me,
    required String friendUid,
    required String friendName,
    required String habitTitle,
    required List<int> repeatDays,
    int targetValue = 1,
  }) {
    return _buddies.doc(buddyId).set({
      'members': [me.uid, friendUid],
      'memberNames': {me.uid: me.name, friendUid: friendName},
      'habitTitle': habitTitle,
      'repeatDays': repeatDays,
      'targetValue': targetValue,
      'status': Buddy.pending,
      'invitedBy': me.uid,
      'checkins': <String, dynamic>{},
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(_timeout);
  }

  Future<void> setStatus(String buddyId, String status) =>
      _buddies.doc(buddyId).update({'status': status});

  /// Records (or removes) today's check-in for one member.
  Future<void> setCheckin({
    required String buddyId,
    required String uid,
    required String dateKey,
    required bool done,
  }) =>
      _buddies.doc(buddyId).update({FieldPath(['checkins', dateKey, uid]): done});

  /// Permanently deletes what makes [uid] findable (email, name, nickname) and
  /// every duo they are in. A duo record contains the names and check-ins of
  /// both members; the friend's own habit is stored elsewhere and stays.
  Future<void> deleteAllFor(String uid) async {
    const fromServer = GetOptions(source: Source.server);
    final found = await Future.wait([
      _db.collection('userLookup').where('uid', isEqualTo: uid).get(fromServer),
      _buddies.where('members', arrayContains: uid).get(fromServer),
    ]).timeout(_timeout);
    final profile = await _profiles.doc(uid).get(fromServer).timeout(_timeout);
    final nickname = profile.data()?['nickname'] as String?;
    await FirestoreService.deleteDocuments(_db, [
      for (final snap in found)
        for (final d in snap.docs) d.reference,
      if (nickname != null) _nicknames.doc(nickname),
      _profiles.doc(uid),
    ]);
  }

  /// Shows [uid]'s avatar to the other member of the duo.
  Future<void> setAvatar({
    required String buddyId,
    required String uid,
    required String code,
  }) =>
      _buddies.doc(buddyId).update({FieldPath(['avatars', uid]): code});
}
