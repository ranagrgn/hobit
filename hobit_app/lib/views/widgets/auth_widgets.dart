import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/password_rules.dart';
import '../../core/screen_fit.dart';

/// Layout shared by the screens around logging in: an icon, a title and a
/// narrow column that also reads well in landscape.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.children,
    this.top,
  });

  final IconData icon;
  final String title;
  final String text;
  final List<Widget> children;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (top != null) Align(alignment: Alignment.centerLeft, child: top),
                  SizedBox(height: context.fit(24, 12)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: CircleAvatar(
                      radius: context.fit(30, 24),
                      backgroundColor: context.colors.sage,
                      child: Icon(icon, size: context.fit(28, 24), color: context.colors.primary),
                    ),
                  ),
                  SizedBox(height: context.fit(20, 14)),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: context.fit(28, 22),
                      fontWeight: FontWeight.w500,
                      color: context.colors.primary,
                    ),
                  ),
                  SizedBox(height: context.fit(10, 6)),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: context.fit(14, 13),
                      height: 1.45,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  SizedBox(height: context.fit(24, 16)),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Password rules that tick off while the user types.
class PasswordChecklist extends StatelessWidget {
  const PasswordChecklist({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (_, value, _) => Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [for (final rule in PasswordRule.values) _Rule(rule, rule.isMet(value.text))],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.rule, this.met);

  final PasswordRule rule;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final color = met ? context.colors.primary : context.colors.textSecondary;
    return Semantics(
      checked: met,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(met ? Icons.check_circle : Icons.circle_outlined, size: 15, color: color),
          const SizedBox(width: 5),
          Text(rule.label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}

/// Coloured box with an error or a confirmation.
class AuthMessage extends StatelessWidget {
  const AuthMessage({super.key, required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? context.colors.errorSoft : context.colors.secondary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              size: 18,
              color: isError ? context.colors.error : context.colors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  color: isError ? context.colors.error : context.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
