import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_viewmodel.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/common.dart';

/// Emails a link to choose a new password. Opened from the login screen
/// ("Forgot password?") and, with [isChange], from Settings.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key, this.email = '', this.isChange = false});

  final String email;
  final bool isChange;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send(AuthViewModel vm) async {
    FocusScope.of(context).unfocus();
    if (!_sent && !(_formKey.currentState?.validate() ?? false)) return;
    final ok = await vm.resetPassword(_email.text);
    if (ok && mounted) setState(() => _sent = true);
  }

  void _editAddress(AuthViewModel vm) {
    vm.startPasswordReset();
    setState(() => _sent = false);
  }

  void _close(AuthViewModel vm) {
    vm.startPasswordReset();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final address = _email.text.trim();

    if (_sent) {
      return AuthPage(
        icon: Icons.mark_email_read_outlined,
        title: 'Check your inbox',
        text: widget.isChange
            ? 'We sent a link to $address. Open it to choose a new password. '
                'You may have to log in again afterwards.'
            : 'If there is a hobit account for $address, a link to choose a new '
                'password is on its way. Then come back and log in.',
        children: [
          const AuthMessage(
            text: 'Nothing there after a minute? Look in your spam or junk folder.',
            isError: false,
          ),
          if (vm.error != null) ...[
            const SizedBox(height: 12),
            AuthMessage(text: vm.error!, isError: true),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: widget.isChange ? 'Done' : 'Back to log in',
            loading: vm.isLoading,
            onPressed: () => _close(vm),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: vm.isLoading || vm.resendIn > 0 ? null : () => _send(vm),
            child: Text(vm.resendIn > 0 ? 'Send again in ${vm.resendIn} s' : 'Send again'),
          ),
          if (!widget.isChange)
            TextButton(
              onPressed: vm.isLoading ? null : () => _editAddress(vm),
              child: const Text('Use a different email'),
            ),
        ],
      );
    }

    return AuthPage(
      top: BackLink(onTap: () => _close(vm)),
      icon: Icons.lock_reset,
      title: widget.isChange ? 'Change password' : 'Forgot your password?',
      text: widget.isChange
          ? 'We will email you a link to choose a new password.'
          : 'No problem. Enter the email address of your account and we will '
              'send you a link to choose a new password.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Email address'),
              TextFormField(
                controller: _email,
                readOnly: widget.isChange,
                autofocus: widget.email.isEmpty,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.send,
                autofillHints: const [AutofillHints.email],
                autovalidateMode: AutovalidateMode.onUnfocus,
                onFieldSubmitted: (_) => _send(vm),
                decoration: const InputDecoration(hintText: 'alex@university.edu'),
                validator: vm.validateEmail,
              ),
            ],
          ),
        ),
        if (vm.error != null) ...[
          const SizedBox(height: 12),
          AuthMessage(text: vm.error!, isError: true),
        ],
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Send reset link',
          loading: vm.isLoading,
          onPressed: () => _send(vm),
        ),
      ],
    );
  }
}
