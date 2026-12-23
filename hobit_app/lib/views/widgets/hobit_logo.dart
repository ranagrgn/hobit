import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

/// The hobit wordmark: "hobit" with a progress ring as the o.
///
/// Drawn as vector paths, so it needs no image asset and stays sharp at any
/// size. [size] matches the font size of the text it replaces.
class HobitLogo extends StatelessWidget {
  const HobitLogo({super.key, this.size = 56});

  final double size;

  /// Radius of the ring, as a fraction of the logo size.
  static const ringRadius = 0.2383;

  /// How far the ring sits from the middle of the wordmark, as a fraction of
  /// the logo size.
  static const ringOffsetX = _LogoPainter._ringX - _LogoPainter.width / 2;

  /// Part of the ring that is filled in the finished logo.
  static const ringFill = 292 / 360;

  /// Paints the logo with its ring centred on [ringCenter].
  ///
  /// The defaults give the finished logo. The intro animates [letters] (0 hides
  /// them behind the ring, 1 is fully out), [ring] and [tick] (0 to 1 drawn).
  static void paint(
    Canvas canvas, {
    required Offset ringCenter,
    required double size,
    double letters = 1,
    double ring = ringFill,
    double tick = 1,
    double opacity = 1,
    Color color = AppColors.logo,
    Color trackColor = AppColors.logoTrack,
  }) {
    Color fade(Color c) => c.withValues(alpha: c.a * opacity);

    canvas.save();
    canvas.translate(ringCenter.dx, ringCenter.dy);
    canvas.scale(size);
    canvas.translate(-_LogoPainter._ringX, -_LogoPainter._ringY);

    if (letters >= 1) {
      canvas.drawPath(_LogoPainter._letters, Paint()..color = fade(color));
    } else if (letters > 0) {
      // "h" slides out to the left of the ring, "bit" to the right.
      final paint = Paint()..color = fade(color).withValues(alpha: color.a * opacity * letters);
      const x = _LogoPainter._ringX;
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.clipRect(side < 0
            ? const Rect.fromLTRB(-1, -2, x - ringRadius, 1)
            : const Rect.fromLTRB(x + ringRadius, -2, 4, 1));
        canvas.translate(-side * (1 - letters) * 0.9, 0);
        canvas.clipRect(side < 0
            ? const Rect.fromLTRB(-1, -2, x, 1)
            : const Rect.fromLTRB(x, -2, 4, 1));
        canvas.drawPath(_LogoPainter._letters, paint);
        canvas.restore();
      }
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 0.0967;
    canvas.drawOval(_LogoPainter._ring, stroke..color = fade(trackColor));
    if (ring > 0) {
      canvas.drawArc(
        _LogoPainter._ring,
        -math.pi / 2,
        math.min(ring, 1) * 2 * math.pi,
        false,
        stroke..color = fade(color),
      );
    }
    if (tick > 0) {
      final metric = _LogoPainter._tick.computeMetrics().first;
      canvas.drawPath(
        tick >= 1 ? _LogoPainter._tick : metric.extractPath(0, metric.length * tick),
        stroke
          ..color = fade(AppColors.logoTick)
          ..strokeWidth = 0.0829,
      );
    }
    canvas.restore();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'hobit',
      image: true,
      child: CustomPaint(
        size: Size(size * _LogoPainter.width, size),
        painter: _LogoPainter(color: context.colors.logo, trackColor: context.colors.logoTrack),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.color, required this.trackColor});

  final Color color;
  final Color trackColor;

  // Paths use the font size as their unit, with y = 0 on the baseline.
  static const width = 2.4491;
  static const _baseline = 0.95;

  // Letter outlines: Inter ExtraBold (SIL Open Font License).
  static final Path _letters = Path()
    ..moveTo(0.2266, -0.3115)
    ..cubicTo(0.2266, -0.375, 0.2642, -0.4126, 0.3198, -0.4126)
    ..cubicTo(0.3755, -0.4126, 0.4087, -0.376, 0.4087, -0.3145)
    ..lineTo(0.4087, 0)
    ..lineTo(0.5791, 0)
    ..lineTo(0.5791, -0.3477)
    ..cubicTo(0.5791, -0.4712, 0.5044, -0.5527, 0.3901, -0.5527)
    ..cubicTo(0.3052, -0.5527, 0.2524, -0.5078, 0.2231, -0.4375)
    ..lineTo(0.2231, -0.7275)
    ..lineTo(0.0562, -0.7275)
    ..lineTo(0.0562, 0)
    ..lineTo(0.2266, 0)
    ..close()
    ..moveTo(1.5842, 0.0078)
    ..cubicTo(1.7053, 0.0078, 1.8029, -0.0874, 1.8029, -0.2725)
    ..cubicTo(1.8029, -0.4639, 1.6999, -0.5527, 1.5852, -0.5527)
    ..cubicTo(1.4982, -0.5527, 1.4514, -0.5015, 1.4309, -0.4521)
    ..lineTo(1.427, -0.4521)
    ..lineTo(1.427, -0.7275)
    ..lineTo(1.2565, -0.7275)
    ..lineTo(1.2565, 0)
    ..lineTo(1.425, 0)
    ..lineTo(1.425, -0.0884)
    ..lineTo(1.4309, -0.0884)
    ..cubicTo(1.4523, -0.0391, 1.5007, 0.0078, 1.5842, 0.0078)
    ..close()
    ..moveTo(1.5261, -0.125)
    ..cubicTo(1.4611, -0.125, 1.4231, -0.1831, 1.4231, -0.2725)
    ..cubicTo(1.4231, -0.3628, 1.4611, -0.4194, 1.5261, -0.4194)
    ..cubicTo(1.592, -0.4194, 1.6276, -0.3613, 1.6276, -0.2725)
    ..cubicTo(1.6276, -0.1836, 1.5915, -0.125, 1.5261, -0.125)
    ..close()
    ..moveTo(1.8672, 0)
    ..lineTo(2.0377, 0)
    ..lineTo(2.0377, -0.5459)
    ..lineTo(1.8672, -0.5459)
    ..close()
    ..moveTo(1.9522, -0.6099)
    ..cubicTo(2.001, -0.6099, 2.0406, -0.6465, 2.0406, -0.6919)
    ..cubicTo(2.0406, -0.7373, 2.001, -0.7739, 1.9522, -0.7739)
    ..cubicTo(1.9039, -0.7739, 1.8643, -0.7373, 1.8643, -0.6919)
    ..cubicTo(1.8643, -0.6465, 1.9039, -0.6099, 1.9522, -0.6099)
    ..close()
    ..moveTo(2.4179, -0.5459)
    ..lineTo(2.3197, -0.5459)
    ..lineTo(2.3197, -0.6758)
    ..lineTo(2.1493, -0.6758)
    ..lineTo(2.1493, -0.5459)
    ..lineTo(2.0771, -0.5459)
    ..lineTo(2.0771, -0.4194)
    ..lineTo(2.1493, -0.4194)
    ..lineTo(2.1493, -0.1519)
    ..cubicTo(2.1493, -0.0479, 2.2104, 0.0078, 2.3261, 0.0078)
    ..cubicTo(2.3583, 0.0078, 2.3944, 0.0044, 2.4325, -0.0063)
    ..lineTo(2.4106, -0.1304)
    ..cubicTo(2.4013, -0.1279, 2.3749, -0.1245, 2.3632, -0.1245)
    ..cubicTo(2.3324, -0.1245, 2.3197, -0.1382, 2.3197, -0.167)
    ..lineTo(2.3197, -0.4194)
    ..lineTo(2.4179, -0.4194)
    ..close();

  static final Path _tick = Path()
    ..moveTo(0.8246, -0.2643)
    ..lineTo(0.8937, -0.197)
    ..lineTo(1.018, -0.3334);

  static const _ringX = 0.9178;
  static const _ringY = -0.2729;
  static final Rect _ring = Rect.fromCircle(
    center: const Offset(_ringX, _ringY),
    radius: HobitLogo.ringRadius,
  );

  @override
  void paint(Canvas canvas, Size size) {
    HobitLogo.paint(
      canvas,
      ringCenter: const Offset(_ringX, _baseline + _ringY) * size.height,
      size: size.height,
      color: color,
      trackColor: trackColor,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color || old.trackColor != trackColor;
}
