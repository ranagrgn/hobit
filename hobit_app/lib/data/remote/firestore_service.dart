import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../models/completion.dart';
import '../../models/habit.dart';

/// Cloud Firestore access. Data layout:
///
///   users/{uid}                      -> profile (email, displayName, avatar)
///   users/{uid}/habits/{habitId}      -> Habit
///   users/{uid}/completions/{id}      -> Completion (id = habitId_yyyy-MM-dd)
///
/// Security rules (firestore.rules) only allow a user to touch their own tree.
class FirestoreService {
  FirestoreService([FirebaseFirestore? firestore])
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _habits(String uid) =>
      _user(uid).collection('habits');

  CollectionReference<Map<String, dynamic>> _completions(String uid) =>
      _user(uid).collection('completions');

  /// Generates a unique id locally (works offline).
  String newId() => _db.collection('users').doc().id;

  Future<void> upsertUserProfile(AppUser user) =>
      _user(user.uid).set(user.toFirestore(), SetOptions(merge: true));

  Future<String?> fetchAvatar(String uid) async {
    final value = (await _user(uid).get()).data()?['avatar'];
    return value is String ? value : null;
  }

  Future<void> saveAvatar(String uid, String code) =>
      _user(uid).set({'avatar': code}, SetOptions(merge: true));

  Future<void> upsertHabit(String uid, Habit habit) =>
      _habits(uid).doc(habit.id).set(habit.toFirestore());

  Future<void> upsertCompletion(String uid, Completion c) =>
      _completions(uid).doc(c.id).set(c.toFirestore());

  Future<List<Habit>> fetchHabits(String uid) async {
    final snap = await _habits(uid).get();
    return snap.docs
        .map((d) => Habit.fromFirestore(d.id, uid, d.data()))
        .toList();
  }

  Future<List<Completion>> fetchCompletions(String uid) async {
    final snap = await _completions(uid).get();
    return snap.docs.map((d) => Completion.fromFirestore(uid, d.data())).toList();
  }
}
