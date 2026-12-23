import 'package:flutter/foundation.dart';

import '../local/local_database.dart';
import '../remote/buddy_service.dart';
import '../remote/firestore_service.dart';
import 'auth_repository.dart';
import 'avatar_repository.dart';
import 'buddy_repository.dart';
import 'habit_repository.dart';

/// Permanently deletes an account together with everything stored about it.
class AccountRepository {
  AccountRepository({
    required this._auth,
    required this._local,
    required this._remote,
    required this._buddyService,
    required this._habits,
    required this._buddies,
    required this._avatars,
  });

  final AuthRepository _auth;
  final LocalDatabase _local;
  final FirestoreService _remote;
  final BuddyService _buddyService;
  final HabitRepository _habits;
  final BuddyRepository _buddies;
  final AvatarRepository _avatars;

  /// Password accounts pass their [password], Google accounts null.
  ///
  /// The login is deleted after the cloud data, because the security rules only
  /// let the owner delete it. If a step fails, the user is still logged in, the
  /// data on the phone is untouched and the whole thing can be repeated.
  Future<void> delete({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in user');
    await _auth.confirmIdentity(password: password);

    // Closed first, so that no sync writes something back in the meantime.
    // This also cancels the reminders.
    _buddies.closeSession();
    _avatars.closeSession();
    await _habits.closeSession();
    try {
      await _buddyService.deleteAllFor(user.uid);
      await _remote.deleteUserData(user.uid);
      await _auth.deleteUser();
    } catch (_) {
      _buddies.openForUser(user);
      await _avatars.openForUser(user.uid);
      await _habits.openForUser(user.uid);
      rethrow;
    }
    await _local.deleteAllFor(user.uid);
    try {
      await _remote.clearCache();
    } catch (e) {
      debugPrint('Clearing the offline copy failed: $e');
    }
  }
}
