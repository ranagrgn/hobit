import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_user.dart';

/// Wraps Firebase Authentication (email/password + Google).
class AuthRepository {
  AuthRepository([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Fires on login and logout, and also when the profile changes: the name is
  /// set just after the account is created.
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(_toAppUser);

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    await cred.user?.reload();
  }

  /// Emails the signed-in user a link that confirms their address.
  Future<void> sendEmailVerification() async =>
      _auth.currentUser?.sendEmailVerification();

  /// Asks the server whether the link has been opened in the meantime.
  Future<bool> refreshEmailVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Google sign-in through Firebase's own provider flow, so no extra
  /// google_sign_in package is needed. On Android the SHA-1 key of the app
  /// must be added in the Firebase console (see KURULUM.md).
  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider()..addScope('email');
    if (kIsWeb) {
      await _auth.signInWithPopup(provider);
    } else {
      await _auth.signInWithProvider(provider);
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  AppUser? _toAppUser(User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          email: u.email ?? '',
          displayName: u.displayName,
          emailVerified: u.emailVerified,
          hasPassword: u.providerData.any((p) => p.providerId == 'password'),
        );
}
