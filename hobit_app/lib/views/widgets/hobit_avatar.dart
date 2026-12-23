import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/motion.dart';
import '../../models/avatar.dart';
import 'avatar_painter.dart';

/// Round avatar. Without one it shows the first letter of [name], or a
/// "make your own" icon when there is no name either.
///
/// A [live] avatar moves a little every few seconds and jumps for joy when
/// [cheers] goes up. Use a still one where many are shown at the same time.
class HobitAvatar extends StatelessWidget {
  const HobitAvatar({
    super.key,
    required this.avatar,
    required this.size,
    this.name,
    this.live = false,
    this.cheers = 0,
    this.greets = false,
    this.cheerOnTap = false,
  });

  final Avatar? avatar;
  final double size;
  final String? name;
  final bool live;

  /// Something to be happy about, e.g. the number of finished habits.
  final int cheers;

  /// Jump once when it appears.
  final bool greets;
  final bool cheerOnTap;

  @override
  Widget build(BuildContext context) {
    final a = avatar;
    if (a != null) {
      return live
          ? _LiveAvatar(
              avatar: a,
              size: size,
              cheers: cheers,
              greets: greets,
              cheerOnTap: cheerOnTap,
            )
          : CustomPaint(size: Size.square(size), painter: AvatarPainter(a));
    }
    final letter = name?.trim() ?? '';
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: context.colors.secondary,
      child: letter.isEmpty
          ? Icon(Icons.add_reaction_outlined, size: size * 0.5, color: context.colors.primary)
          : Text(
              letter.characters.first.toUpperCase(),
              style: TextStyle(
                fontSize: size * 0.4,
                fontWeight: FontWeight.w700,
                color: context.colors.primary,
              ),
            ),
    );
  }
}

class _LiveAvatar extends StatefulWidget {
  const _LiveAvatar({
    required this.avatar,
    required this.size,
    required this.cheers,
    required this.greets,
    required this.cheerOnTap,
  });

  final Avatar avatar;
  final double size;
  final int cheers;
  final bool greets;
  final bool cheerOnTap;

  @override
  State<_LiveAvatar> createState() => _LiveAvatarState();
}

class _LiveAvatarState extends State<_LiveAvatar> with TickerProviderStateMixin {
  static final _random = math.Random();

  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..addStatusListener(_rest);
  late final AnimationController _joy = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addStatusListener(_rest);

  AvatarAct _act = AvatarAct.blink;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    _wait();
    if (widget.greets) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _cheer();
      });
    }
  }

  @override
  void didUpdateWidget(_LiveAvatar old) {
    super.didUpdateWidget(old);
    if (widget.cheers > old.cheers) _cheer();
  }

  /// Not when the phone asks for less motion, and not on a hidden tab or
  /// under another screen, where it would only use the battery.
  bool get _mayMove =>
      !context.reduceMotion && Visibility.of(context) && TickerMode.valuesOf(context).enabled;

  /// No frames are drawn between two movements. The random pause keeps
  /// several avatars from moving in step.
  void _wait() {
    _next?.cancel();
    _next = Timer(Duration(milliseconds: 900 + _random.nextInt(1800)), () {
      if (!_mayMove) return _wait();
      setState(() => _act = AvatarAct.values[_random.nextInt(AvatarAct.values.length)]);
      _idle.forward(from: 0);
    });
  }

  void _rest(AnimationStatus status) {
    if (status == AnimationStatus.completed) _wait();
  }

  void _cheer() {
    if (!_mayMove) return;
    _next?.cancel();
    _idle.reset();
    _joy.forward(from: 0);
  }

  @override
  void dispose() {
    _next?.cancel();
    _idle.dispose();
    _joy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only this small layer is painted again while it moves.
    final picture = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: AvatarPainter(widget.avatar, idle: _idle, joy: _joy, act: _act),
      ),
    );
    if (!widget.cheerOnTap) return picture;
    return GestureDetector(excludeFromSemantics: true, onTap: _cheer, child: picture);
  }
}
