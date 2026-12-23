import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/screen_fit.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'forgot_password_view.dart';
import 'widgets/auth_widgets.dart';
import 'widgets/common.dart';
import 'widgets/hobit_logo.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _nickname = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  // Stays off until the first failed submit, then re-checks while typing so an
  // error disappears as soon as the field is corrected.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _nickname.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthViewModel vm) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    if (vm.isLogin) {
      await vm.logIn(email: _email.text, password: _password.text);
    } else {
      await vm.register(
        name: _name.text,
        nickname: _nickname.text,
        email: _email.text,
        password: _password.text,
      );
    }
  }

  void _toggleMode(AuthViewModel vm) {
    _confirm.clear();
    setState(() => _autovalidate = AutovalidateMode.disabled);
    vm.toggleMode();
  }

  void _openReset(AuthViewModel vm) {
    FocusScope.of(context).unfocus();
    vm.clearError();
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ForgotPasswordView(email: _email.text.trim())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: context.fit(
            const EdgeInsets.fromLTRB(24, 56, 24, 24),
            const EdgeInsets.fromLTRB(24, 10, 24, 8),
          ),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidate,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: HobitLogo(size: context.fit(64, vm.isLogin ? 48 : 40)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vm.isLogin
                        ? context.fit(
                            'Small steps.\nLasting change.',
                            'Small steps. Lasting change.',
                          )
                        : context.fit('Create your\naccount.', 'Create your account.'),
                    style: TextStyle(
                      fontSize: context.fit(30, 22),
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      color: context.colors.primary,
                    ),
                  ),
                  SizedBox(height: context.fit(12, 4)),
                  Text(
                    vm.isLogin
                        ? 'Make a little room for better habits.'
                        : 'We will send a link to confirm your email address.',
                    style: TextStyle(
                      fontSize: context.fit(14, 13),
                      color: context.colors.textSecondary,
                    ),
                  ),
                  SizedBox(height: context.fit(40, vm.isLogin ? 28 : 10)),

                  if (!vm.isLogin) ...[
                    const FieldLabel('Your name'),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(hintText: 'Alex Morgan'),
                      validator: vm.validateName,
                    ),
                    SizedBox(height: context.fit(18, 10)),
                    const FieldLabel('Nickname (optional, friends can find you with it)'),
                    TextFormField(
                      controller: _nickname,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(hintText: 'alex_m', prefixText: '@'),
                      validator: vm.validateNickname,
                    ),
                    SizedBox(height: context.fit(18, 10)),
                  ],

                  const FieldLabel('Email address'),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(hintText: 'alex@university.edu'),
                    validator: vm.validateEmail,
                  ),
                  SizedBox(height: context.fit(18, 10)),
                  const FieldLabel('Password'),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    textInputAction: vm.isLogin ? TextInputAction.done : TextInputAction.next,
                    autofillHints: [
                      vm.isLogin ? AutofillHints.password : AutofillHints.newPassword,
                    ],
                    onFieldSubmitted: vm.isLogin ? (_) => _submit(vm) : null,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        icon: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: context.colors.textSecondary,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: vm.validatePassword,
                  ),
                  if (vm.isLogin)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: vm.isLoading ? null : () => _openReset(vm),
                        child: const Text('Forgot password?'),
                      ),
                    )
                  else ...[
                    const SizedBox(height: 8),
                    PasswordChecklist(controller: _password),
                    SizedBox(height: context.fit(18, 10)),
                    const FieldLabel('Repeat password'),
                    TextFormField(
                      controller: _confirm,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onFieldSubmitted: (_) => _submit(vm),
                      decoration: const InputDecoration(hintText: '••••••••'),
                      validator: (v) => vm.validateConfirm(v, _password.text),
                    ),
                  ],

                  if (vm.error != null) ...[
                    const SizedBox(height: 12),
                    AuthMessage(text: vm.error!, isError: true),
                  ],

                  SizedBox(height: context.fit(20, 14)),
                  PrimaryButton(
                    label: vm.isLogin ? 'Log in' : 'Create account',
                    trailing: Icons.arrow_forward,
                    loading: vm.isLoading,
                    onPressed: () => _submit(vm),
                  ),
                  SizedBox(height: context.fit(16, 8)),
                  Row(
                    children: [
                      Expanded(child: Divider(color: context.colors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or', style: TextStyle(color: context.colors.textSecondary)),
                      ),
                      Expanded(child: Divider(color: context.colors.border)),
                    ],
                  ),
                  SizedBox(height: context.fit(16, 8)),
                  OutlinedButton.icon(
                    onPressed: vm.isLoading ? null : vm.signInWithGoogle,
                    icon: const Text(
                      'G',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF4285F4),
                      ),
                    ),
                    label: const Text('Continue with Google'),
                  ),
                  SizedBox(height: context.fit(20, 4)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        vm.isLogin ? "Don't have an account?" : 'Already have an account?',
                        style: TextStyle(color: context.colors.textSecondary),
                      ),
                      TextButton(
                        onPressed: vm.isLoading ? null : () => _toggleMode(vm),
                        child: Text(vm.isLogin ? 'Create one' : 'Log in'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
