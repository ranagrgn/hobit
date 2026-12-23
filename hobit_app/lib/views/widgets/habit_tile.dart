import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/habit_progress.dart';
import '../../core/screen_fit.dart';
import '../../models/avatar.dart';
import '../../models/habit.dart';
import 'celebration.dart';
import 'hobit_avatar.dart';
import 'motion.dart';

/// Habit row with a checkbox, as in "Your habits" on the Home mockup.
///
/// Each habit has its own colour. The row fills with it as the goal gets
/// closer; the checkbox pops with a few sparks when the habit is completed,
/// and (with [animateIn]) the row slides in softly after
/// it has moved to the bottom of the list.
class HabitTile extends StatefulWidget {
  const HabitTile({
    super.key,
    required this.habit,
    required this.done,
    required this.onToggle,
    this.onLongPress,
    this.enabled = true,
    this.duoText,
    this.duoAvatar,
    this.friendDone = false,
    this.target = 1,
    this.count = 0,
    this.onIncrement,
    this.onDecrement,
    this.animateIn = false,
  });

  final Habit habit;
  final bool done;
  final VoidCallback onToggle;
  final VoidCallback? onLongPress;
  final bool enabled;

  /// Shared streak line, e.g. "With Leyla · 4 days duo streak".
  final String? duoText;

  /// The friend's avatar, shown before [duoText].
  final Avatar? duoAvatar;

  /// The friend's avatar jumps when this becomes true.
  final bool friendDone;

  /// Daily goal. 1 = simple check box; more = counter ("4 / 10").
  final int target;

  /// How many times it was done on the shown day (counter habits).
  final int count;

  /// Counter habits: tap on the row adds one, the minus button removes one.
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  /// Play the "arrived" slide-in once, when the tile is first built.
  final bool animateIn;

  @override
  State<HabitTile> createState() => _HabitTileState();
}

class _HabitTileState extends State<HabitTile> with TickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  /// 1.0 -> 1.35 -> 1.0 with a little bounce at the end.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.0, end: 1.35).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.35, end: 1.0).chain(CurveTween(curve: Curves.bounceOut)),
      weight: 60,
    ),
  ]).animate(_pop);

  late final Animation<double> _enterCurve = CurvedAnimation(
    parent: _enter,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -0.35),
    end: Offset.zero,
  ).animate(_enterCurve);

  @override
  void initState() {
    super.initState();
    if (widget.animateIn) {
      _enter.forward();
    } else {
      _enter.value = 1;
    }
  }

  @override
  void didUpdateWidget(HabitTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sameHabit = oldWidget.habit.id == widget.habit.id;
    if (sameHabit && !oldWidget.done && widget.done && !context.isStill) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    _enter.dispose();
    super.dispose();
  }

  bool get _counter => widget.target > 1;

  void _handleTap() {
    if (!widget.done) HapticFeedback.lightImpact();
    if (_counter) {
      widget.onIncrement?.call();
    } else {
      widget.onToggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final done = widget.done;
    final enabled = widget.enabled;
    final onLongPress = widget.onLongPress;
    final duoText = widget.duoText;

    return FadeTransition(
      opacity: _enterCurve,
      child: SlideTransition(
        position: _slide,
        child: _buildRow(habit, done, enabled, onLongPress, duoText),
      ),
    );
  }

  Widget _buildRow(
    Habit habit,
    bool done,
    bool enabled,
    VoidCallback? onLongPress,
    String? duoText,
  ) {
    final target = widget.target;
    final count = widget.count;
    final colors = context.colors.forHabit(habit.id);
    final fill = done ? 1.0 : (_counter ? HabitProgress.fraction(count, target) : 0.0);
    return Semantics(
      checked: done,
      enabled: enabled,
      label:
          '${habit.title}, ${HabitPriority.label(habit.priority)} priority, ${habit.subtitle}${duoText == null ? '' : ', $duoText'}',
      hint: _counter
          ? 'Double tap to add one. $count of $target done'
          : done
          ? 'Double tap to mark as not done'
          : 'Double tap to mark as done',
      child: Material(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: colors.fill.withValues(alpha: 0.5),
          highlightColor: Colors.transparent,
          onTap: enabled ? _handleTap : null,
          onLongPress: onLongPress,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: fill),
            duration: context.motion(const Duration(milliseconds: 550)),
            curve: Curves.easeOutCubic,
            builder: (_, value, child) =>
                CustomPaint(painter: _FillPainter(value, colors.fill), child: child),
            child: Padding(
              padding: context.fit(
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              child: Row(
                children: [
                  CustomPaint(
                    painter: SparkPainter(_pop),
                    child: ScaleTransition(
                      scale: _scale,
                      child: _counter
                          ? Bump(
                              value: count,
                              child: _CountRing(count: count, target: target, colors: colors),
                            )
                          : AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: done ? colors.ink : colors.fill.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: colors.ink, width: 1.8),
                              ),
                              child: done
                                  ? Icon(Icons.check, size: 16, color: context.colors.onPrimary)
                                  : null,
                            ),
                    ),
                  ),
                  SizedBox(width: context.fit(14, 12)),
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
                                  fontSize: context.fit(15, 14),
                                  fontWeight: FontWeight.w500,
                                  color: context.colors.textPrimary,
                                  decoration: done ? TextDecoration.lineThrough : null,
                                  decorationColor: context.colors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _PriorityChip(priority: habit.priority),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (_counter)
                              Text(
                                '$count / $target today',
                                style: TextStyle(
                                  fontSize: context.fit(12, 11),
                                  color: context.colors.textPrimary,
                                ),
                              ),
                            Text(
                              habit.subtitle,
                              style: TextStyle(
                                fontSize: context.fit(12, 11),
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (duoText != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (widget.duoAvatar == null)
                                Icon(Icons.group_outlined, size: 14, color: context.colors.primary)
                              else
                                HobitAvatar(
                                  avatar: widget.duoAvatar,
                                  size: 30,
                                  live: true,
                                  cheers: widget.friendDone ? 1 : 0,
                                ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  duoText,
                                  style: TextStyle(fontSize: 12, color: context.colors.primary),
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
                      onPressed: widget.onDecrement,
                      icon: Icon(Icons.remove_circle_outline, color: context.colors.textSecondary),
                    ),
                  if (onLongPress != null)
                    IconButton(
                      tooltip: 'Habit options',
                      onPressed: onLongPress,
                      icon: Icon(Icons.more_horiz, color: context.colors.textSecondary),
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

/// Colours the row from the left up to [value].
class _FillPainter extends CustomPainter {
  const _FillPainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & Size(size.width * value, size.height), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FillPainter old) => old.value != value || old.color != color;
}

/// Round progress ring for counter habits; turns into a check mark at the goal.
class _CountRing extends StatelessWidget {
  const _CountRing({required this.count, required this.target, required this.colors});

  final int count;
  final int target;
  final ColorPair colors;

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
                color: colors.ink,
                backgroundColor: colors.ink.withValues(alpha: 0.18),
              ),
            ),
          ),
          if (done) Icon(Icons.check, size: 15, color: colors.ink),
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
        color: high ? context.colors.urgent.fill : context.colors.card.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        HabitPriority.label(priority),
        style: TextStyle(
          fontSize: 10,
          color: high
              ? context.colors.urgent.ink
              : low
              ? context.colors.textSecondary
              : context.colors.primary,
        ),
      ),
    );
  }
}
