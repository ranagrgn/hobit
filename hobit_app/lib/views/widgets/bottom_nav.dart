import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

/// Bottom navigation: Home, Calendar, Progress, Settings.
/// Icons only; the names are kept for screen readers.
/// The active tab has a sage "pill" background, as in the mockups.
class HobitBottomNav extends StatelessWidget {
  const HobitBottomNav({super.key, required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (label: 'Home', icon: Icons.home_outlined, active: Icons.home_rounded),
    (label: 'Calendar', icon: Icons.calendar_month_outlined, active: Icons.calendar_month),
    (label: 'Progress', icon: Icons.insights_outlined, active: Icons.insights),
    (label: 'Settings', icon: Icons.settings_outlined, active: Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavItem(
                    label: _items[i].label,
                    icon: i == index ? _items[i].active : _items[i].icon,
                    selected: i == index,
                    onTap: () => onChanged(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.secondary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            heightFactor: 1,
            child: Icon(icon, size: 26, color: color),
          ),
        ),
      ),
    );
  }
}

/// Side navigation used instead of the bottom bar on wide screens
/// (phone in landscape, tablets): it saves vertical space.
class HobitNavRail extends StatelessWidget {
  const HobitNavRail({super.key, required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: Column(
        children: [
          // Four equal parts, so the icons are spread over the whole height.
          for (var i = 0; i < HobitBottomNav._items.length; i++)
            Expanded(
              child: Center(
                child: _NavItem(
                  label: HobitBottomNav._items[i].label,
                  icon: i == index ? HobitBottomNav._items[i].active : HobitBottomNav._items[i].icon,
                  selected: i == index,
                  onTap: () => onChanged(i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
