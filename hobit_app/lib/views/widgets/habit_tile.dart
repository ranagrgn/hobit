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

/// Habit row with a "Mark done" button, as in "Your habits" on Home. Tapping
/// anywhere else on the row does the same.
///
/// Each habit has its own colour. The row fills with it as the goal gets
/// closer; the check mark pops with a few sparks when the habit is completed,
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
    final colors = AppColors.forHabit(habit.id);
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
        color: AppColors.card,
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
                EdgeInsets.fromLTRB(14, 14, onLongPress == null ? 14 : 4, 14),
                EdgeInsets.fromLTRB(12, 4, onLongPress == null ? 12 : 4, 4),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.fit(15, 14),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                            decoration: done ? TextDecoration.lineThrough : null,
                            decorationColor: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (_counter)
                              Text(
                                '$count / $target today',
                                style: TextStyle(
                                  fontSize: context.fit(12, 11),
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            Text(
                              habit.subtitle,
                              style: TextStyle(
                                fontSize: context.fit(12, 11),
                                color: AppColors.textSecondary,
                              ),
                            ),
                            _PriorityChip(priority: habit.priority),
                          ],
                        ),
                        if (duoText != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (widget.duoAvatar == null)
                                const Icon(Icons.group_outlined, size: 14, color: AppColors.primary)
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
                                  style: const TextStyle(fontSize: 12, color: AppColors.primary),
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
                      icon: const Icon(Icons.remove_circle_outline, color: AppColors.textSecondary),
                    ),
                  // A future day can't be checked off, so it has no button.
                  if (enabled) ...[
                    const SizedBox(width: 6),
                    CustomPaint(
                      painter: SparkPainter(_pop),
                      child: _CheckButton(
                        done: done,
                        counter: _counter,
                        colors: colors,
                        onPressed: _handleTap,
                        mark: ScaleTransition(
                          scale: _scale,
                          child: _counter
                              ? Bump(
                                  value: count,
                                  child: _CountRing(count: count, target: target, colors: colors),
                                )
                              : _CheckBox(done: done, colors: colors),
                        ),
                      ),
                    ),
                  ],
                  if (onLongPress != null)
                    IconButton(
                      tooltip: 'Habit options',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 36, height: 44),
                      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      onPressed: onLongPress,
                      icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary),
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

/// Says in words what a tap does: "Mark done" or "Add 1", and "Done" afterwards.
class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.done,
    required this.counter,
    required this.colors,
    required this.onPressed,
    required this.mark,
  });

  final bool done;
  final bool counter;
  final ColorPair colors;
  final VoidCallback onPressed;

  /// Check box or progress ring in front of the label.
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final label = done
        ? 'Done'
        : counter
        ? 'Add 1'
        : 'Mark done';
    // The row already reads out the state and what a tap does.
    return ExcludeSemantics(
      child: Material(
        color: done ? Colors.transparent : AppColors.card,
        shape: StadiumBorder(
          side: BorderSide(color: done ? Colors.transparent : colors.ink, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          splashColor: colors.fill,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.fit(44, 38)),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: done ? 4 : 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  mark,
                  const SizedBox(width: 6),
                  Text(
                    label,
                    // Very large text would leave no room for the title.
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                    ),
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

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.done, required this.colors});

  final bool done;
  final ColorPair colors;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: done ? colors.ink : colors.fill.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.ink, width: 1.6),
      ),
      child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
    );
  }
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
      width: 22,
      height: 22,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: HabitProgress.fraction(count, target)),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            builder: (_, value, _) => SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 2.8,
                color: colors.ink,
                backgroundColor: colors.ink.withValues(alpha: 0.18),
              ),
            ),
          ),
          if (done) Icon(Icons.check, size: 13, color: colors.ink),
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
        color: high ? const Color(0xFFFFE8E1) : AppColors.secondary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        HabitPriority.label(priority),
        style: TextStyle(
          fontSize: 10,
          color: high
              ? const Color(0xFFB93A1D)
              : low
              ? AppColors.textSecondary
              : AppColors.primary,
        ),
      ),
    );
  }
}
