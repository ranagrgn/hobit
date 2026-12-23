import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../data/remote/firestore_service.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/avatar_repository.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../models/app_user.dart';
import '../services/notification_service.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'intro_view.dart';
import 'login_view.dart';
import 'main_shell.dart';
import 'verify_email_view.dart';
import 'widgets/hobit_logo.dart';

/// Shows the Login screen or the signed-in app, and opens the user's local
/// data + starts synchronisation after sign-in.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AppUser?>? _sub;
  AppUser? _user;
  bool _checking = true;
  bool _opening = false;

  // The intro only plays when the app starts signed out, not after a log out.
  bool _showIntro = true;

  @override
  void initState() {
    super.initState();
    _sub = context.read<AuthRepository>().authStateChanges().listen(_onAuthChanged);
  }

  Future<void> _onAuthChanged(AppUser? user) async {
    final repo = context.read<HabitRepository>();
    final buddies = context.read<BuddyRepository>();
    final avatars = context.read<AvatarRepository>();
    if (user == null) {
      buddies.closeSession();
      avatars.closeSession();
      await repo.closeSession();
      if (!mounted) return;
      setState(() {
        _user = null;
        _checking = false;
      });
      return;
    }

    // Same person with a new name (just registered): only update the profile.
    if (_user?.uid == user.uid) {
      if (_user!.name == user.name) return;
      _user = user;
      buddies.openForUser(user);
      unawaited(context
          .read<FirestoreService>()
          .upsertUserProfile(user)
          .catchError((Object _) {}));
      return;
    }

    setState(() {
      _user = user;
      _checking = false;
      _opening = true;
      _showIntro = false;
    });
    final notifications = context.read<NotificationService>();
    final remote = context.read<FirestoreService>();
    buddies.openForUser(user);
    unawaited(avatars.openForUser(user.uid));
    await repo.openForUser(user.uid);
    unawaited(remote.upsertUserProfile(user).catchError((Object _) {}));
    unawaited(notifications.requestPermission());
    if (mounted) setState(() => _opening = false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_checking || _opening) return const _Splash();
    if (_user == null) return IntroGate(play: _showIntro, child: const LoginView());
    // Only right after registering. Existing accounts are never held up here;
    // they can verify their address from Settings.
    if (context.select<AuthViewModel, bool>((vm) => vm.welcomePending)) {
      return VerifyEmailView(onDone: context.read<AuthViewModel>().finishWelcome, isWelcome: true);
    }
    return MainShell(key: ValueKey(_user!.uid));
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HobitLogo(size: 50),
            const SizedBox(height: 16),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: context.colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
