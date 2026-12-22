import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

/// Bottom navigation: Home, Calendar, Progress, Settings.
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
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
    return NavigationRail(
      selectedIndex: index,
      onDestinationSelected: onChanged,
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.secondary,
      labelType: NavigationRailLabelType.all,
      minWidth: 72,
      destinations: [
        for (final item in HobitBottomNav._items)
          NavigationRailDestination(
            icon: Icon(item.icon, color: AppColors.textSecondary),
            selectedIcon: Icon(item.active, color: AppColors.primary),
            label: Text(item.label, style: const TextStyle(fontSize: 11)),
          ),
      ],
    );
  }
}
