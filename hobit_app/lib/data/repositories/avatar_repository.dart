import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/avatar.dart';
import '../remote/firestore_service.dart';
import 'buddy_repository.dart';
import 'settings_repository.dart';

/// The user's own avatar. It is saved on the phone first, then backed up to
/// the user's private cloud document and shown to duo friends.
class AvatarRepository extends ChangeNotifier {
  AvatarRepository({required this._settings, required this._remote, required this._buddies});

  final SettingsRepository _settings;
  final FirestoreService _remote;
  final BuddyRepository _buddies;

  String? _uid;
  Avatar? _avatar;

  /// Null until the user has made one.
  Avatar? get avatar => _avatar;

  Future<void> openForUser(String uid) async {
    if (_uid == uid) return;
    _uid = uid;
    _avatar = null;
    notifyListeners();
    try {
      final local = Avatar.tryParse(await _settings.avatar(uid));
      if (_uid != uid) return;
      if (local != null && _avatar == null) _show(local);

      final shown = _avatar;
      final cloud = Avatar.tryParse(await _remote.fetchAvatar(uid));
      // Changed on this phone while the cloud was answering: keep the change.
      if (_uid != uid || _avatar != shown) return;
      if (cloud == null) {
        if (shown != null) _backUp(uid, shown);
      } else if (cloud != shown) {
        _show(cloud);
        await _settings.setAvatar(uid, cloud.code);
      }
    } catch (e) {
      debugPrint('Loading the avatar failed: $e');
    }
  }

  Future<void> save(Avatar avatar) async {
    final uid = _uid;
    if (uid == null) return;
    _show(avatar);
    _backUp(uid, avatar);
    await _settings.setAvatar(uid, avatar.code);
  }

  void closeSession() {
    _uid = null;
    _avatar = null;
    notifyListeners();
  }

  void _show(Avatar avatar) {
    _avatar = avatar;
    _buddies.shareAvatar(avatar);
    notifyListeners();
  }

  /// Not awaited: without internet Firestore sends it later by itself.
  void _backUp(String uid, Avatar avatar) {
    unawaited(_remote.saveAvatar(uid, avatar.code).catchError((Object e) {
      debugPrint('Backing up the avatar failed: $e');
    }));
  }
}
