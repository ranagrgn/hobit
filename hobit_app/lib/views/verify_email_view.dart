import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/remote/buddy_service.dart';
import '../data/repositories/buddy_repository.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/common.dart';

/// "Check your inbox" step. Shown once after registering ([isWelcome]) and
/// from Settings while the address is not verified.
class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key, required this.onDone, this.isWelcome = false});

  final VoidCallback onDone;
  final bool isWelcome;

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  late final AppLifecycleListener _lifecycle;
  String? _nicknameProblem;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // Coming back from the mail app: check without having to tap anything.
    _lifecycle = AppLifecycleListener(onResume: () => _check(quiet: true));
    if (widget.isWelcome) _saveNickname();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _saveNickname() async {
    final nickname = context.read<AuthViewModel>().requestedNickname;
    if (nickname == null) return;
    try {
      await context.read<BuddyRepository>().setNickname(nickname);
    } on BuddyException catch (e) {
      if (mounted) setState(() => _nicknameProblem = e.message);
    }
  }

  Future<void> _check({bool quiet = false}) async {
    final verified = await context.read<AuthViewModel>().checkVerified(quiet: quiet);
    if (!verified || !mounted || _done) return;
    _done = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your email address is verified')),
    );
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return AuthPage(
      top: widget.isWelcome ? null : BackLink(onTap: widget.onDone),
      icon: Icons.mark_email_unread_outlined,
      title: 'Verify your email',
      text: widget.isWelcome
          ? 'We sent a link to ${vm.email}. Open it, then come back here.'
          : 'Send a link to ${vm.email}, open it, then come back here.',
      children: [
        AuthMessage(
          text: vm.verificationResent
              ? 'A new link is on its way. Open only the newest email, '
                  'older links may no longer work.'
              : 'Nothing there after a minute? Look in your spam or junk folder.',
          isError: false,
        ),
        if (vm.error != null) ...[
          const SizedBox(height: 12),
          AuthMessage(text: vm.error!, isError: true),
        ],
        if (_nicknameProblem != null) ...[
          const SizedBox(height: 12),
          AuthMessage(
            text: 'Your nickname was not saved. $_nicknameProblem '
                'You can choose one in Settings.',
            isError: true,
          ),
        ],
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'I have verified my email',
          loading: vm.isLoading,
          onPressed: _check,
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: vm.isLoading || vm.resendIn > 0 ? null : vm.resendVerification,
          child: Text(
            vm.resendIn > 0
                ? 'Send again in ${vm.resendIn} s'
                : widget.isWelcome
                    ? 'Send again'
                    : 'Send the link',
          ),
        ),
        if (widget.isWelcome) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: vm.isLoading ? null : widget.onDone,
            child: const Text('Do this later'),
          ),
          TextButton(
            onPressed: vm.isLoading ? null : vm.signOut,
            child: const Text('Wrong address? Log out'),
          ),
        ],
      ],
    );
  }
}
