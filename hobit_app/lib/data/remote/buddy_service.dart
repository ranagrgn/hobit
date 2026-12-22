import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../models/buddy.dart';

class BuddyException implements Exception {
  BuddyException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Firestore access for duo streaks.
///
///   userLookup/{email}  -> { uid, name }   (lets friends find each other by email)
///   buddies/{buddyId}   -> Buddy
class BuddyService {
  BuddyService([FirebaseFirestore? firestore])
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _timeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> get _buddies => _db.collection('buddies');

  String newId() => _buddies.doc().id;

  /// Makes the signed-in user findable by their email address.
  Future<void> publishLookup(AppUser user) async {
    final email = user.email.trim().toLowerCase();
    if (email.isEmpty) return;
    await _db.collection('userLookup').doc(email).set({
      'uid': user.uid,
      'name': user.name,
    });
  }

  Future<({String uid, String name})> findByEmail(String email) async {
    final key = email.trim().toLowerCase();
    final DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _db.collection('userLookup').doc(key).get().timeout(_timeout);
    } catch (_) {
      throw BuddyException('Inviting a friend needs an internet connection.');
    }
    final data = snap.data();
    if (!snap.exists || data == null) {
      throw BuddyException(
          'No hobit account uses $key. Ask your friend to sign up and log in once.');
    }
    return (uid: data['uid'] as String, name: (data['name'] as String?) ?? key);
  }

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
}
