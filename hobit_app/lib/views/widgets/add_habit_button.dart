import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/screen_fit.dart';

/// The big "Add habit" button on Home. Every few seconds it plays a short
/// burst: it wobbles, its colour warms up, the plus spins and dots fly out.
/// It stays still when the phone asks for less motion.
class AddHabitButton extends StatefulWidget {
  const AddHabitButton({
    super.key,
    required this.onPressed,
    this.pause = const Duration(seconds: 4),
  });

  final VoidCallback onPressed;

  /// Rest between two bursts.
  final Duration pause;

  @override
  State<AddHabitButton> createState() => _AddHabitButtonState();
}

class _AddHabitButtonState extends State<AddHabitButton> with TickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addStatusListener(_onBurstStatus);

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 260),
  );

  late final Animation<double> _wobble = TweenSequence<double>([
    TweenSequenceItem(tween: _ease(1, 0.95), weight: 12),
    TweenSequenceItem(tween: _ease(0.95, 1.05), weight: 18),
    TweenSequenceItem(tween: _ease(1.05, 0.985), weight: 16),
    TweenSequenceItem(tween: _ease(0.985, 1.015), weight: 14),
    TweenSequenceItem(tween: _ease(1.015, 1), weight: 14),
    TweenSequenceItem(tween: ConstantTween(1), weight: 26),
  ]).animate(_burst);

  late final Animation<double> _spin = CurvedAnimation(
    parent: _burst,
    curve: const Interval(0.1, 0.85, curve: Curves.easeOutBack),
  );

  Timer? _next;

  static Animatable<double> _ease(double from, double to) =>
      Tween(begin: from, end: to).chain(CurveTween(curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _next?.cancel();
      _next = null;
      _burst.reset();
    } else if (_next == null && !_burst.isAnimating) {
      _schedule(const Duration(milliseconds: 700));
    }
  }

  void _schedule(Duration wait) {
    _next?.cancel();
    _next = Timer(wait, () => _burst.forward(from: 0));
  }

  void _onBurstStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _schedule(widget.pause);
  }

  void _tap() {
    HapticFeedback.mediumImpact();
    widget.onPressed();
  }

  @override
  void dispose() {
    _next?.cancel();
    _burst.dispose();
    _press.dispose();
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
              animation: Listenable.merge([_burst, _press]),
              builder: (context, _) => Transform.scale(
                scale: _wobble.value * (1 - 0.06 * _press.value),
                child: _buildPill(height),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill(double height) {
    // 0 at rest, 1 in the middle of a burst.
    final glow = math.sin(math.pi * _burst.value);
    final badge = height * 0.58;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        gradient: LinearGradient(
          colors: [
            Color.lerp(AppColors.primary, const Color(0xFF1F8A70), glow)!,
            Color.lerp(const Color(0xFF3B8472), const Color(0xFF2FA084), glow)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Color.lerp(
              AppColors.primary.withValues(alpha: 0.25),
              AppColors.logoTick.withValues(alpha: 0.7),
              glow,
            )!,
            blurRadius: 10 + 12 * glow,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomPaint(
            painter: _SparkPainter(_burst.value),
            child: Transform.rotate(
              angle: math.pi * _spin.value,
              child: Container(
                width: badge,
                height: badge,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.logoTick),
                child: Icon(Icons.add_rounded, size: badge * 0.8, color: AppColors.textPrimary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Add habit',
            style: TextStyle(
              fontSize: context.fit(18, 15),
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small dots that fly out from behind the plus and fade.
class _SparkPainter extends CustomPainter {
  const _SparkPainter(this.progress);

  final double progress;

  static const _colors = [AppColors.logoTick, Colors.white, AppColors.logoTrack];

  @override
  void paint(Canvas canvas, Size size) {
    final t = ((progress - 0.15) / 0.6).clamp(0.0, 1.0);
    if (t == 0 || t == 1) return;
    final center = size.center(Offset.zero);
    final distance = size.width * (0.5 + 0.75 * Curves.easeOut.transform(t));
    for (var i = 0; i < 10; i++) {
      final angle = 2 * math.pi * i / 10;
      final reach = distance * (i.isEven ? 1 : 0.8);
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * reach,
        (i.isEven ? 3.2 : 2.2) * (1 - 0.5 * t),
        Paint()..color = _colors[i % 3].withValues(alpha: 1 - t),
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.progress != progress;
}
