import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import 'motion.dart';

/// Bottom navigation: Home, Calendar, Progress, Settings.
/// Icons only; the names are kept for screen readers.
/// A floating bar; a lime "pill" glides behind the active tab.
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
    return SafeArea(
      top: false,
      // The home indicator needs less room below a floating bar.
      minimum: const EdgeInsets.only(bottom: 8),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(color: Color(0x1A12312A), blurRadius: 18, offset: Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: 42,
            child: Stack(
              children: [
                _NavPill(alignment: Alignment(_NavPill.position(index), 0), widthFactor: 1 / 4),
                Row(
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The highlight behind the active tab; it glides to the new one.
class _NavPill extends StatelessWidget {
  const _NavPill({required this.alignment, this.widthFactor, this.heightFactor});

  final Alignment alignment;
  final double? widthFactor;
  final double? heightFactor;

  /// Tab 0 to 3 as an alignment from -1 to 1.
  static double position(int index) => -1 + 2 * index / 3;

  @override
  Widget build(BuildContext context) {
    return AnimatedAlign(
      alignment: alignment,
      duration: context.motion(const Duration(milliseconds: 420)),
      curve: Curves.easeOutBack,
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        heightFactor: heightFactor,
        child: Center(
          child: Container(
            height: 42,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: context.colors.highlight,
              borderRadius: BorderRadius.circular(21),
            ),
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
    final color = selected ? context.colors.textPrimary : context.colors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 42,
          child: Center(
            child: AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: context.motion(const Duration(milliseconds: 420)),
              curve: Curves.easeOutBack,
              child: Bump(
                value: selected,
                child: Icon(icon, size: 26, color: color),
              ),
            ),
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
      child: Stack(
        children: [
          _NavPill(alignment: Alignment(0, _NavPill.position(index)), heightFactor: 1 / 4),
          Column(
            children: [
              // Four equal parts, so the icons are spread over the whole height.
              for (var i = 0; i < HobitBottomNav._items.length; i++)
                Expanded(
                  child: Center(
                    child: _NavItem(
                      label: HobitBottomNav._items[i].label,
                      icon: i == index
                          ? HobitBottomNav._items[i].active
                          : HobitBottomNav._items[i].icon,
                      selected: i == index,
                      onTap: () => onChanged(i),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
