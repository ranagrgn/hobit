import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../services/notification_service.dart';
import '../viewmodels/calendar_viewmodel.dart';
import '../viewmodels/home_viewmodel.dart';
import '../viewmodels/progress_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import 'calendar_view.dart';
import 'guide_view.dart';
import 'home_view.dart';
import 'progress_view.dart';
import 'settings_view.dart';
import 'widgets/bottom_nav.dart';
import 'widgets/motion.dart';

/// Signed-in area with the bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _addButton = GlobalKey();
  int _index = 0;

  /// The first-use guide lies on top of Home.
  bool _guide = false;

  @override
  void initState() {
    super.initState();
    _startGuideOnce();
  }

  String? get _uid => context.read<AuthRepository>().currentUser?.uid;

  Future<void> _startGuideOnce() async {
    final uid = _uid;
    if (uid == null) return;
    final seen = await context.read<SettingsRepository>().guideSeen(uid);
    if (!seen && mounted) _showGuide();
  }

  void _showGuide() => setState(() {
    _index = 0;
    _guide = true;
  });

  void _finishGuide() {
    setState(() => _guide = false);
    final uid = _uid;
    if (uid != null) context.read<SettingsRepository>().setGuideSeen(uid);
  }

  void _goHome() => setState(() => _index = 0);

  void _select(int i) => setState(() => _index = i);

  /// Screen width from which the side rail replaces the bottom bar
  /// (phone in landscape, tablets).
  static const _wideBreakpoint = 600.0;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<HabitRepository>();
    final buddies = context.read<BuddyRepository>();
    final wide = MediaQuery.sizeOf(context).width > _wideBreakpoint;

    final pages = TabPages(
      index: _index,
      children: [
        HomeView(addButtonKey: _addButton),
        CalendarView(onBack: _goHome),
        ProgressView(onBack: _goHome),
        SettingsView(onBack: _goHome, onShowGuide: _showGuide),
      ],
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HomeViewModel(repo, buddies)),
        ChangeNotifierProvider(create: (_) => CalendarViewModel(repo)),
        ChangeNotifierProvider(create: (_) => ProgressViewModel(repo, buddies)),
        ChangeNotifierProvider(
          create: (c) => SettingsViewModel(
            auth: c.read<AuthRepository>(),
            habits: repo,
            settings: c.read<SettingsRepository>(),
            notifications: c.read<NotificationService>(),
            buddies: c.read<BuddyRepository>(),
          ),
        ),
      ],
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _goHome();
        },
        child: Stack(
          children: [
            Scaffold(
              body: wide
                  ? Row(
                      children: [
                        SafeArea(
                          right: false,
                          child: HobitNavRail(index: _index, onChanged: _select),
                        ),
                        VerticalDivider(width: 1, thickness: 1, color: context.colors.border),
                        Expanded(
                          // The rail already sits inside the left safe area.
                          child: MediaQuery.removePadding(
                            context: context,
                            removeLeft: true,
                            child: pages,
                          ),
                        ),
                      ],
                    )
                  : pages,
              bottomNavigationBar: wide ? null : HobitBottomNav(index: _index, onChanged: _select),
            ),
            if (_guide)
              Positioned.fill(
                child: BlockSemantics(
                  child: GuideView(addButtonKey: _addButton, onFinished: _finishGuide),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
