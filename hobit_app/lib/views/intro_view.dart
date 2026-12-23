import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import 'widgets/common.dart';
import 'widgets/hobit_logo.dart';

/// Plays the animated intro on top of [child] (the Login screen).
///
/// The intro leaves by zooming through the ring of the logo, so [child] is
/// already in place behind it.
class IntroGate extends StatefulWidget {
  const IntroGate({super.key, required this.child, this.play = true});

  final Widget child;
  final bool play;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  late bool _playing = widget.play;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: _playing,
          child: ExcludeSemantics(excluding: _playing, child: widget.child),
        ),
        if (_playing) IntroView(onDone: () => setState(() => _playing = false)),
      ],
    );
  }
}

/// A short story in one continuous shot: the things people forget float
/// around, fly into the hobit ring and complete it, then the ring becomes the
/// o of the logo.
class IntroView extends StatefulWidget {
  const IntroView({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroView> createState() => _IntroViewState();
}

class _Thought {
  const _Thought(this.icon, this.label, this.x, this.y, this.depth);

  final IconData icon;
  final String label;

  /// Position from the centre, -1 to 1 of the half screen.
  final double x, y;

  /// 0 is far away, 1 is close to the viewer.
  final double depth;
}

const _thoughts = [
  _Thought(Icons.water_drop_outlined, 'Drink water', -0.42, -0.66, 1),
  _Thought(Icons.mail_outline, 'Monday email', 0.40, -0.47, 0.8),
  _Thought(Icons.menu_book_outlined, 'Read 10 pages', -0.38, 0.40, 0.9),
  _Thought(Icons.directions_run, 'Go for a run', 0.44, 0.60, 1),
  _Thought(Icons.call_outlined, 'Call mum', -0.56, -0.30, 0.35),
  _Thought(Icons.medication_outlined, 'Vitamins', 0.22, -0.74, 0.3),
  _Thought(Icons.self_improvement, 'Stretch', 0.62, 0.32, 0.4),
  _Thought(Icons.local_florist_outlined, 'Water the plants', -0.40, 0.78, 0.5),
];

// The story in seconds.
const _length = 8.9;
const _gatherStart = 3.0;
const _gatherStep = 0.17;
const _gatherTime = 1.15;
const _ringFull = _gatherStart + _gatherTime + 7 * _gatherStep;
const _flood = _ringFull + 1.0;

double _arrival(int i) => _gatherStart + _gatherTime + i * _gatherStep;

/// Progress of [t] between [from] and [to], eased.
double _part(double t, double from, double to, [Curve curve = Curves.easeInOutCubic]) =>
    curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

double _mix(double a, double b, double t) => a + (b - a) * t;

class _IntroViewState extends State<IntroView> with TickerProviderStateMixin {
  late final _story = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_length * 1000).round()),
  )..addListener(_feel);

  // Keeps the background alive while the last scene waits for a tap.
  late final _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  late final _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });

  late final _frame = Listenable.merge([_story, _ambient, _exit]);
  bool _started = false;
  int _felt = 0;

  double get _t => _story.value * _length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final media = MediaQuery.of(context);
    if (media.disableAnimations || media.accessibleNavigation) {
      // Reduced motion or a screen reader: only the last scene, standing still.
      _felt = _thoughts.length + 1;
      _story.value = 1;
      _exit.duration = const Duration(milliseconds: 250);
    } else {
      _story.forward();
      _ambient.repeat();
    }
  }

  /// Light taps in the hand as each thought lands in the ring.
  void _feel() {
    if (_exit.isAnimating || _felt > _thoughts.length) return;
    final next = _felt < _thoughts.length ? _arrival(_felt) : _ringFull + 0.2;
    if (_t < next) return;
    _felt < _thoughts.length ? HapticFeedback.selectionClick() : HapticFeedback.mediumImpact();
    _felt++;
  }

  void _leave() {
    if (_exit.isAnimating || _exit.isCompleted) return;
    _story.stop();
    _exit.forward();
  }

  @override
  void dispose() {
    _story.dispose();
    _ambient.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: _frame,
            builder: (context, _) => _buildFrame(context, constraints.biggest),
          ),
        ),
      ),
    );
  }

  Widget _buildFrame(BuildContext context, Size size) {
    final t = _t;
    final exit = _exit.value;
    final wide = size.width > size.height;
    final pad = MediaQuery.paddingOf(context);

    // The ring starts big in the middle and settles as the o of the logo.
    final settle = _part(t, _flood, _flood + 1.0);
    final logoSize = wide ? 72.0 : 88.0;
    final ringStart = Offset(size.width / 2, size.height * (wide ? 0.42 : 0.44));
    final ringEnd = Offset(
      size.width / 2 + HobitLogo.ringOffsetX * logoSize,
      size.height * (wide ? 0.24 : 0.34),
    );
    final ringCenter = Offset.lerp(ringStart, ringEnd, settle)!;

    var pulse = 0.0;
    for (var i = 0; i < _thoughts.length; i++) {
      final since = t - _arrival(i);
      if (since > 0) pulse += math.exp(-since * 9) * 0.05;
    }
    final appear = _part(t, _gatherStart - 0.3, _gatherStart + 0.5, Curves.easeOutBack);
    final ringSize = _mix(wide ? 210.0 : 270.0, logoSize, settle) * (0.6 + 0.4 * appear + pulse);

    // Leaving: the ring grows past the edges and shows what is behind it.
    final zoom = _part(exit, 0.08, 1, Curves.easeInOutCubic);
    final startRadius = ringSize * HobitLogo.ringRadius;
    final endRadius = size.longestSide * 1.35;
    final radius = startRadius * math.pow(endRadius / startRadius, zoom).toDouble();
    final leaving = 1 - _part(exit, 0, 0.35, Curves.easeOut);

    final light = t > _flood + 0.35;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (light || exit > 0.6) && Theme.of(context).brightness == Brightness.light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipPath(
            clipper: _RingHole(ringCenter, exit > 0 ? radius * _part(exit, 0, 0.2) : 0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _BackdropPainter(
                    t: t,
                    drift: _ambient.value,
                    ring: ringCenter,
                    colors: context.colors,
                  ),
                ),
                if (t < _ringFull) ..._buildThoughts(size, ringStart, t, leaving),
                _headline(
                  'So much\nto remember.',
                  top: ringStart.dy - 60,
                  size: wide ? 34 : 40,
                  color: Colors.white,
                  show: _Span(t, 0.7, 1.6),
                  hide: _part(t, 2.7, 3.2, Curves.easeIn),
                  opacity: leaving,
                ),
                _headline(
                  wide ? 'Let hobit remember it for you.' : 'Let hobit\nremember it for you.',
                  top: ringStart.dy + (wide ? 74 : 104),
                  size: wide ? 24 : 28,
                  color: Colors.white,
                  show: _Span(t, 4.2, 5.0),
                  hide: _part(t, _flood - 0.3, _flood + 0.1, Curves.easeIn),
                  opacity: leaving,
                ),
                _buildLastScene(t, wide, pad, ringEnd.dy + logoSize * 0.62, leaving),
              ],
            ),
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _RingPainter(
                t: t,
                center: ringCenter,
                size: radius / HobitLogo.ringRadius,
                appear: _part(t, _gatherStart - 0.3, _gatherStart + 0.2, Curves.easeOut),
                settle: settle,
                exit: exit,
                colors: context.colors,
              ),
            ),
          ),
          if (t < _length)
            Positioned(
              top: pad.top + 4,
              right: pad.right + 12,
              child: Opacity(
                opacity: leaving * _part(t, 0.5, 1.0) * (1 - _part(t, _length - 0.6, _length)),
                child: TextButton(
                  onPressed: _leave,
                  style: TextButton.styleFrom(
                    foregroundColor: light ? context.colors.textSecondary : Colors.white70,
                  ),
                  child: const Text('Skip'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildThoughts(Size size, Offset ring, double t, double opacity) {
    return [
      for (final (i, thought) in _thoughts.indexed)
        if (t < _arrival(i)) _buildThought(i, thought, size, ring, t, opacity),
    ];
  }

  Widget _buildThought(int i, _Thought th, Size size, Offset ring, double t, double opacity) {
    final enter = _part(t, 0.3 + i * 0.13, 1.5 + i * 0.13, Curves.easeOutCubic);
    final pull = _part(t, _arrival(i) - _gatherTime, _arrival(i), Curves.easeInCubic);

    // Floating: near thoughts move more than far ones.
    final sway = 5 + 9 * th.depth;
    final home = Offset(
      th.x * size.width / 2 + math.sin(t * 0.9 + i * 1.7) * sway,
      th.y * size.height / 2 + math.cos(t * 0.7 + i * 2.3) * sway,
    );
    final from = home * _mix(1.7, 1, enter);

    // Pulled in on a spiral.
    final distance = from.distance * (1 - pull);
    final angle = from.direction + pull * 2.4;
    final at = ring + Offset(math.cos(angle), math.sin(angle)) * distance;
    final scale = _mix(0.72, 1.08, th.depth) * _mix(0.5, 1, enter) * _mix(1, 0.18, pull);

    return Positioned(
      left: at.dx,
      top: at.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: ExcludeSemantics(
          child: Opacity(
            opacity: enter * opacity * _mix(0.5, 1, math.max(th.depth, pull)),
            child: Transform.scale(
              scale: scale,
              child: RepaintBoundary(child: _ThoughtChip(th)),
            ),
          ),
        ),
      ),
    );
  }

  /// Text that rises word by word and leaves upwards.
  Widget _headline(
    String text, {
    required double top,
    required double size,
    required Color color,
    required _Span show,
    double hide = 0,
    double opacity = 1,
  }) {
    if (show.t < show.from || hide >= 1) return const SizedBox.shrink();
    return Positioned(
      left: 24,
      right: 24,
      top: top - 24 * hide,
      child: Opacity(
        opacity: opacity * (1 - hide),
        child: _RisingText(text: text, size: size, color: color, show: show),
      ),
    );
  }

  Widget _buildLastScene(double t, bool wide, EdgeInsets pad, double top, double opacity) {
    const start = _flood + 0.75;
    if (t < start) return const SizedBox.shrink();
    final body = _part(t, start + 0.5, start + 1.2, Curves.easeOutCubic);
    final button = _part(t, start + 0.8, start + 1.5, Curves.easeOutCubic);
    return Positioned.fill(
      top: top,
      child: Opacity(
        opacity: opacity,
        child: Padding(
          padding: EdgeInsets.fromLTRB(28 + pad.left, 0, 28 + pad.right, 20 + pad.bottom),
          child: Column(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: wide ? 560 : 330,
                    child: Column(
                      children: [
                        _RisingText(
                          text: wide ? 'Never forget a habit again.' : 'Never forget\na habit again.',
                          size: wide ? 32 : 38,
                          color: context.colors.primary,
                          show: _Span(t, start, start + 0.9),
                        ),
                        const SizedBox(height: 14),
                        Opacity(
                          opacity: body,
                          child: Transform.translate(
                            offset: Offset(0, 16 * (1 - body)),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 380),
                              child: Text(
                                'Set it once. hobit reminds you, counts your progress '
                                'and keeps your streak.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.45,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Opacity(
                opacity: button,
                child: Transform.translate(
                  offset: Offset(0, 28 * (1 - button)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: PrimaryButton(
                      label: 'Get started',
                      trailing: Icons.arrow_forward,
                      onPressed: _leave,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Span {
  const _Span(this.t, this.from, this.to);

  final double t, from, to;
}

class _RisingText extends StatelessWidget {
  const _RisingText({
    required this.text,
    required this.size,
    required this.color,
    required this.show,
  });

  final String text;
  final double size;
  final Color color;
  final _Span show;

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.inter(
      fontSize: size,
      height: 1.18,
      letterSpacing: -size * 0.022,
      fontWeight: FontWeight.w700,
      color: color,
    );
    final lines = [for (final line in text.split('\n')) line.split(' ')];
    final count = lines.fold(0, (sum, line) => sum + line.length);
    final step = (show.to - show.from) * 0.5 / count;
    final time = (show.to - show.from) * 0.5 + step;

    var index = 0;
    Widget word(String value) {
      final from = show.from + step * index++;
      final p = _part(show.t, from, from + time, Curves.easeOutCubic);
      return Opacity(
        opacity: p,
        child: Transform.translate(
          offset: Offset(0, size * 0.6 * (1 - p)),
          child: Text(value, style: style),
        ),
      );
    }

    return Semantics(
      label: text.replaceAll('\n', ' '),
      header: true,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final line in lines)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: size * 0.24,
              children: [for (final value in line) word(value)],
            ),
        ],
      ),
    );
  }
}

class _ThoughtChip extends StatelessWidget {
  const _ThoughtChip(this.thought);

  final _Thought thought;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF3C7768),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x40FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 16, 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(thought.icon, size: 18, color: AppColors.logoTick),
            const SizedBox(width: 8),
            Text(
              thought.label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything except a circle, which lets the screen behind show through.
class _RingHole extends CustomClipper<Path> {
  const _RingHole(this.center, this.radius);

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) {
    final path = Path()..addRect(Offset.zero & size);
    if (radius <= 0) return path;
    return path
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(_RingHole old) => old.radius != radius || old.center != center;
}

/// Light, then deep green, then light again, each growing out of the centre,
/// with soft glows and rising dust on top.
class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({
    required this.t,
    required this.drift,
    required this.ring,
    required this.colors,
  });

  final double t;

  /// 0 to 1, repeating.
  final double drift;
  final Offset ring;
  final HobitColors colors;

  static const _night = Color(0xFF16392F);

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    final reach = size.longestSide * 1.15;
    canvas.drawRect(full, Paint()..color = colors.background);

    final night = _part(t, 0, 0.8);
    final day = _part(t, _flood, _flood + 0.95);
    if (day < 1) {
      canvas.drawCircle(size.center(Offset.zero), reach * night, Paint()..color = _night);
      _glow(canvas, size, const Offset(0.2, 0.25), 0.8, const Color(0xFF3F8A74), 0.5 * night, 0);
      _glow(canvas, size, const Offset(0.85, 0.75), 0.75, const Color(0xFF2C6658), 0.8 * night, 2);
    }
    if (day > 0) {
      canvas.drawCircle(ring, reach * day, Paint()..color = colors.background);
      _glow(canvas, size, const Offset(0.15, 0.2), 0.7, colors.logoTrack, 0.8 * day, 1);
      _glow(canvas, size, const Offset(0.9, 0.6), 0.6, colors.glow, 0.55 * day, 3);
    }

    final dust = Paint();
    final random = math.Random(7);
    final dustColor = Color.lerp(Colors.white, colors.primary, day)!;
    for (var i = 0; i < 34; i++) {
      final x = random.nextDouble();
      final y = random.nextDouble();
      final near = random.nextDouble();
      final laps = 1 + (near * 2).floor(); // whole laps, so the loop has no jump
      final dy = (y - drift * laps) % 1.0;
      final sway = math.sin(2 * math.pi * (drift * 2 + x)) * 10;
      final edge = math.sin(math.pi * dy); // fades in below, out above
      canvas.drawCircle(
        Offset(x * size.width + sway, dy * size.height),
        0.8 + near * 1.8,
        dust..color = dustColor.withValues(alpha: (0.1 + 0.25 * near) * edge * night),
      );
    }
  }

  void _glow(Canvas canvas, Size size, Offset at, double radius, Color color, double alpha, int k) {
    if (alpha <= 0) return;
    final turn = 2 * math.pi * drift + k;
    final center = Offset(
      (at.dx + math.sin(turn) * 0.08) * size.width,
      (at.dy + math.cos(turn) * 0.05) * size.height,
    );
    final rect = Rect.fromCircle(center: center, radius: radius * size.shortestSide);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.t != t || old.drift != drift || old.ring != ring || old.colors != colors;
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.t,
    required this.center,
    required this.size,
    required this.appear,
    required this.settle,
    required this.exit,
    required this.colors,
  });

  final double t;
  final Offset center;
  final double size;
  final double appear;
  final double settle;
  final double exit;
  final HobitColors colors;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (appear <= 0) return;

    // Every thought that lands fills one more piece of the ring.
    var fill = 0.0;
    for (var i = 0; i < _thoughts.length; i++) {
      fill += _part(t, _arrival(i) - 0.05, _arrival(i) + 0.35, Curves.easeOutCubic);
    }
    fill = _mix(fill / _thoughts.length, HobitLogo.ringFill, settle);

    _burst(canvas);
    HobitLogo.paint(
      canvas,
      ringCenter: center,
      size: size,
      ring: fill,
      letters: _part(t, _flood + 0.35, _flood + 1.25, Curves.easeOutCubic) *
          (1 - _part(exit, 0, 0.2)),
      tick: _part(t, _ringFull + 0.2, _ringFull + 0.55) * (1 - _part(exit, 0, 0.2)),
      opacity: appear * (1 - _part(exit, 0.7, 1)),
      color: Color.lerp(Colors.white, colors.primary, _part(t, _flood, _flood + 0.3))!,
      trackColor: Color.lerp(
        const Color(0x2EFFFFFF),
        colors.logoTrack,
        _part(t, _flood, _flood + 0.3),
      )!,
    );
  }

  /// Sparks when the ring is complete.
  void _burst(Canvas canvas) {
    final p = _part(t, _ringFull + 0.2, _ringFull + 1.2, Curves.easeOutCubic);
    if (p <= 0 || p >= 1) return;
    final random = math.Random(3);
    final paint = Paint();
    final radius = size * HobitLogo.ringRadius;
    for (var i = 0; i < 26; i++) {
      final angle = (i + random.nextDouble()) / 26 * 2 * math.pi;
      final far = radius * (1.15 + p * (0.5 + random.nextDouble() * 1.3));
      final color = i.isEven ? AppColors.logoTick : AppColors.logoTrack;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * far,
        (1.5 + random.nextDouble() * 3) * (1 - p),
        paint..color = color.withValues(alpha: 1 - p),
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.t != t || old.exit != exit || old.center != center || old.size != size || old.colors != colors;
}
