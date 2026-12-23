import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/screen_fit.dart';

/// The big "Add habit" button on Home. Every few seconds the ring of the logo
/// draws itself around the plus and the button beats once. A tap closes the
/// ring and turns the plus into a tick: start, complete.
/// It stays still when the phone asks for less motion.
class AddHabitButton extends StatefulWidget {
  const AddHabitButton({
    super.key,
    required this.onPressed,
    this.pause = const Duration(milliseconds: 2500),
  });

  final VoidCallback onPressed;

  /// Rest between two rings.
  final Duration pause;

  @override
  State<AddHabitButton> createState() => _AddHabitButtonState();
}

class _AddHabitButtonState extends State<AddHabitButton> with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addStatusListener(_onLoopStatus);

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 260),
  );

  /// Plus to tick after a tap.
  late final AnimationController _tick = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  )..addStatusListener(_onTickStatus);

  /// The old ring fades while the new one is drawn.
  late final Animation<double> _fadeOut = CurvedAnimation(
    parent: _loop,
    curve: const Interval(0, 0.16, curve: Curves.easeOut),
  );
  late final Animation<double> _draw = CurvedAnimation(
    parent: _loop,
    curve: const Interval(0.12, 0.7, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _beat = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 68),
    TweenSequenceItem(tween: _ease(1, 1.045), weight: 10),
    TweenSequenceItem(tween: _ease(1.045, 1), weight: 22),
  ]).animate(_loop);

  Timer? _next;

  static Animatable<double> _ease(double from, double to) =>
      Tween(begin: from, end: to).chain(CurveTween(curve: Curves.easeInOut));

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still) {
      _next?.cancel();
      _next = null;
      _loop.reset();
    } else if (_next == null && !_loop.isAnimating) {
      _schedule(const Duration(milliseconds: 700));
    }
  }

  void _schedule(Duration wait) {
    _next?.cancel();
    _next = Timer(wait, () => _loop.forward(from: 0));
  }

  void _onLoopStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _schedule(widget.pause);
  }

  void _tap() {
    if (_tick.value > 0) return; // already opening
    HapticFeedback.mediumImpact();
    if (_still) {
      widget.onPressed();
      return;
    }
    _next?.cancel();
    _loop.stop();
    _tick.forward();
  }

  void _onTickStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    widget.onPressed();
    // Back to a plus once the next screen covers the button.
    _next = Timer(const Duration(milliseconds: 600), () {
      _loop.reset();
      _tick.reset();
      if (!_still) _schedule(widget.pause);
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _loop.dispose();
    _press.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = context.fit(62.0, 50.0);
    return Semantics(
      button: true,
      label: 'Add habit',
      onTap: _tap,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTapDown: (_) => _press.forward(),
          onTapUp: (_) => _press.reverse(),
          onTapCancel: _press.reverse,
          onTap: _tap,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_loop, _press, _tick]),
              builder: (context, child) =>
                  Transform.scale(scale: _beat.value * (1 - 0.05 * _press.value), child: child),
              child: _buildPill(height),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill(double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.colors.primary,
        borderRadius: BorderRadius.circular(height / 2),
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([_loop, _tick]),
            builder: (_, _) => CustomPaint(
              size: Size.square(height * 0.62),
              painter: _RingPainter(
                oldRing: _loop.value == 0 ? 1 : 1 - _fadeOut.value,
                ring: math.max(_draw.value, _tick.value),
                tick: Curves.easeInOut.transform(_tick.value),
                color: context.colors.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Add habit',
            style: TextStyle(
              fontSize: context.fit(18, 15),
              fontWeight: FontWeight.w500,
              color: context.colors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// A ring with a plus that can turn into a tick.
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.oldRing,
    required this.ring,
    required this.tick,
    required this.color,
  });

  /// Opacity of the full ring from the last round.
  final double oldRing;

  /// Drawn part of the new ring, 0 to 1.
  final double ring;

  /// 0 is a plus, 1 is a tick.
  final double tick;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.width / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = unit * 0.17;
    final circle = Rect.fromCircle(center: center, radius: unit * 0.9);

    canvas.drawOval(circle, stroke..color = color.withValues(alpha: 0.25 + 0.75 * oldRing));
    stroke.color = color;
    if (ring > 0) {
      canvas.drawArc(circle, -math.pi / 2, 2 * math.pi * ring, false, stroke);
    }

    Offset at(double x, double y) => center + Offset(x, y) * unit;
    void line(Offset plusA, Offset plusB, Offset tickA, Offset tickB) =>
        canvas.drawLine(Offset.lerp(plusA, tickA, tick)!, Offset.lerp(plusB, tickB, tick)!, stroke);
    stroke.strokeWidth = unit * lerpDouble(0.17, 0.2, tick)!;
    line(at(-0.4, 0), at(0.4, 0), at(-0.4, 0.04), at(-0.1, 0.32));
    line(at(0, 0.4), at(0, -0.4), at(-0.1, 0.32), at(0.42, -0.26));
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.oldRing != oldRing || old.ring != ring || old.tick != tick || old.color != color;
}
