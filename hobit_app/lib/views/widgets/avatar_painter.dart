import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/avatar.dart';

/// Draws the head as a sticker, flat colours with a white edge, on a
/// 100 x 100 field that is scaled to the widget.
class AvatarPainter extends CustomPainter {
  AvatarPainter(this.avatar, {this.idle, this.joy, this.act = AvatarAct.blink})
      : super(repaint: Listenable.merge([idle, joy]));

  final Avatar avatar;

  /// One small idle movement, 0 to 1. Null draws a still picture.
  final Animation<double>? idle;

  /// One happy jump with confetti, 0 to 1.
  final Animation<double>? joy;
  final AvatarAct act;

  static const _ink = Color(0xFF1F1A24);
  static const _white = Color(0xFFFFFFFF);
  static const _gold = Color(0xFFFFC21F);
  static const _red = Color(0xFFFF4B5C);
  static const _mouthDark = Color(0xFF5B1428);
  static const _confetti = [
    Color(0xFFFF5D73),
    Color(0xFFFFC93C),
    Color(0xFF4D96FF),
    Color(0xFF35C97B),
    Color(0xFFA66BFF),
  ];

  static const _left = Offset(38.5, 56);
  static const _right = Offset(61.5, 56);

  // ---------- Colours ----------

  static Color accentOf(AvatarColor color) => Color(switch (color) {
        AvatarColor.grass => 0xFF2FBF71,
        AvatarColor.coral => 0xFFFF6B5E,
        AvatarColor.sky => 0xFF38B6FF,
        AvatarColor.sunny => 0xFFFFC21F,
        AvatarColor.violet => 0xFF8B5CF6,
        AvatarColor.berry => 0xFFFF4F9A,
        AvatarColor.teal => 0xFF12A594,
        AvatarColor.ocean => 0xFF2F5BEA,
        AvatarColor.orange => 0xFFFF8A1F,
        AvatarColor.lime => 0xFFA4DD2B,
      });

  late final Color _accent = accentOf(avatar.color);

  late final Color _skin = Color(switch (avatar.skin) {
    AvatarSkin.porcelain => 0xFFFFDCC6,
    AvatarSkin.light => 0xFFFBBF97,
    AvatarSkin.warm => 0xFFE89F6B,
    AvatarSkin.tan => 0xFFC67B49,
    AvatarSkin.brown => 0xFF985433,
    AvatarSkin.deep => 0xFF6C3B28,
  });

  late final Color _hair = Color(switch (avatar.shade) {
    AvatarShade.black => 0xFF2B2230,
    AvatarShade.brown => 0xFF6A3B26,
    AvatarShade.chestnut => 0xFFB4582B,
    AvatarShade.blonde => 0xFFFFC94A,
    AvatarShade.orange => 0xFFFF6A21,
    AvatarShade.pink => 0xFFFF64A8,
    AvatarShade.blue => 0xFF3E73FF,
    AvatarShade.green => 0xFF1FB889,
  });

  static Color _dark(Color c, [double by = 0.18]) => Color.lerp(c, const Color(0xFF3A0F3D), by)!;
  static Color _bright(Color c, [double by = 0.25]) => Color.lerp(c, _white, by)!;

  /// Ears, nose and shadows: a redder skin.
  late final Color _skinShade = Color.lerp(_dark(_skin, 0.12), _red, 0.16)!;

  /// Draws something and its mirror image.
  static void _both(void Function(double side) draw) {
    draw(-1);
    draw(1);
  }

  /// A point given for the left half, on the given side.
  static Offset _at(double side, double x, double y) => Offset(side < 0 ? x : 100 - x, y);

  @override
  void paint(Canvas canvas, Size size) {
    final pose = _Pose.at(act, idle?.value ?? 0, joy?.value ?? 0);
    canvas
      ..save()
      ..scale(size.width / 100)
      ..save()
      // Lean and stretch from the chin.
      ..translate(50, 92 - pose.hop)
      ..rotate(pose.tilt)
      ..scale(2 - pose.stretch, pose.stretch)
      ..translate(-50, -92);
    // The same outlines three times: a shadow, the white edge, the drawing.
    canvas
      ..save()
      ..translate(0, 1.6);
    _head(_Pen(canvas, edge: _ink.withValues(alpha: 0.13)), pose);
    canvas.restore();
    _head(_Pen(canvas, edge: _white), pose);
    _head(_Pen(canvas), pose);
    canvas.restore();
    if (pose.confetti > 0) _throwConfetti(canvas, pose.confetti);
    canvas.restore();
  }

  /// Only things that reach the outside belong here; what lies inside the
  /// face is drawn by [_face], once.
  void _head(_Pen pen, _Pose pose) {
    _underHat(pen, () => _hairBehind(pen, pose));
    final covered = avatar.hair == AvatarHair.headscarf;
    if (!covered) {
      _both((side) {
        pen.dot(_at(side, 21.5, 60), 7.5, _skin);
        if (pen.inside) pen.dot(_at(side, 21.5, 60.5), 3.8, _skinShade);
        if (avatar.extra == AvatarExtra.earrings) {
          final c = _at(side, 20, 71) + Offset(pose.flop * 6, 0);
          pen.arc(Rect.fromCircle(center: c, radius: 4), 0, 2 * math.pi, _gold, 2.6);
        }
      });
    }
    pen.shape(
      Path()
        ..addRRect(
          RRect.fromRectAndCorners(
            covered ? const Rect.fromLTRB(27, 32, 73, 88) : const Rect.fromLTRB(23, 28, 77, 89),
            topLeft: const Radius.circular(22),
            topRight: const Radius.circular(22),
            bottomLeft: const Radius.elliptical(27, 25),
            bottomRight: const Radius.elliptical(27, 25),
          ),
        ),
      _skin,
    );
    _beard(pen);
    if (pen.inside) _face(pen, pose);
    _underHat(pen, () => _hairInFront(pen, pose));
    if (pen.inside) _brows(pen, pose);
    _glasses(pen, pose);
    _hat(pen, pose);
    if (avatar.extra == AvatarExtra.headphones) _headphones(pen);
  }

  // ---------- Hair ----------

  /// Whether the hat covers the top of the head.
  bool get _covered => switch (avatar.hat) {
        AvatarHat.bucket || AvatarHat.beanie || AvatarHat.cap => true,
        _ => false,
      };

  /// Tall hair must not stick out above a hat.
  void _underHat(_Pen pen, VoidCallback draw) {
    final tall = avatar.hair == AvatarHair.quiff || avatar.hair == AvatarHair.topKnot;
    if (!tall || !_covered) return draw();
    pen.canvas
      ..save()
      ..clipRect(const Rect.fromLTRB(-20, 31, 120, 120));
    draw();
    pen.canvas.restore();
  }

  void _hairBehind(_Pen pen, _Pose pose) {
    final back = _dark(_hair, 0.28);
    final f = pose.flop * 9;
    switch (avatar.hair) {
      case AvatarHair.long:
        pen.shape(
          Path()
            ..moveTo(17, 46)
            ..cubicTo(17, 8, 83, 8, 83, 46)
            ..cubicTo(83, 58, 93 + f, 62, 87 + f, 74)
            ..cubicTo(94 + f, 82, 86 + f, 94, 74 + f, 91)
            ..lineTo(26 + f, 91)
            ..cubicTo(14 + f, 94, 6 + f, 82, 13 + f, 74)
            ..cubicTo(7 + f, 62, 17, 58, 17, 46),
          back,
        );
      case AvatarHair.bob:
        pen.shape(
          Path()
            ..moveTo(15, 48)
            ..cubicTo(15, 8, 85, 8, 85, 48)
            ..cubicTo(85, 60, 92 + f, 68, 89 + f, 78)
            ..quadraticBezierTo(78, 84, 68, 78)
            ..lineTo(32, 78)
            ..quadraticBezierTo(22, 84, 11 + f, 78)
            ..cubicTo(8 + f, 68, 15, 60, 15, 48),
          back,
        );
      case AvatarHair.curly:
        for (var i = 0; i < 15; i++) {
          final a = math.pi * (0.84 + i * 1.32 / 14);
          pen.dot(
            Offset(50 + 32 * math.cos(a) + f * 0.5, 45 + 29 * math.sin(a)),
            i.isEven ? 11 : 9.5,
            i.isEven ? _hair : back,
          );
        }
      case AvatarHair.topKnot:
        pen
          ..dot(Offset(50 + f, 11), 8.5, _hair)
          ..dot(Offset(43 + f * 0.8, 15), 5, _hair)
          ..dot(Offset(57 + f * 0.8, 15), 5, _hair);
        if (pen.inside) {
          pen.arc(Rect.fromLTRB(45 + f, 6, 56 + f, 17), 3.4, 2, _bright(_hair), 2);
        }
      case AvatarHair.braids:
        _both((side) {
          for (var i = 0; i < 4; i++) {
            pen.dot(
              _at(side, 16 - i * 0.8, 58 + i * 9.0) + Offset(f * i / 3, 0),
              7.4 - i * 0.7,
              i.isEven ? _hair : _dark(_hair, 0.16),
            );
          }
          pen.dot(_at(side, 13.6, 93) + Offset(f * 1.2, -1), 3.4, _accent);
        });
      case AvatarHair.headscarf:
        pen.shape(
          Path()
            ..moveTo(16, 50)
            ..cubicTo(14, 6, 86, 6, 84, 50)
            ..cubicTo(84, 68, 92, 80, 84, 93)
            ..quadraticBezierTo(50, 99, 16, 93)
            ..cubicTo(8, 80, 16, 68, 16, 50),
          _accent,
        );
        if (pen.inside) {
          pen
            ..arc(const Rect.fromLTRB(21, 17, 79, 100), 3.5, 1.3, _bright(_accent, 0.4), 2.4)
            ..arc(const Rect.fromLTRB(18, 60, 74, 95), 0.35, 1.5, _dark(_accent, 0.25), 2.4)
            ..arc(const Rect.fromLTRB(24, 62, 88, 97), 1.2, 1.3, _dark(_accent, 0.25), 2.4);
        }
      case AvatarHair.quiff:
      case AvatarHair.none:
        break;
    }
  }

  void _hairInFront(_Pen pen, _Pose pose) {
    final f = pose.flop * 6;
    final shine = _bright(_hair, 0.35);
    switch (avatar.hair) {
      case AvatarHair.long: // parted at the side, with one lighter strand
        pen.shape(
          Path()
            ..moveTo(17, 64)
            ..cubicTo(10, 6, 90, 6, 83, 64)
            ..cubicTo(80, 48, 74, 38, 60 + f, 32)
            ..cubicTo(48, 45, 34, 46, 25, 46)
            ..quadraticBezierTo(20, 52, 17, 64),
          _hair,
        );
        if (pen.inside) {
          pen
            ..curve([const Offset(62, 27), Offset(78 + f, 36), const Offset(80, 53)], shine, 3.4)
            ..curve([const Offset(55, 26), Offset(42, 36 + f * 0.3), const Offset(28, 38)], shine, 2.2);
        }
      case AvatarHair.bob:
        pen.shape(
          Path()
            ..moveTo(15, 66)
            ..cubicTo(8, 7, 92, 7, 85, 66)
            ..quadraticBezierTo(80, 56, 77, 43)
            ..quadraticBezierTo(50 + f, 49, 23, 43)
            ..quadraticBezierTo(20, 56, 15, 66),
          _hair,
        );
        if (pen.inside) {
          for (final x in [36.0, 50.0, 64.0]) {
            pen.curve(
              [Offset(50 + (x - 50) * 0.5, 25), Offset(x + f, 33), Offset(x + f, 40)],
              shine,
              2.2,
            );
          }
        }
      case AvatarHair.curly:
        for (final (i, x, y) in [
          (0, 26.0, 39.0),
          (1, 74.0, 39.0),
          (2, 35.0, 31.0),
          (3, 65.0, 31.0),
          (4, 50.0, 29.0),
        ]) {
          pen.dot(Offset(x + f * 0.5, y), i == 4 ? 10.5 : 9.5, _hair);
          if (pen.inside) {
            pen.arc(
              Rect.fromCircle(center: Offset(x + f * 0.5, y), radius: 5),
              3.3,
              1.9,
              shine,
              2,
            );
          }
        }
      case AvatarHair.quiff:
        pen.shape(
          Path()
            ..moveTo(21, 54)
            ..cubicTo(14, 30, 22, 22, 34, 22)
            ..cubicTo(36 + f, 8, 62 + f, 6, 66 + f, 15)
            ..cubicTo(80 + f, 12, 88, 28, 79, 54)
            ..quadraticBezierTo(76, 46, 75, 38)
            ..quadraticBezierTo(50, 44, 27, 36)
            ..quadraticBezierTo(24, 46, 21, 54),
          _hair,
        );
        if (pen.inside) {
          pen
            ..curve([const Offset(36, 32), Offset(40 + f, 20), Offset(54 + f, 14)], shine, 3)
            ..curve([const Offset(50, 34), Offset(56 + f, 24), Offset(68 + f, 21)], shine, 2.4);
        }
      case AvatarHair.topKnot:
        pen.shape(
          Path()
            ..moveTo(20, 58)
            ..cubicTo(12, 9, 88, 9, 80, 58)
            ..quadraticBezierTo(76, 42, 62, 35)
            ..quadraticBezierTo(50, 31, 38, 35)
            ..quadraticBezierTo(24, 42, 20, 58),
          _hair,
        );
        if (pen.inside) {
          for (final x in [30.0, 43.0, 57.0, 70.0]) {
            pen.curve(
              [Offset(50 + (x - 50) * 0.3, 21), Offset(50 + (x - 50) * 0.8, 24), Offset(x, 34)],
              _dark(_hair, 0.22),
              2,
            );
          }
          pen.line(const Offset(44, 19.5), const Offset(56, 19.5), _accent, 4);
        }
      case AvatarHair.braids: // parted in the middle
        pen.shape(
          Path()
            ..moveTo(18, 60)
            ..cubicTo(11, 10, 89, 10, 82, 60)
            ..quadraticBezierTo(76, 42, 50, 33)
            ..quadraticBezierTo(24, 42, 18, 60),
          _hair,
        );
        if (pen.inside) {
          pen.line(const Offset(50, 23), const Offset(50, 32), _skinShade, 1.8);
          _both(
            (side) => pen.curve(
              [_at(side, 45, 26), _at(side, 31, 31), _at(side, 25, 41)],
              shine,
              2.4,
            ),
          );
        }
      case AvatarHair.headscarf:
        if (pen.inside) {
          pen.arc(const Rect.fromLTRB(27, 31, 73, 74), math.pi, math.pi, _dark(_accent, 0.3), 3.4);
        }
      case AvatarHair.none:
        if (pen.inside) {
          pen.arc(const Rect.fromLTRB(31, 33, 60, 58), 3.6, 0.9, _bright(_skin, 0.55), 3);
        }
    }
  }

  void _beard(_Pen pen) {
    final color = _dark(_hair, 0.1);
    if (avatar.beard == AvatarBeard.full) {
      final path = Path()
        ..moveTo(22, 58)
        ..cubicTo(26, 68, 34, 67, 50, 67)
        ..cubicTo(66, 67, 74, 68, 78, 58)
        ..cubicTo(82, 76, 78, 86, 71, 90);
      // A curly lower edge.
      for (final (x, y) in [(64.0, 95.0), (50.0, 97.0), (36.0, 95.0), (29.0, 90.0)]) {
        path.arcToPoint(Offset(x, y), radius: const Radius.circular(8));
      }
      path
        ..cubicTo(22, 86, 18, 76, 22, 58)
        ..close();
      pen.shape(path, color);
    }
    if (avatar.beard == AvatarBeard.goatee) {
      pen.shape(
        Path()
          ..moveTo(41, 82)
          ..quadraticBezierTo(50, 79, 59, 82)
          ..quadraticBezierTo(59, 95, 50, 96)
          ..quadraticBezierTo(41, 95, 41, 82),
        color,
      );
    }
  }

  // ---------- Face ----------

  void _face(_Pen pen, _Pose pose) {
    final c = pen.canvas;
    _both((side) {
      if (avatar.beard != AvatarBeard.full) {
        c.drawOval(
          Rect.fromCenter(center: _at(side, 29.5, 71), width: 10, height: 7),
          _fill(_red.withValues(alpha: 0.38)),
        );
      }
      if (avatar.extra == AvatarExtra.freckles) {
        for (final (x, y) in [(28.0, 67.5), (32.5, 69.0), (28.5, 72.0), (33.0, 73.5)]) {
          pen.dot(_at(side, x, y), 1.1, _dark(_skin, 0.42));
        }
      }
    });
    _mouth(pen, pose.happy ? AvatarMouth.laugh : avatar.mouth);
    if (avatar.beard == AvatarBeard.moustache || avatar.beard == AvatarBeard.full) {
      final m = Path()..moveTo(50, 68);
      m
        ..cubicTo(56, 64, 63, 68, 68, 73)
        ..cubicTo(62, 76, 55, 74, 50, 71.5)
        ..cubicTo(45, 74, 38, 76, 32, 73)
        ..cubicTo(37, 68, 44, 64, 50, 68);
      pen.shape(m, _dark(_hair, avatar.beard == AvatarBeard.full ? 0.3 : 0.1));
    }
    _eyes(pen, pose);
    // The nose sits on top of the eyes, slightly to one side.
    c.drawOval(
      Rect.fromCenter(center: Offset(50 + pose.look * 1.5, 64.5), width: 11, height: 7.4),
      _fill(_skinShade),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(48.4 + pose.look * 1.5, 63.2), width: 3.6, height: 2),
      _fill(_bright(_skinShade, 0.4)),
    );
    if (avatar.extra == AvatarExtra.star) _star(pen, const Offset(71, 71), 5.2, _gold);
    if (avatar.extra == AvatarExtra.plaster) {
      c
        ..save()
        ..translate(70, 72)
        ..rotate(-0.5)
        ..drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTRB(-7, -2.8, 7, 2.8), const Radius.circular(2.8)),
          _fill(_bright(_accent, 0.35)),
        )
        ..drawRect(const Rect.fromLTRB(-2.4, -2.8, 2.4, 2.8), _fill(_accent))
        ..restore();
    }
  }

  void _brows(_Pen pen, _Pose pose) {
    if (_covered) return;
    final color = avatar.hair == AvatarHair.none || avatar.hair == AvatarHair.headscarf
        ? _dark(_skin, 0.6)
        : _dark(_hair, 0.35);
    final up = pose.brow;
    pen
      ..curve([Offset(31, 43.5 - up), Offset(37, 39 - up), Offset(44, 42 - up)], color, 3.2)
      ..curve([Offset(56, 41 - up), Offset(63, 37.5 - up), Offset(69, 42.5 - up)], color, 3.2);
  }

  void _eyes(_Pen pen, _Pose pose) {
    final c = pen.canvas;
    final kind = pose.happy ? AvatarEyes.laughing : avatar.eyes;
    // Blinking squeezes the eyes around their own height.
    c
      ..save()
      ..translate(0, _left.dy + 2)
      ..scale(1, 1 - 0.92 * pose.blink)
      ..translate(0, -_left.dy - 2);
    for (final (at, side) in [(_left, -1.0), (_right, 1.0)]) {
      final white = Rect.fromCenter(center: at, width: 18, height: 22);

      void open({double lookX = 0, double lookY = 0}) {
        // One pupil a touch bigger: less doll, more cartoon.
        final r = side < 0 ? 5.3 : 5.9;
        final p = at + Offset((lookX + pose.look * 3.2).clamp(-3.4, 3.4), 1.5 + lookY);
        c
          ..drawOval(white, _fill(_white))
          ..save()
          ..clipPath(Path()..addOval(white))
          ..drawOval(Rect.fromCenter(center: p, width: r * 2, height: r * 2.7), _fill(_ink))
          ..drawCircle(p + Offset(r * 0.32, -r * 0.62), r * 0.36, _fill(_white))
          ..restore();
      }

      void closed() => pen.curve(
            [at + const Offset(-8, 3), at + const Offset(0, -9), at + const Offset(8, 3)],
            _ink,
            3.4,
          );

      switch (kind) {
        case AvatarEyes.wide:
          open(lookX: -side * 1.2);
        case AvatarEyes.side:
          open(lookX: 3.2, lookY: -1.5);
        case AvatarEyes.lashes:
          for (final (dx, dy) in [(5.5, -11.0), (9.0, -7.5), (10.6, -3.0)]) {
            pen.line(
              at + Offset(dx * side * 0.8, dy * 0.8),
              at + Offset(dx * side * 1.22, dy * 1.22),
              _ink,
              2.2,
            );
          }
          open(lookX: -side);
        case AvatarEyes.laughing:
          closed();
        case AvatarEyes.sleepy:
          open(lookY: 2.5);
          c
            ..save()
            ..clipPath(Path()..addOval(white.inflate(0.4)))
            ..drawRect(
              Rect.fromLTRB(white.left - 1, white.top - 1, white.right + 1, at.dy),
              _fill(_dark(_skin, 0.2)),
            )
            ..restore();
          pen.line(at + const Offset(-9, 0), at + const Offset(9, 0), _ink, 2.4);
        case AvatarEyes.wink:
          side < 0 ? open(lookX: 1) : closed();
        case AvatarEyes.star:
          _star(pen, at, 10, _gold);
        case AvatarEyes.heart:
          c
            ..save()
            ..translate(at.dx, at.dy)
            ..scale(1.25);
          pen
            ..shape(
              Path()
                ..moveTo(0, 7.5)
                ..cubicTo(-14, -1, -6.5, -11, 0, -4)
                ..cubicTo(6.5, -11, 14, -1, 0, 7.5),
              const Color(0xFFFF2E5F),
            )
            ..dot(const Offset(-3.6, -3.2), 1.6, _white);
          c.restore();
      }
    }
    c.restore();
  }

  void _mouth(_Pen pen, AvatarMouth mouth) {
    final c = pen.canvas;
    const y = 76.0;
    switch (mouth) {
      case AvatarMouth.smile:
        pen
          ..curve([const Offset(39, y - 1), const Offset(50, y + 9), const Offset(61, y - 1)], _ink, 3)
          ..curve([const Offset(37, y), const Offset(38.5, y - 2.5), const Offset(41, y - 2)], _ink, 2);
      case AvatarMouth.laugh:
        final open = Path()
          ..moveTo(35.5, y - 4)
          ..quadraticBezierTo(50, y, 64.5, y - 4)
          ..cubicTo(66, y + 13, 34, y + 13, 35.5, y - 4);
        c
          ..drawPath(open, _fill(_mouthDark))
          ..save()
          ..clipPath(open)
          ..drawOval(const Rect.fromLTRB(40, y + 3.5, 60, y + 14), _fill(_red))
          ..drawPath(
            Path()
              ..moveTo(34, y - 6)
              ..lineTo(66, y - 6)
              ..lineTo(64, y)
              ..quadraticBezierTo(50, y + 4.5, 36, y)
              ..close(),
            _fill(_white),
          )
          ..restore();
      case AvatarMouth.teeth:
        final open = Path()
          ..moveTo(36, y - 3.5)
          ..quadraticBezierTo(50, y - 0.5, 64, y - 3.5)
          ..cubicTo(66, y + 7.5, 58, y + 8, 50, y + 8)
          ..cubicTo(42, y + 8, 34, y + 7.5, 36, y - 3.5);
        c
          ..drawPath(open, _fill(_white))
          ..save()
          ..clipPath(open);
        for (final x in [41.0, 47.0, 53.0, 59.0]) {
          pen.line(Offset(x, y - 5), Offset(x, y + 9), _ink.withValues(alpha: 0.75), 1.1);
        }
        pen.line(const Offset(34, y + 2.8), const Offset(66, y + 2.8), _ink.withValues(alpha: 0.75), 1.1);
        c
          ..restore()
          ..drawPath(open, _stroke(_ink, 2.2));
      case AvatarMouth.smirk:
        pen
          ..curve([const Offset(42, y + 2), const Offset(53, y + 5), const Offset(61, y - 3)], _ink, 3)
          ..curve([const Offset(59, y - 4.5), const Offset(62, y - 4), const Offset(63, y - 1)], _ink, 2);
      case AvatarMouth.surprised:
        c
          ..drawOval(
            Rect.fromCenter(center: const Offset(50, y + 2.5), width: 11.5, height: 13),
            _fill(_mouthDark),
          )
          ..drawOval(
            Rect.fromCenter(center: const Offset(50, y + 6), width: 7, height: 4.6),
            _fill(_red),
          );
      case AvatarMouth.tongue:
        pen
          ..shape(
            Path()
              ..addRRect(
                RRect.fromRectAndCorners(
                  const Rect.fromLTRB(48, y + 1.5, 58, y + 12),
                  bottomLeft: const Radius.circular(5),
                  bottomRight: const Radius.circular(5),
                ),
              ),
            _red,
          )
          ..line(const Offset(53, y + 4), const Offset(53, y + 8), _dark(_red, 0.3), 1.4)
          ..curve([const Offset(38, y - 1), const Offset(50, y + 6), const Offset(62, y - 1)], _ink, 3);
      case AvatarMouth.lips:
        final lip = Color.lerp(_red, const Color(0xFFD6246E), 0.45)!;
        pen
          ..shape(
            Path()
              ..moveTo(40, y + 1)
              ..cubicTo(44, y - 5, 48, y - 5, 50, y - 2.5)
              ..cubicTo(52, y - 5, 56, y - 5, 60, y + 1)
              ..cubicTo(56, y + 8.5, 44, y + 8.5, 40, y + 1),
            lip,
          )
          ..curve(
            [const Offset(41.5, y + 1), const Offset(50, y + 3), const Offset(58.5, y + 1)],
            _dark(lip, 0.55),
            1.7,
          );
      case AvatarMouth.calm:
        pen.line(const Offset(43, y + 2), const Offset(57, y + 2), _ink, 3);
    }
  }

  static void _star(_Pen pen, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final p = c + Offset.fromDirection(-math.pi / 2 + i * math.pi / 5, i.isEven ? r : r * 0.52);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    pen.canvas.drawPath(path, _stroke(color, r * 0.3));
    pen.shape(path, color);
  }

  // ---------- Things to wear ----------

  void _glasses(_Pen pen, _Pose pose) {
    if (avatar.glasses == AvatarGlasses.none) return;
    final frame = avatar.glasses == AvatarGlasses.round ? _ink : _accent;
    pen
      ..line(const Offset(27, 53), const Offset(20, 51), frame, 3)
      ..line(const Offset(73, 53), const Offset(80, 51), frame, 3);
    if (!pen.inside) return;
    pen.line(const Offset(46, 54), const Offset(54, 54), frame, 3.2);
    for (final at in [_left, _right]) {
      final Path lens;
      if (avatar.glasses == AvatarGlasses.round) {
        lens = Path()..addOval(Rect.fromCenter(center: at, width: 23, height: 25));
      } else {
        lens = Path()
          ..addRRect(
            RRect.fromRectAndCorners(
              Rect.fromCenter(center: at, width: 23, height: 23),
              topLeft: const Radius.circular(5),
              topRight: const Radius.circular(5),
              bottomLeft: const Radius.circular(10),
              bottomRight: const Radius.circular(10),
            ),
          );
      }
      if (avatar.glasses == AvatarGlasses.sun) {
        pen
          ..shape(lens, _ink)
          ..line(at + const Offset(-5, 3), at + const Offset(1, -6), _white.withValues(alpha: 0.7), 2.8)
          ..line(at + const Offset(0, 4), at + const Offset(4, -2), _white.withValues(alpha: 0.4), 2);
      }
      pen.canvas.drawPath(lens, _stroke(frame, 3.2));
    }
  }

  void _hat(_Pen pen, _Pose pose) {
    final c = pen.canvas;
    final f = pose.flop;
    // A head scarf already has the chosen colour.
    final tone = avatar.hair == AvatarHair.headscarf ? _dark(_accent, 0.35) : _accent;
    final light = _bright(tone, 0.35);
    final deep = _dark(tone, 0.22);
    // Hats fly up a little when the head jumps.
    c
      ..save()
      ..translate(0, -pose.hatLift);
    switch (avatar.hat) {
      case AvatarHat.none:
        break;
      case AvatarHat.bucket:
        pen
          ..shape(
            Path()
              ..moveTo(26, 34)
              ..cubicTo(27, 6, 40, 7, 50, 7)
              ..cubicTo(60, 7, 73, 6, 74, 34)
              ..close(),
            tone,
          )
          ..shape(
            Path()
              ..moveTo(26, 28)
              ..quadraticBezierTo(50, 35, 74, 28)
              ..quadraticBezierTo(88, 36, 92, 46)
              ..quadraticBezierTo(50, 38, 8, 46)
              ..quadraticBezierTo(12, 36, 26, 28),
            deep,
          );
        if (pen.inside) {
          pen
            ..curve([const Offset(27, 26), const Offset(50, 33), const Offset(73, 26)], light, 3)
            ..curve([const Offset(36, 21), const Offset(38, 13), const Offset(45, 12)], light, 2.6);
        }
      case AvatarHat.beanie:
        pen
          ..dot(Offset(50 + f * 12, 9), 6.5, light)
          ..shape(
            Path()
              ..moveTo(18, 38)
              ..cubicTo(18, 6, 82, 6, 82, 38)
              ..close(),
            tone,
          );
        if (pen.inside) {
          for (final x in [32.0, 44.0, 56.0, 68.0]) {
            pen.curve([Offset(50 + (x - 50) * 0.5, 16), Offset(x, 22), Offset(x, 33)], deep, 2.2);
          }
        }
        pen.shape(
          Path()
            ..addRRect(
              RRect.fromRectAndRadius(const Rect.fromLTRB(14, 32, 86, 43), const Radius.circular(5.5)),
            ),
          light,
        );
      case AvatarHat.cap:
        pen
          ..shape(
            Path()
              ..moveTo(19, 38)
              ..cubicTo(17, 5, 83, 5, 81, 38)
              ..close(),
            tone,
          )
          ..shape(
            Path()
              ..moveTo(36, 36)
              ..quadraticBezierTo(74, 25, 95, 38)
              ..quadraticBezierTo(97, 44, 90, 44)
              ..quadraticBezierTo(66, 37, 36, 42)
              ..close(),
            deep,
          );
        if (pen.inside) {
          pen
            ..curve([const Offset(50, 14), const Offset(38, 20), const Offset(36, 34)], deep, 1.8)
            ..dot(const Offset(50, 14.5), 2.6, light);
          _star(pen, const Offset(58, 24), 5, _white);
        }
      case AvatarHat.crown:
        pen.shape(
          Path()
            ..moveTo(28, 33)
            ..lineTo(24, 11)
            ..lineTo(38, 20)
            ..lineTo(50, 5)
            ..lineTo(62, 20)
            ..lineTo(76, 11)
            ..lineTo(72, 33)
            ..quadraticBezierTo(50, 27, 28, 33),
          _gold,
        );
        if (pen.inside) {
          pen
            ..curve(
              [const Offset(30, 30), const Offset(50, 24), const Offset(70, 30)],
              const Color(0xFFF59A0C),
              2.8,
            )
            ..dot(const Offset(50, 17.5), 3.2, tone == _gold ? _red : tone)
            ..dot(const Offset(35, 22.5), 2, _white)
            ..dot(const Offset(65, 22.5), 2, _white);
        }
      case AvatarHat.party:
        final cone = Path()
          ..moveTo(31, 33)
          ..lineTo(50 + f * 6, 5)
          ..lineTo(69, 33)
          ..quadraticBezierTo(50, 26, 31, 33);
        pen.shape(cone, tone);
        if (pen.inside) {
          c
            ..save()
            ..clipPath(cone);
          for (final (x, y, color) in [
            (42.0, 26.0, _white),
            (57.0, 24.0, _gold),
            (50.0, 15.0, light),
            (63.0, 31.0, _white),
            (50.0, 30.0, light),
          ]) {
            pen.dot(Offset(x, y), 2.8, color);
          }
          c.restore();
        }
        pen.dot(Offset(50 + f * 8, 6), 4.4, tone == _gold ? _red : _gold);
      case AvatarHat.flower:
        const at = Offset(74, 32);
        for (var i = 0; i < 6; i++) {
          pen.dot(at + Offset.fromDirection(i * math.pi / 3 + f * 3, 7), 5.4, light);
        }
        pen.dot(at, 4.8, tone == _gold ? _red : _gold);
      case AvatarHat.bow:
        c
          ..save()
          ..translate(68, 24)
          ..rotate(0.25 + f * 0.6);
        for (final side in [-1.0, 1.0]) {
          pen.shape(
            Path()
              ..moveTo(0, 0)
              ..cubicTo(5 * side, -11, 18 * side, -14, 17 * side, -4)
              ..quadraticBezierTo(15 * side, 0, 17 * side, 5)
              ..cubicTo(18 * side, 14, 5 * side, 10, 0, 0),
            tone,
          );
          if (pen.inside) pen.line(Offset(5 * side, 0), Offset(11 * side, -1.5), deep, 2);
        }
        pen.dot(Offset.zero, 4.6, light);
        c.restore();
    }
    c.restore();
  }

  void _headphones(_Pen pen) {
    pen.arc(const Rect.fromLTRB(15, 13, 85, 107), math.pi * 1.02, math.pi * 0.96, _ink, 5);
    _both((side) {
      final cup = Rect.fromCenter(center: _at(side, 16.5, 60), width: 14, height: 24);
      pen.shape(Path()..addRRect(RRect.fromRectAndRadius(cup, const Radius.circular(7))), _accent);
      if (pen.inside) {
        pen.line(
          cup.center + const Offset(-1.5, -5),
          cup.center + const Offset(-1.5, 3),
          _bright(_accent, 0.5),
          2.4,
        );
      }
    });
  }

  /// Flies past the edge of the widget and fades.
  void _throwConfetti(Canvas canvas, double t) {
    final out = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 14; i++) {
      final angle = i * math.pi / 7 + 0.2;
      final distance = 30 + (i.isEven ? 38 : 28) * out;
      final color = _confetti[i % _confetti.length].withValues(alpha: 1 - t * t);
      canvas
        ..save()
        ..translate(50 + math.cos(angle) * distance, 50 + math.sin(angle) * distance + 12 * t * t)
        ..rotate(angle + t * 5);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 2.6, _fill(color));
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 6.5, height: 3.4),
            const Radius.circular(1.2),
          ),
          _fill(color),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.avatar != avatar || old.act != act || old.idle != idle || old.joy != joy;
}

/// The small things an avatar does when nothing is going on.
enum AvatarAct { blink, sway, look, hop, wiggle, eyebrow }

/// Where everything is at one moment of a movement.
class _Pose {
  const _Pose({
    this.tilt = 0,
    this.hop = 0,
    this.stretch = 1,
    this.look = 0,
    this.blink = 0,
    this.flop = 0,
    this.brow = 0,
    this.hatLift = 0,
    this.confetti = 0,
    this.happy = false,
  });

  final double tilt;
  final double hop;
  final double stretch;

  /// Where the eyes look, -1 is left and 1 is right.
  final double look;

  /// 1 is closed eyes.
  final double blink;

  /// Movement of loose things: hair, earrings, a bobble.
  final double flop;

  /// How far the eyebrows are raised.
  final double brow;
  final double hatLift;
  final double confetti;
  final bool happy;

  static double _wave(double t, double turns) => math.sin(2 * math.pi * turns * t);

  /// Starts and ends at the resting pose, so movements can follow each other.
  static _Pose at(AvatarAct act, double idle, double joy) {
    if (joy > 0 && joy < 1) return _joy(joy);
    if (idle <= 0 || idle >= 1) return const _Pose();
    final t = idle;
    final fade = math.sin(math.pi * t);
    final closed = math.max(0.0, 1 - (t - 0.5).abs() / 0.06);
    return switch (act) {
      AvatarAct.blink => _Pose(
          blink: math.max(closed, math.max(0.0, 1 - (t - 0.68).abs() / 0.06)),
          flop: 0.12 * _wave(t, 1) * fade,
        ),
      AvatarAct.sway => _Pose(
          tilt: 0.11 * _wave(t, 1) * fade,
          flop: -0.3 * _wave(t, 1) * fade,
          blink: closed,
        ),
      AvatarAct.look => _Pose(look: _wave(t, 1), blink: closed),
      AvatarAct.hop => _Pose(
          hop: 6 * _wave(t, 1).abs() * fade,
          stretch: 1 + 0.05 * _wave(t, 2) * fade,
          flop: 0.2 * _wave(t, 2) * fade,
          blink: closed,
        ),
      AvatarAct.eyebrow => _Pose(brow: 4 * fade, tilt: 0.07 * fade, blink: closed),
      AvatarAct.wiggle => _Pose(flop: 0.34 * _wave(t, 3) * fade, blink: closed),
    };
  }

  /// Two jumps with a big laugh, the second one lower.
  static _Pose _joy(double t) {
    final jump = _wave(t, 1).abs() * (t < 0.5 ? 1 : 0.6);
    final fade = math.sin(math.pi * t);
    return _Pose(
      hop: 15 * jump,
      stretch: 0.94 + 0.12 * jump + 0.06 * (1 - fade),
      tilt: 0.1 * _wave(t, 2) * fade,
      flop: 0.4 * _wave(t, 3) * fade,
      brow: 3 * fade,
      hatLift: 5 * jump,
      confetti: t,
      happy: t > 0.04 && t < 0.92,
    );
  }
}

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double width) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Draws either the picture itself, or with [edge] everything fatter and in
/// that one colour: the paper around a sticker.
class _Pen {
  const _Pen(this.canvas, {this.edge});

  final Canvas canvas;
  final Color? edge;

  static const _width = 6.5;

  bool get inside => edge == null;

  void shape(Path path, Color color) {
    canvas.drawPath(path, _fill(edge ?? color));
    if (edge != null) canvas.drawPath(path, _stroke(edge!, _width));
  }

  void dot(Offset c, double r, Color color) =>
      canvas.drawCircle(c, edge == null ? r : r + _width / 2, _fill(edge ?? color));

  Paint _pencil(Color color, double width) =>
      edge == null ? _stroke(color, width) : _stroke(edge!, width + _width);

  void line(Offset a, Offset b, Color color, double width) =>
      canvas.drawLine(a, b, _pencil(color, width));

  void arc(Rect area, double from, double sweep, Color color, double width) =>
      canvas.drawArc(area, from, sweep, false, _pencil(color, width));

  /// A bend from the first to the last of three points.
  void curve(List<Offset> p, Color color, double width) => canvas.drawPath(
        Path()
          ..moveTo(p[0].dx, p[0].dy)
          ..quadraticBezierTo(p[1].dx, p[1].dy, p[2].dx, p[2].dy),
        _pencil(color, width),
      );
}
