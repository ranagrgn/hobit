import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';

enum AuthMode { login, register }

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._auth);

  final AuthRepository _auth;

  AuthMode _mode = AuthMode.login;
  bool _loading = false;
  String? _error;
  String? _info;

  AuthMode get mode => _mode;
  bool get isLogin => _mode == AuthMode.login;
  bool get isLoading => _loading;
  String? get error => _error;
  String? get info => _info;

  void toggleMode() {
    _mode = isLogin ? AuthMode.register : AuthMode.login;
    _error = null;
    _info = null;
    notifyListeners();
  }

  // ---------- Validation (used by the form fields) ----------

  String? validateName(String? v) {
    if (isLogin) return null;
    if (v == null || v.trim().length < 2) return 'Please enter your name';
    return null;
  }

  String? validateEmail(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Please enter your email';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    return ok ? null : 'Please enter a valid email address';
  }

  String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Please enter your password';
    if (!isLogin && v.length < 6) return 'Use at least 6 characters';
    return null;
  }

  // ---------- Actions ----------

  Future<void> submit({
    required String name,
    required String email,
    required String password,
  }) =>
      _run(() => isLogin
          ? _auth.signIn(email: email, password: password)
          : _auth.register(name: name, email: email, password: password));

  Future<void> signInWithGoogle() => _run(_auth.signInWithGoogle);

  Future<void> resetPassword(String email) async {
    if (validateEmail(email) != null) {
      _error = 'Type your email above first, then tap "Forgot password?".';
      _info = null;
      notifyListeners();
      return;
    }
    await _run(() => _auth.sendPasswordReset(email));
    if (_error == null) {
      _info = 'Password reset link sent to ${email.trim()}.';
      notifyListeners();
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    _info = null;
    notifyListeners();
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      _error = _message(e.code);
    } catch (e) {
      debugPrint('Auth error: $e');
      _error = 'Something went wrong. Please try again.';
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
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account already exists for this email. Try logging in.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 6 characters).';
      case 'network-request-failed':
        return 'No internet connection. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'web-context-canceled':
      case 'canceled':
      case 'popup-closed-by-user':
        return 'Google sign-in was cancelled.';
      default:
        return 'Could not sign in ($code).';
    }
  }
}
