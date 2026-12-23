import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/friend_search.dart';
import '../core/screen_fit.dart';
import '../data/remote/buddy_service.dart';
import '../data/repositories/avatar_repository.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../viewmodels/theme_viewmodel.dart';
import 'avatar_view.dart';
import 'delete_account_view.dart';
import 'forgot_password_view.dart';
import 'verify_email_view.dart';
import 'widgets/common.dart';
import 'widgets/hobit_avatar.dart';
import 'widgets/motion.dart';
import 'widgets/time_wheel.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.onBack, required this.onShowGuide});

  final VoidCallback onBack;
  final VoidCallback onShowGuide;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final user = vm.user;
    final avatar = context.watch<AvatarRepository>().avatar;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: context.fit(
          const EdgeInsets.fromLTRB(24, 8, 24, 24),
          const EdgeInsets.fromLTRB(20, 6, 20, 12),
        ),
        children: staggered([
          ScreenHeader(
            title: 'Your space.',
            subtitle: 'A routine that works for you.',
            onBack: onBack,
          ),
          SizedBox(height: context.fit(20, 10)),
          AppCard(
            child: Row(
              children: [
                HobitAvatar(
                  avatar: avatar,
                  name: user?.name,
                  size: context.fit(56, 40),
                  live: true,
                  cheerOnTap: true,
                ),
                SizedBox(width: context.fit(14, 12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? '',
                        style: TextStyle(
                          fontSize: context.fit(16, 14),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.fit(24, 12)),
          const SectionLabel('Account'),
          AppCard(
            padding: context.fit(
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
            ),
            child: Column(
              children: [
                _TapRow(
                  title: 'Avatar',
                  value: avatar == null ? 'Make yours' : 'Change',
                  onTap: () => openAvatar(context),
                ),
                Divider(height: 1, color: context.colors.border),
                _TapRow(
                  title: 'Nickname',
                  value: vm.nickname == null ? 'Choose one' : '@${vm.nickname}',
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => _NicknameDialog(initial: vm.nickname, onSave: vm.setNickname),
                  ),
                ),
                if (user?.hasPassword ?? false) ...[
                  Divider(height: 1, color: context.colors.border),
                  _TapRow(
                    title: 'Email address',
                    value: vm.needsVerification ? 'Verify now' : 'Verified',
                    onTap: vm.needsVerification
                        ? () async {
                            await Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (c) => VerifyEmailView(onDone: () => Navigator.pop(c)),
                              ),
                            );
                            vm.refreshUser();
                          }
                        : null,
                  ),
                  Divider(height: 1, color: context.colors.border),
                  _TapRow(
                    title: 'Change password',
                    value: '',
                    icon: Icons.chevron_right,
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ForgotPasswordView(email: user!.email, isChange: true),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: context.fit(24, 12)),
          const SectionLabel('Appearance'),
          const _ThemePicker(),
          SizedBox(height: context.fit(24, 12)),
          const SectionLabel('Notifications'),
          AppCard(
            padding: context.fit(
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
            ),
            child: Column(
              children: [
                _SwitchRow(
                  title: 'Daily reminders',
                  subtitle: 'A nudge for your daily habits',
                  value: vm.dailyReminders,
                  onChanged: vm.setDailyReminders,
                ),
                Divider(height: 1, color: context.colors.border),
                _TapRow(
                  title: 'Default reminder time',
                  value: vm.reminderTimeLabel,
                  onTap: () async {
                    final t = await pickTime(context, initialTime: vm.reminderTime);
                    if (t != null) await vm.setReminderTime(t);
                  },
                ),
                Divider(height: 1, color: context.colors.border),
                _SwitchRow(
                  title: 'Weekly summary',
                  subtitle: 'Your week, at a glance (Sundays 8 PM)',
                  value: vm.weeklySummary,
                  onChanged: vm.setWeeklySummary,
                ),
                Divider(height: 1, color: context.colors.border),
                _TapRow(
                  title: 'Send a test notification',
                  value: '',
                  icon: Icons.notifications_active_outlined,
                  onTap: () async {
                    final sent = await vm.sendTestNotification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            sent ? 'Test notification sent' : "Notifications are off. Allow them for hobit in your phone's settings.",
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: context.fit(24, 12)),
          const SectionLabel('Help'),
          AppCard(
            padding: context.fit(
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
            ),
            child: _TapRow(
              title: 'How hobit works',
              value: '',
              icon: Icons.chevron_right,
              onTap: onShowGuide,
            ),
          ),
          SizedBox(height: context.fit(24, 12)),
          const SectionLabel('Sync'),
          AppCard(
            child: Row(
              children: [
                Icon(
                  vm.syncError == null ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                  color: context.colors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(vm.syncStatus, style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(
                        vm.syncError ??
                            (vm.pendingChanges == 0
                                ? 'Everything is backed up to the cloud.'
                                : '${vm.pendingChanges} change(s) waiting to upload.'),
                        style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: vm.isSyncing ? null : vm.syncNow,
                  child: const Text('Sync now'),
                ),
              ],
            ),
          ),
          if (!context.isCompact) ...[
            const SizedBox(height: 20),
            AppCard(
              color: context.colors.sage,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A little peace and quiet.',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your habits. Your pace. No pressure.',
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: context.fit(20, 12)),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Log out?'),
                  content: const Text(
                    'Reminders on this phone will be turned off until you log in again.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Log out'),
                    ),
                  ],
                ),
              );
              if (ok ?? false) await vm.signOut();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
          SizedBox(height: context.fit(8, 4)),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.colors.error),
            onPressed: () => openDeleteAccount(context),
            child: const Text('Delete account'),
          ),
          if (!context.isCompact) ...[
            const SizedBox(height: 20),
            Text(
              'hobit / Version 1.0',
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Light, dark, or the same as the phone.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  static const _choices = [
    (mode: ThemeMode.system, label: 'System'),
    (mode: ThemeMode.light, label: 'Light'),
    (mode: ThemeMode.dark, label: 'Dark'),
  ];

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ThemeViewModel>();
    return AppCard(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          for (final c in _choices)
            Expanded(
              child: SegmentTab(
                label: c.label,
                selected: c.mode == vm.mode,
                onTap: () => vm.setMode(c.mode),
              ),
            ),
        ],
      ),
    );
  }
}

class _NicknameDialog extends StatefulWidget {
  const _NicknameDialog({required this.initial, required this.onSave});

  final String? initial;
  final Future<void> Function(String) onSave;

  @override
  State<_NicknameDialog> createState() => _NicknameDialogState();
}

class _NicknameDialogState extends State<_NicknameDialog> {
  late final _controller = TextEditingController(text: widget.initial ?? '');
  String? _problem;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = FriendSearch.nicknameProblem(_controller.text);
    setState(() {
      _problem = problem;
      _saving = problem == null;
    });
    if (problem != null) return;
    try {
      await widget.onSave(_controller.text);
      if (mounted) Navigator.pop(context);
    } on BuddyException catch (e) {
      if (!mounted) return;
      setState(() {
        _problem = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Your nickname'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        autocorrect: false,
        maxLength: 20,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          prefixText: '@',
          helperText: 'Letters, numbers and _',
          errorText: _problem,
          errorMaxLines: 3,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save')),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: context.fit(
          const EdgeInsets.symmetric(vertical: 10),
          const EdgeInsets.symmetric(vertical: 2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: context.colors.textSecondary),
                  ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _TapRow extends StatelessWidget {
  const _TapRow({required this.title, required this.value, required this.onTap, this.icon});

  final String title;
  final String value;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: context.fit(
          const EdgeInsets.symmetric(vertical: 16),
          const EdgeInsets.symmetric(vertical: 10),
        ),
        child: Row(
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 14))),
            if (value.isNotEmpty)
              Text(
                value,
                style: TextStyle(fontSize: context.fit(14, 13), color: context.colors.primary),
              ),
            if (icon != null) Icon(icon, size: 20, color: context.colors.primary),
          ],
        ),
      ),
    );
  }
}
