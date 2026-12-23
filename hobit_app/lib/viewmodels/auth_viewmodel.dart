import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/friend_search.dart';
import '../core/password_rules.dart';
import '../data/repositories/auth_repository.dart';

enum AuthMode { login, register }

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._auth);

  /// Wait between two emails, so nobody floods an inbox (or our daily quota).
  static const resendDelay = 60;

  final AuthRepository _auth;

  AuthMode _mode = AuthMode.login;
  bool _loading = false;
  String? _error;
  bool _welcomePending = false;
  String? _requestedNickname;
  bool _verificationResent = false;
  String? _resetSentTo;
  int _resendIn = 0;
  Timer? _resendTimer;

  AuthMode get mode => _mode;
  bool get isLogin => _mode == AuthMode.login;
  bool get isLoading => _loading;
  String? get error => _error;

  /// True from registering until the "check your inbox" step is finished.
  bool get welcomePending => _welcomePending;

  /// Nickname typed while registering. It can only be reserved once the
  /// account exists, so the verification screen takes care of that.
  String? get requestedNickname => _requestedNickname;

  /// True once more than one verification email was sent, so an older link
  /// may be lying around in the inbox.
  bool get verificationResent => _verificationResent;

  /// Address the last password reset link went to, or null.
  String? get resetSentTo => _resetSentTo;

  /// Seconds until another email can be requested.
  int get resendIn => _resendIn;

  String get email => _auth.currentUser?.email ?? '';

  void toggleMode() {
    _mode = isLogin ? AuthMode.register : AuthMode.login;
    clearError();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ---------- Validation (used by the form fields) ----------

  String? validateName(String? v) {
    if (isLogin) return null;
    if (v == null || v.trim().length < 2) return 'Please enter your name';
    return null;
  }

  /// The nickname is optional.
  String? validateNickname(String? v) {
    if (isLogin || v == null || v.trim().isEmpty) return null;
    return FriendSearch.nicknameProblem(v);
  }

  String? validateEmail(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your email';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    return ok ? null : 'Please enter a valid email address';
  }

  String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Please enter your password';
    if (!isLogin && !PasswordRule.allMet(v)) return 'Your password is not strong enough yet';
    return null;
  }

  String? validateConfirm(String? v, String password) {
    if (isLogin) return null;
    if (v == null || v.isEmpty) return 'Please type your password again';
    return v == password ? null : 'The passwords do not match';
  }

  // ---------- Actions ----------

  Future<void> logIn({required String email, required String password}) =>
      _run(() => _auth.signIn(email: email, password: password));

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String nickname = '',
  }) async {
    // Set before the account exists: the app switches screens as soon as
    // Firebase reports the new user.
    _welcomePending = true;
    _requestedNickname = nickname.trim().isEmpty ? null : nickname.trim();
    final created =
        await _run(() => _auth.register(name: name, email: email, password: password));
    if (!created && _auth.currentUser == null) {
      _welcomePending = false;
      _requestedNickname = null;
      notifyListeners();
      return;
    }
    _verificationResent = false;
    _resendIn = 0; // a password reset just before must not block this email
    await sendVerification();
  }

  Future<void> signInWithGoogle() => _run(_auth.signInWithGoogle);

  /// Sends the verification link to the signed-in user.
  Future<void> sendVerification() async {
    if (_resendIn > 0) return;
    if (await _run(_auth.sendEmailVerification)) _startResendTimer();
  }

  /// Sends a new link when the first one was lost or has expired.
  Future<void> resendVerification() async {
    if (_resendIn > 0) return;
    await sendVerification();
    if (_error != null) return;
    _verificationResent = true;
    notifyListeners();
  }

  /// Returns true once the link in the email has been opened. With [quiet]
  /// nothing is shown when it has not (used when returning to the app).
  Future<bool> checkVerified({bool quiet = false}) async {
    if (quiet) {
      try {
        return await _auth.refreshEmailVerified();
      } catch (_) {
        return false;
      }
    }
    var verified = false;
    final ok = await _run(() async => verified = await _auth.refreshEmailVerified());
    if (ok && !verified) {
      _error = 'Not verified yet. If the link says it has expired, tap "Send again" '
          'and open only the newest email.';
      notifyListeners();
    }
    return verified;
  }

  /// Leaves the "check your inbox" step and opens the app.
  void finishWelcome() {
    _resetFlow();
    notifyListeners();
  }

  /// Logs out from the verification step, e.g. after a typo in the address.
  Future<void> signOut() async {
    await _run(_auth.signOut);
    _resetFlow();
    notifyListeners();
  }

  /// Returns true when a reset link is on its way.
  Future<bool> resetPassword(String email) async {
    if (_resendIn > 0 && _resetSentTo == email.trim()) return false;
    final ok = await _run(() async {
      try {
        await _auth.sendPasswordReset(email);
      } on FirebaseAuthException catch (e) {
        // Do not reveal who has an account.
        if (e.code != 'user-not-found') rethrow;
      }
    });
    if (ok) {
      _resetSentTo = email.trim();
      _startResendTimer();
      notifyListeners();
    }
    return ok;
  }

  /// Clears what the reset screen remembered from the last time.
  void startPasswordReset() {
    _resetSentTo = null;
    clearError();
  }

  void _resetFlow() {
    _welcomePending = false;
    _requestedNickname = null;
    _mode = AuthMode.login;
    _error = null;
    _resendTimer?.cancel();
    _resendIn = 0;
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _resendIn = resendDelay;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      _resendIn--;
      if (_resendIn <= 0) t.cancel();
      notifyListeners();
    });
    notifyListeners();
  }

  /// Returns true when [action] finished without an error.
  Future<bool> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _message(e.code);
      return false;
    } catch (e) {
      debugPrint('Auth error: $e');
      _error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String _message(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address looks wrong.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect. If you signed up with Google, '
            'use "Continue with Google".';
      case 'email-already-in-use':
        return 'An account already exists for this email. Try logging in.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'network-request-failed':
        return 'No internet connection. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'web-context-canceled': // Android
      case 'web-context-cancelled': // iOS
      case 'canceled':
      case 'popup-closed-by-user':
        return 'Google sign-in was cancelled.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    super.dispose();
  }
}
