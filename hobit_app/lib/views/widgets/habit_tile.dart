import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/habit_progress.dart';
import '../../models/habit.dart';

/// Habit row with a checkbox, as in "Your habits" on the Home mockup.
class HabitTile extends StatelessWidget {
  const HabitTile({
    super.key,
    required this.habit,
    required this.done,
    required this.onToggle,
    this.onLongPress,
    this.enabled = true,
    this.duoText,
    this.target = 1,
    this.count = 0,
    this.onIncrement,
    this.onDecrement,
  });

  final Habit habit;
  final bool done;
  final VoidCallback onToggle;
  final VoidCallback? onLongPress;
  final bool enabled;

  /// Shared streak line, e.g. "With Leyla · 4 days duo streak".
  final String? duoText;

  /// Daily goal. 1 = simple check box; more = counter ("4 / 10").
  final int target;

  /// How many times it was done on the shown day (counter habits).
  final int count;

  /// Counter habits: tap on the row adds one, the minus button removes one.
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  bool get _counter => target > 1;

  void _handleTap() {
    if (_counter) {
      if (!done) HapticFeedback.selectionClick();
      onIncrement?.call();
    } else {
      onToggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      enabled: enabled,
      label: '${habit.title}, ${HabitPriority.label(habit.priority)} priority, ${habit.subtitle}${duoText == null ? '' : ', $duoText'}',
      hint: _counter
          ? 'Double tap to add one. $count of $target done'
          : done
              ? 'Double tap to mark as not done'
              : 'Double tap to mark as done',
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: enabled ? _handleTap : null,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                if (_counter)
                  _CountRing(count: count, target: target)
                else
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: done ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: done ? AppColors.primary : AppColors.border,
                      width: 1.6,
                    ),
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              habit.title,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                decoration: done ? TextDecoration.lineThrough : null,
                                decorationColor: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _PriorityChip(priority: habit.priority),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        habit.subtitle,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      if (_counter) ...[
                        const SizedBox(height: 3),
                        Text(
                          '$count / $target today',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                      if (duoText != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.group_outlined, size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                duoText!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (_counter && count > 0 && enabled)
                  IconButton(
                    tooltip: 'Remove one',
                    visualDensity: VisualDensity.compact,
                    onPressed: onDecrement,
                    icon: const Icon(Icons.remove_circle_outline, color: AppColors.textSecondary),
                  ),
                if (onLongPress != null)
                  IconButton(
                    tooltip: 'Habit options',
                    onPressed: onLongPress,
                    icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round progress ring for counter habits; turns into a check mark at the goal.
class _CountRing extends StatelessWidget {
  const _CountRing({required this.count, required this.target});

  final int count;
  final int target;

  @override
  Widget build(BuildContext context) {
    final done = count >= target;
    return SizedBox(
      width: 26,
      height: 26,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: HabitProgress.fraction(count, target)),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            builder: (_, value, _) => SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 3.2,
                color: AppColors.primary,
                backgroundColor: AppColors.border,
              ),
            ),
          ),
          if (done) const Icon(Icons.check, size: 15, color: AppColors.primary),
        ],
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({required this.priority});

  final int priority;

  @override
  Widget build(BuildContext context) {
    final high = priority == HabitPriority.high;
    final low = priority == HabitPriority.low;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: high ? AppColors.primary : AppColors.secondary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        HabitPriority.label(priority),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: high
              ? Colors.white
              : low
                  ? AppColors.textSecondary
                  : AppColors.primary,
        ),
      ),
    );
  }
}
