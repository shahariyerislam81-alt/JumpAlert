import 'dart:math' as math;
import 'package:flutter/material.dart';

enum CharAccessory { none, cap, glasses, mask, hat, helmet, hood, headband, crown }

enum CharHair { short, spiky, ponytail }

enum CharPose { run, jump, slide }

class CharLook {
  final Color skin;
  final Color hair;
  final Color shirt;
  final Color pants;
  final Color accent;
  final CharHair hairStyle;
  final CharAccessory accessory;
  final bool armor;
  final bool cape;

  const CharLook({
    required this.skin,
    required this.hair,
    required this.shirt,
    required this.pants,
    required this.accent,
    this.hairStyle = CharHair.short,
    this.accessory = CharAccessory.none,
    this.armor = false,
    this.cape = false,
  });
}

const Color _ink = Color(0xFF1B1B2F);

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

void _limb(Canvas canvas, Offset a, Offset b, Color c, double w) {
  canvas.drawLine(a, b, _stroke(_ink, w + 3));
  canvas.drawLine(a, b, _stroke(c, w));
}

void _box(Canvas canvas, Rect r, Color c, double radius) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  canvas.drawRRect(rr, _fill(c));
  canvas.drawRRect(rr, _stroke(_ink, 2));
}

void _shape(Canvas canvas, Path path, Color c) {
  canvas.drawPath(path, _fill(c));
  canvas.drawPath(path, _stroke(_ink, 2));
}

/// Draws a runner. [feet] is the bottom centre, [height] is the standing size.
/// Use back: true in the game, because the camera is behind the runner.
void drawCharacter(
  Canvas canvas,
  CharLook look, {
  required Offset feet,
  required double height,
  double time = 0,
  CharPose pose = CharPose.run,
  bool back = false,
}) {
  canvas.save();
  canvas.translate(feet.dx, feet.dy);
  final k = height / 100;
  canvas.scale(k, k);

  final slide = pose == CharPose.slide;
  final jump = pose == CharPose.jump;
  if (slide) canvas.scale(1.1, 0.75);

  final swing = pose == CharPose.run ? math.sin(time * 14) : 0.0;
  final drop = slide ? 20.0 : 0.0;

  if (look.cape && !back) _cape(canvas, look, drop, swing);

  // legs
  for (final side in const [-1.0, 1.0]) {
    final lift = math.max(0.0, swing * side) * 12;
    final Offset foot;
    if (slide) {
      foot = Offset(side * 27, -4);
    } else if (jump) {
      foot = Offset(side * 17, -14);
    } else {
      foot = Offset(side * 10, -4 - lift);
    }
    _limb(canvas, Offset(side * 8, -28 + (slide ? 16 : 0)), foot, look.pants, 10);
    _box(canvas, Rect.fromCenter(center: foot, width: 15, height: 9), look.accent, 4);
  }

  canvas.translate(0, drop);

  // arms
  for (final side in const [-1.0, 1.0]) {
    final Offset hand;
    if (jump) {
      hand = Offset(side * 31, -66);
    } else if (slide) {
      hand = Offset(side * 32, -34);
    } else {
      hand = Offset(side * 25, -34 + swing * side * 11);
    }
    _limb(canvas, Offset(side * 15, -47), hand, look.shirt, 8);
    canvas.drawCircle(hand, 5, _fill(look.skin));
    canvas.drawCircle(hand, 5, _stroke(_ink, 1.5));
  }

  // body
  _box(canvas, const Rect.fromLTRB(-17, -54, 17, -24), look.shirt, 10);
  _box(canvas, const Rect.fromLTRB(-17, -32, 17, -26), look.accent, 2);
  if (look.armor) {
    _box(canvas, const Rect.fromLTRB(-12, -50, 12, -35), look.accent, 5);
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(Offset(side * 17, -49), 8, _fill(look.accent));
      canvas.drawCircle(Offset(side * 17, -49), 8, _stroke(_ink, 2));
    }
  }
  if (look.cape && back) _cape(canvas, look, 0, swing);

  _head(canvas, look, back, swing);
  canvas.restore();
}

void _cape(Canvas canvas, CharLook look, double drop, double swing) {
  final path = Path()
    ..moveTo(-13, -52 + drop)
    ..lineTo(13, -52 + drop)
    ..lineTo(26 + swing * 3, -12)
    ..quadraticBezierTo(0, -20, -26 + swing * 3, -12)
    ..close();
  _shape(canvas, path, look.accent);
}

void _head(Canvas canvas, CharLook look, bool back, double swing) {
  const c = Offset(0, -72);
  const r = 22.0;
  final a = look.accessory;
  final head = Rect.fromCircle(center: c, radius: r);

  if (a == CharAccessory.hood) {
    canvas.drawCircle(c, r + 5, _fill(look.shirt));
    canvas.drawCircle(c, r + 5, _stroke(_ink, 2));
  }
  if (look.hairStyle == CharHair.ponytail && !back) _tail(canvas, look, swing);

  final covered = back && a != CharAccessory.hood;
  canvas.drawCircle(c, r, _fill(covered ? look.hair : look.skin));
  if (back && a == CharAccessory.hood) canvas.drawCircle(c, r, _fill(look.shirt));
  canvas.drawCircle(c, r, _stroke(_ink, 2));

  if (!back) {
    canvas.drawArc(head, math.pi, math.pi, false, _fill(look.hair));
    for (final side in const [-1.0, 1.0]) {
      final eye = Offset(side * 8, -69);
      canvas.drawOval(
          Rect.fromCenter(center: eye, width: 8, height: 10), _fill(Colors.white));
      canvas.drawCircle(eye, 2.8, _fill(_ink));
      canvas.drawCircle(Offset(side * 14, -61), 3, _fill(const Color(0x55FF5277)));
    }
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, -62), width: 10, height: 7),
        0.2, math.pi - 0.4, false, _stroke(_ink, 1.8));
  }

  if (look.hairStyle == CharHair.spiky) {
    final path = Path()..moveTo(-19, -83);
    for (int i = 0; i < 4; i++) {
      path.lineTo(-14.0 + i * 10, -103);
      path.lineTo(-9.0 + i * 9.5, -90);
    }
    path
      ..lineTo(19, -83)
      ..quadraticBezierTo(0, -92, -19, -83)
      ..close();
    _shape(canvas, path, look.hair);
  }
  if (look.hairStyle == CharHair.ponytail && back) _tail(canvas, look, swing);

  switch (a) {
    case CharAccessory.none:
    case CharAccessory.hood:
      break;
    case CharAccessory.cap:
      canvas.drawArc(head.inflate(2), math.pi, math.pi, true, _fill(look.accent));
      _box(canvas, Rect.fromLTRB(back ? -10 : -4, -77, back ? 10 : 31, -71),
          look.accent, 3);
      break;
    case CharAccessory.glasses:
      if (!back) {
        canvas.drawCircle(const Offset(-8, -69), 7, _stroke(look.accent, 2.5));
        canvas.drawCircle(const Offset(8, -69), 7, _stroke(look.accent, 2.5));
        canvas.drawLine(
            const Offset(-1, -69), const Offset(1, -69), _stroke(look.accent, 2.5));
      } else {
        canvas.drawLine(
            const Offset(-22, -70), const Offset(22, -70), _stroke(look.accent, 4));
      }
      break;
    case CharAccessory.mask:
      if (!back) {
        _box(canvas, const Rect.fromLTRB(-19, -64, 19, -52), look.shirt, 6);
      }
      _band(canvas, look, back, swing);
      break;
    case CharAccessory.headband:
      _band(canvas, look, back, swing);
      break;
    case CharAccessory.hat:
      _box(canvas, const Rect.fromLTRB(-30, -87, 30, -80), look.accent, 4);
      _box(canvas, const Rect.fromLTRB(-16, -102, 16, -85), look.accent, 7);
      break;
    case CharAccessory.helmet:
      canvas.drawArc(head.inflate(3), math.pi, math.pi, true, _fill(look.accent));
      canvas.drawArc(head.inflate(3), math.pi, math.pi, true, _stroke(_ink, 2));
      _box(canvas, const Rect.fromLTRB(-4, -106, 4, -92), look.shirt, 3);
      if (back) {
        _box(canvas, const Rect.fromLTRB(-23, -74, 23, -60), look.accent, 5);
      }
      break;
    case CharAccessory.crown:
      final path = Path()
        ..moveTo(-17, -86)
        ..lineTo(-19, -106)
        ..lineTo(-8, -96)
        ..lineTo(0, -110)
        ..lineTo(8, -96)
        ..lineTo(19, -106)
        ..lineTo(17, -86)
        ..close();
      _shape(canvas, path, const Color(0xFFFFD600));
      canvas.drawCircle(const Offset(0, -93), 3, _fill(const Color(0xFFE53935)));
      break;
  }
}

void _tail(Canvas canvas, CharLook look, double swing) {
  final path = Path()
    ..moveTo(10, -88)
    ..quadraticBezierTo(38 + swing * 4, -86, 29 + swing * 6, -54)
    ..quadraticBezierTo(20, -74, 8, -78)
    ..close();
  _shape(canvas, path, look.hair);
}

void _band(Canvas canvas, CharLook look, bool back, double swing) {
  _box(canvas, const Rect.fromLTRB(-22, -83, 22, -76), look.accent, 3);
  final x = back ? 0.0 : -21.0;
  _limb(canvas, Offset(x, -79), Offset(x - 9, -66 + swing * 4), look.accent, 3);
  _limb(canvas, Offset(x, -79), Offset(x - 14, -74 - swing * 4), look.accent, 3);
}

/// Front view of a character for the store list.
class CharPreviewPainter extends CustomPainter {
  final CharLook look;
  const CharPreviewPainter(this.look);

  @override
  void paint(Canvas canvas, Size size) {
    drawCharacter(
      canvas,
      look,
      feet: Offset(size.width / 2, size.height * 0.96),
      height: size.height * 0.84,
      pose: CharPose.run,
    );
  }

  @override
  bool shouldRepaint(covariant CharPreviewPainter old) => old.look != look;
}
