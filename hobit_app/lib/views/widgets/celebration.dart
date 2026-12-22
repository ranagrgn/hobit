import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import 'motion.dart';

/// Confetti over [child] when the last open habit of a day is checked off.
class DayCelebration extends StatefulWidget {
  const DayCelebration({
    super.key,
    required this.day,
    required this.done,
    required this.due,
    required this.child,
  });

  final DateTime day;
  final int done;
  final int due;
  final Widget child;

  @override
  State<DayCelebration> createState() => _DayCelebrationState();
}

class _DayCelebrationState extends State<DayCelebration> with SingleTickerProviderStateMixin {
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didUpdateWidget(DayCelebration old) {
    super.didUpdateWidget(old);
    // One more check on the same day and list; loading data or changing the
    // day does not count.
    final finished =
        widget.due > 0 &&
        widget.done == widget.due &&
        old.due == widget.due &&
        old.done == widget.done - 1 &&
        old.day == widget.day;
    if (!finished) return;
    HapticFeedback.heavyImpact();
    if (!context.isStill) _fall.forward(from: 0);
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _ConfettiPainter(_fall))),
          ),
        ),
      ],
    );
  }
}

class _Piece {
  _Piece(math.Random random)
    : left = random.nextBool(),
      angle = 0.15 + random.nextDouble() * 1.05,
      speed = 0.75 + random.nextDouble() * 0.6,
      spin = (random.nextDouble() - 0.5) * 18,
      sway = random.nextDouble() * 2 * math.pi,
      size = 6 + random.nextDouble() * 6,
      round = random.nextInt(3) == 0,
      color = AppColors.playful[random.nextInt(AppColors.playful.length)];

  final bool left;
  final double angle;
  final double speed;
  final double spin;
  final double sway;
  final double size;
  final bool round;
  final Color color;
}

/// Two bursts from the lower corners; the pieces slow down, sway and fall.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time) : super(repaint: time);

  final Animation<double> time;

  static final List<_Piece> _pieces = () {
    final random = math.Random(7);
    return List.generate(90, (_) => _Piece(random));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (!time.isAnimating) return;
    final t = time.value * 2.6; // seconds
    final fade = ((1 - time.value) / 0.25).clamp(0.0, 1.0);
    final paint = Paint();
    for (final p in _pieces) {
      final flight = (1 - math.exp(-2.6 * t)) * p.speed * size.height * 0.62;
      final side = p.left ? 1 : -1;
      final x =
          (p.left ? 0 : size.width) +
          side * math.cos(p.angle) * flight * 0.62 +
          math.sin(p.sway + 4 * t) * 9 * t;
      final y = size.height * 0.8 - math.sin(p.angle) * flight + 95 * t * t;
      paint.color = p.color.withValues(alpha: fade);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(p.spin * t);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size * 0.42, paint);
      } else {
        // The changing height looks like paper turning in the air.
        final h = p.size * 0.6 * (0.25 + 0.75 * math.cos(p.sway + 9 * t).abs());
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: h),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// Dots that fly out from behind a checkbox when it is ticked.
class SparkPainter extends CustomPainter {
  SparkPainter(this.time) : super(repaint: time);

  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    if (t == 0 || t == 1) return;
    final center = size.center(Offset.zero);
    final distance = size.width * (0.5 + 0.75 * Curves.easeOutCubic.transform(t));
    for (var i = 0; i < 10; i++) {
      final angle = 2 * math.pi * i / 10;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance * (i.isEven ? 1 : 0.8),
        (i.isEven ? 3 : 2.2) * (1 - t),
        Paint()..color = AppColors.playful[i % AppColors.playful.length],
      );
    }
  }

  @override
  bool shouldRepaint(SparkPainter old) => false;
}
