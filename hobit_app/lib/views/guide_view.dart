import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dates.dart';
import '../core/screen_fit.dart';
import '../models/habit.dart';
import 'widgets/celebration.dart';
import 'widgets/common.dart';
import 'widgets/habit_tile.dart';
import 'widgets/motion.dart';

/// Short first-use guide on top of Home: where to add a habit, how to check
/// one off (on a practice row that is not saved), and "you're all set".
class GuideView extends StatefulWidget {
  const GuideView({super.key, required this.addButtonKey, required this.onFinished});

  /// The real "Add habit" button; the first step lights it up.
  final GlobalKey addButtonKey;

  /// Called at the end and after "Skip".
  final VoidCallback onFinished;

  @override
  State<GuideView> createState() => _GuideViewState();
}

class _GuideViewState extends State<GuideView> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  final _day = AppDates.today();
  late final _practice = Habit(
    id: 'guide',
    ownerId: '',
    title: 'Drink a glass of water',
    repeatDays: const [1, 2, 3, 4, 5, 6, 7],
    startDate: _day,
    updatedAt: 0,
  );

  static const _last = 2;
  int _step = 0;
  bool _done = false;
  bool _tried = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.isStill) {
      _pulse.reset();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == _last) {
      widget.onFinished();
    } else {
      setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DayCelebration(
      day: _day,
      done: _step == _last ? 1 : 0,
      due: 1,
      child: Material(
        type: MaterialType.transparency,
        child: CustomPaint(
          painter: _SpotlightPainter(
            pulse: _pulse,
            target: _step == 0 ? widget.addButtonKey : null,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // Whoever taps the lit button should not get stuck on it.
            onTap: _step == 0 ? _next : null,
            child: SafeArea(
              child: Align(
                alignment: context.fit(const Alignment(0, -0.15), Alignment.topCenter),
                child: SingleChildScrollView(
                  padding: context.fit(
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _card(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context) {
    final (title, text) = switch (_step) {
      0 => (
        'Add a habit here',
        'Tap “Add habit” to create one: for every day, for some days, every month or just once.',
      ),
      1 when !_tried => ('Did it? Tap it.', 'Tap a habit when you have done it. Try it now:'),
      1 => (
        'Just like that!',
        'Tap again to undo. If a habit has a daily goal, like 10 glasses, each tap adds one.',
      ),
      _ => ("You're all set!", 'You are ready to go. Small steps, lasting change.'),
    };
    final gap = SizedBox(height: context.fit(16, 10));
    return AppCard(
      padding: EdgeInsets.all(context.fit(20, 14)),
      child: AnimatedSize(
        duration: context.motion(const Duration(milliseconds: 260)),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Dots(step: _step, count: _last + 1),
            gap,
            Semantics(
              liveRegion: true,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: context.fit(22, 18),
                  fontWeight: FontWeight.w500,
                  color: context.colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              style: TextStyle(fontSize: 14, height: 1.4, color: context.colors.textPrimary),
            ),
            if (_step == 1) ...[
              gap,
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.colors.border),
                ),
                child: HabitTile(
                  habit: _practice,
                  done: _done,
                  onToggle: () => setState(() {
                    _done = !_done;
                    _tried = true;
                  }),
                ),
              ),
            ],
            gap,
            Row(
              children: [
                if (_step < _last) ...[
                  TextButton(
                    onPressed: widget.onFinished,
                    style: TextButton.styleFrom(foregroundColor: context.colors.textSecondary),
                    child: const Text('Skip'),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: PrimaryButton(
                    label: _step == _last ? "Let's go" : 'Next',
                    onPressed: _step == 1 && !_tried ? null : _next,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${step + 1} of $count',
      child: Row(
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: context.motion(const Duration(milliseconds: 260)),
              margin: const EdgeInsets.only(right: 6),
              width: i == step ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= step ? context.colors.primary : context.colors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dims the screen, except for [target], which gets a ring that keeps growing.
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.pulse, required this.target}) : super(repaint: pulse);

  final Animation<double> pulse;
  final GlobalKey? target;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Paint()..color = const Color(0xB3000000);
    // Looked up while painting, when the button has its final place.
    final box = target?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      canvas.drawRect(Offset.zero & size, dim);
      return;
    }
    final spot = (box.localToGlobal(Offset.zero) & box.size).inflate(6);
    RRect around(double by) =>
        RRect.fromRectAndRadius(spot.inflate(by), Radius.circular(spot.height / 2 + by));
    canvas.drawDRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.zero), around(0), dim);
    canvas.drawRRect(
      around(pulse.value * 14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.lime.withValues(alpha: 1 - pulse.value),
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) => old.target != target;
}
