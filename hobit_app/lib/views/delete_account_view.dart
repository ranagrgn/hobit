import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/screen_fit.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../viewmodels/delete_account_viewmodel.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/common.dart';

Future<void> openDeleteAccount(BuildContext context) => Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (c) => DeleteAccountViewModel(c.read<AccountRepository>()),
          child: const DeleteAccountView(),
        ),
      ),
    );

/// Says what will be deleted, asks for the password (or the Google account)
/// once more and deletes the account.
class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({super.key});

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView> {
  // Read once: the user is gone by the time the page closes.
  late final _user = context.read<AuthRepository>().currentUser;
  late final _hasPassword = _user?.hasPassword ?? false;
  final _password = TextEditingController();
  bool _hidden = true;

  static const _deleted = [
    'Your habits, history and reminders',
    'Your name, nickname, email address and avatar',
    'Habits you share with friends. Your friends keep their own habit, '
        'but the shared streak ends',
  ];

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete(DeleteAccountViewModel vm) async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final done = await vm.delete(password: _hasPassword ? _password.text : null);
    if (!done) return;
    navigator.popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      const SnackBar(content: Text('Your account and all your data were deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DeleteAccountViewModel>();
    final email = _user?.email ?? '';

    return PopScope(
      canPop: !vm.isDeleting,
      child: AuthPage(
        top: BackLink(onTap: () => Navigator.maybePop(context)),
        icon: Icons.delete_outline,
        title: 'Delete your account?',
        text: 'This deletes the account $email and everything hobit stores about you, '
            'in the cloud and on this phone. It cannot be undone.',
        children: [
          for (final item in _deleted)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.remove_circle_outline, size: 18, color: context.colors.error),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: const TextStyle(fontSize: 14, height: 1.35))),
                ],
              ),
            ),
          SizedBox(height: context.fit(14, 8)),
          if (_hasPassword) ...[
            const FieldLabel('Your password'),
            TextField(
              controller: _password,
              enabled: !vm.isDeleting,
              obscureText: _hidden,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                hintText: 'To make sure it is you',
                suffixIcon: IconButton(
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: Icon(
                    _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                ),
              ),
            ),
          ] else
            Text(
              'To make sure it is you, Google will ask you to choose your account once more.',
              style: TextStyle(fontSize: 13, height: 1.4, color: context.colors.textSecondary),
            ),
          if (vm.error != null) ...[
            const SizedBox(height: 12),
            AuthMessage(text: vm.error!, isError: true),
          ],
          const SizedBox(height: 20),
          Theme(
            data: Theme.of(context).copyWith(
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.error,
                  disabledBackgroundColor: context.colors.error.withValues(alpha: 0.45),
                  foregroundColor: context.colors.onPrimary,
                ).merge(Theme.of(context).elevatedButtonTheme.style),
              ),
            ),
            child: PrimaryButton(
              label: 'Delete my account',
              loading: vm.isDeleting,
              onPressed: () => _delete(vm),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: vm.isDeleting ? null : () => Navigator.maybePop(context),
            child: const Text('Keep my account'),
          ),
        ],
      ),
    );
  }
}
