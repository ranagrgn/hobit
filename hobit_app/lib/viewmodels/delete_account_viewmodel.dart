import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/repositories/account_repository.dart';

class DeleteAccountViewModel extends ChangeNotifier {
  DeleteAccountViewModel(this._account);

  final AccountRepository _account;

  bool _deleting = false;
  String? _error;

  bool get isDeleting => _deleting;
  String? get error => _error;

  /// Returns true when the account and its data are gone. Google accounts pass
  /// no [password]; they choose their Google account again instead.
  Future<bool> delete({String? password}) async {
    if (_deleting) return false;
    if (password != null && password.isEmpty) {
      _error = 'Please enter your password.';
      notifyListeners();
      return false;
    }
    _deleting = true;
    _error = null;
    notifyListeners();
    try {
      await _account.delete(password: password);
      return true;
    } on FirebaseException catch (e) {
      _error = _message(e.code);
    } on TimeoutException {
      _error = _offline;
    } catch (e) {
      debugPrint('Deleting the account failed: $e');
      _error = _message('unknown');
    } finally {
      _deleting = false;
      notifyListeners();
    }
    return false;
  }

  static const _offline = 'Deleting your account needs an internet connection. '
      'Check your connection and try again.';

  String _message(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'That password is not correct.';
      case 'user-mismatch':
        return 'That is a different Google account. Choose the one you use for hobit.';
      case 'web-context-canceled': // Android
      case 'web-context-cancelled': // iOS
      case 'canceled':
      case 'popup-closed-by-user':
        return 'Google was closed, so nothing was deleted.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
      case 'unavailable':
      case 'deadline-exceeded':
        return _offline;
      case 'permission-denied':
        return 'Deleting accounts is not switched on in the cloud yet. '
            'Your account was not deleted.';
      default:
        return 'Your account could not be deleted completely ($code). Please try again.';
    }
  }
}
