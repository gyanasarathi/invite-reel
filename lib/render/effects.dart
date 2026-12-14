import 'dart:math' as math;
import 'dart:ui';

import '../models.dart';
import 'util.dart';

/// Draws animated particle effects. Positions are pure functions of time,
/// so a frame looks the same in the live preview and in the exported video.
class EffectPainter {
  static void paintBackground(Canvas c, Effect e, double t, InvitePalette p) {
    switch (e) {
      case Effect.bokeh:
        _bokeh(c, t, p);
      case Effect.stars:
        _stars(c, t, p);
      case Effect.balloons:
        _balloons(c, t, p);
      default:
        break;
    }
  }

  static void paintForeground(Canvas c, Effect e, double t, InvitePalette p) {
    switch (e) {
      case Effect.petals:
        _petals(c, t, p);
      case Effect.confetti:
        _confetti(c, t, p);
      case Effect.sparkles:
        _sparkles(c, t, p);
      case Effect.diyas:
        _diyas(c, t, p);
      case Effect.hearts:
        _hearts(c, t, p);
      default:
        break;
    }
  }

  static Color _col(InvitePalette p, int i) {
    final cs = p.effectColors.isEmpty ? [p.accent] : p.effectColors;
    return cs[i % cs.length];
  }

  static void _petals(Canvas c, double t, InvitePalette p) {
    final paint = Paint();
    for (var i = 0; i < 26; i++) {
      final speed = 70 + rnd(i, 1) * 90;
      final y = (rnd(i, 2) * (kH + 200) + speed * t) % (kH + 200) - 100;
      final x = rnd(i, 3) * kW + math.sin(t * (0.8 + rnd(i, 4)) + i) * 40;
      final s = 14 + rnd(i, 5) * 16;
      c.save();
      c.translate(x, y);
      c.rotate(t * (rnd(i, 6) - 0.5) * 3 + i);
      paint.color = _col(p, i).withValues(alpha: 0.85);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 1.6, height: s), paint);
      paint.color = const Color(0x22000000);
      c.drawOval(Rect.fromCenter(center: Offset(s * 0.2, 0), width: s * 0.6, height: s * 0.35), paint);
      c.restore();
    }
  }

  static void _confetti(Canvas c, double t, InvitePalette p) {
    final paint = Paint();
    for (var i = 0; i < 60; i++) {
      final speed = 120 + rnd(i, 1) * 160;
      final y = (rnd(i, 2) * (kH + 100) + speed * t) % (kH + 100) - 50;
      final x = rnd(i, 3) * kW + math.sin(t * 2 + i) * 25;
      final w = 10 + rnd(i, 4) * 10;
      c.save();
      c.translate(x, y);
      c.rotate(t * (rnd(i, 5) * 4 - 2) + i);
      c.scale(math.cos(t * (3 + rnd(i, 6) * 4) + i), 1);
      paint.color = _col(p, i);
      if (i % 3 == 0) {
        c.drawCircle(Offset.zero, w * 0.5, paint);
      } else {
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: w, height: w * 1.8), paint);
      }
      c.restore();
    }
  }

  static Path _star4(double r) {
    final path = Path();
    for (var k = 0; k < 8; k++) {
      final a = k * math.pi / 4 - math.pi / 2;
      final rr = k.isEven ? r : r * 0.22;
      final pt = Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    return path..close();
  }

  static void _sparkles(Canvas c, double t, InvitePalette p) {
    final paint = Paint();
    for (var i = 0; i < 28; i++) {
      final tw = math.sin(t * (1.5 + rnd(i, 1) * 2.5) + rnd(i, 2) * 6.28);
      if (tw <= 0) continue;
      final a = math.pow(tw, 3).toDouble();
      final x = rnd(i, 3) * kW;
      final y = rnd(i, 4) * kH;
      final r = (10 + rnd(i, 5) * 18) * (0.6 + 0.4 * a);
      c.save();
      c.translate(x, y);
      c.rotate(t * 0.5);
      paint.color = _col(p, i).withValues(alpha: a);
      c.drawPath(_star4(r), paint);
      c.restore();
    }
  }

  static void _stars(Canvas c, double t, InvitePalette p) {
    final paint = Paint();
    for (var i = 0; i < 70; i++) {
      final a = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * (1 + rnd(i, 1) * 3) + i));
      paint.color = const Color(0xFFFFFFFF).withValues(alpha: a * 0.9);
      c.drawCircle(Offset(rnd(i, 2) * kW, rnd(i, 3) * kH * 0.75), 1.5 + rnd(i, 4) * 3, paint);
    }
    for (var i = 0; i < 6; i++) {
      final a = 0.5 + 0.5 * math.sin(t * 2 + i * 1.7);
      c.save();
      c.translate(120 + rnd(i, 7) * 760, 120 + rnd(i, 8) * 1300);
      paint.color = _col(p, 0).withValues(alpha: a);
      c.drawPath(_star4(22 + 10 * a), paint);
      c.restore();
    }
    // Crescent moon.
    final moon = Offset(800, 230 + math.sin(t * 0.6) * 10);
    c.drawCircle(
        moon,
        170,
        Paint()
          ..shader = Gradient.radial(moon, 170, [_col(p, 0).withValues(alpha: 0.35), _col(p, 0).withValues(alpha: 0)]));
    paint.color = _col(p, 0);
    final path = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moon, radius: 80)),
      Path()..addOval(Rect.fromCircle(center: moon + const Offset(-38, -24), radius: 72)),
    );
    c.drawPath(path, paint);
  }

  static void _bokeh(Canvas c, double t, InvitePalette p) {
    for (var i = 0; i < 18; i++) {
      final r = 50 + rnd(i, 1) * 110;
      final x = (rnd(i, 2) * kW + math.sin(t * 0.3 + i) * 60);
      final y = ((rnd(i, 3) * kH - t * (12 + rnd(i, 4) * 25)) % kH + kH) % kH;
      final a = 0.10 + 0.14 * (0.5 + 0.5 * math.sin(t + i));
      final col = _col(p, i);
      final paint = Paint()
        ..shader = Gradient.radial(Offset(x, y), r, [
          col.withValues(alpha: a),
          col.withValues(alpha: a * 0.6),
          col.withValues(alpha: 0),
        ], [0, 0.7, 1]);
      c.drawCircle(Offset(x, y), r, paint);
    }
  }

  static Path _heart(double s) {
    return Path()
      ..moveTo(0, s * 0.35)
      ..cubicTo(-s * 1.1, -s * 0.35, -s * 0.45, -s * 1.05, 0, -s * 0.45)
      ..cubicTo(s * 0.45, -s * 1.05, s * 1.1, -s * 0.35, 0, s * 0.35)
      ..close();
  }

  static void _hearts(Canvas c, double t, InvitePalette p) {
    final paint = Paint();
    for (var i = 0; i < 12; i++) {
      final speed = 50 + rnd(i, 1) * 60;
      final y = kH + 80 - ((rnd(i, 2) * (kH + 160) + speed * t) % (kH + 160));
      final x = rnd(i, 3) * kW + math.sin(t * 1.2 + i) * 35;
      final s = 16 + rnd(i, 4) * 20;
      paint.color = _col(p, i).withValues(alpha: 0.55);
      c.save();
      c.translate(x, y);
      c.rotate(math.sin(t + i) * 0.3);
      c.drawPath(_heart(s), paint);
      c.restore();
    }
  }

  static void _balloons(Canvas c, double t, InvitePalette p) {
    final paint = Paint();
    final string = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x88FFFFFF);
    for (var i = 0; i < 9; i++) {
      final speed = 60 + rnd(i, 1) * 50;
      final y = kH + 150 - ((rnd(i, 2) * (kH + 400) + speed * t) % (kH + 400));
      final x = 60 + rnd(i, 3) * (kW - 120) + math.sin(t * 0.9 + i) * 30;
      final r = 45 + rnd(i, 4) * 25;
      final col = _col(p, i);
      paint.color = col.withValues(alpha: 0.9);
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 1.7, height: r * 2.1), paint);
      paint.color = const Color(0x55FFFFFF);
      c.drawOval(Rect.fromCenter(center: Offset(x - r * 0.35, y - r * 0.45), width: r * 0.35, height: r * 0.6), paint);
      paint.color = col;
      final knot = Path()
        ..moveTo(x, y + r * 1.05)
        ..lineTo(x - 8, y + r * 1.05 + 12)
        ..lineTo(x + 8, y + r * 1.05 + 12)
        ..close();
      c.drawPath(knot, paint);
      final s = Path()..moveTo(x, y + r * 1.05 + 12);
      for (var k = 1; k <= 4; k++) {
        s.lineTo(x + math.sin(t * 3 + i + k) * 10, y + r * 1.05 + 12 + k * 40);
      }
      c.drawPath(s, string);
    }
  }

  static void _diyas(Canvas c, double t, InvitePalette p) {
    const n = 5;
    for (var i = 0; i < n; i++) {
      final x = kW * (i + 0.5) / n;
      final y = kH - 95.0;
      final flick = 1 + 0.12 * math.sin(t * 13 + i * 2) + 0.08 * math.sin(t * 21 + i);
      // Glow.
      c.drawCircle(
        Offset(x, y - 40),
        95,
        Paint()
          ..shader = Gradient.radial(Offset(x, y - 40), 95, [
            const Color(0xFFFFB703).withValues(alpha: 0.45 * flick.clamp(0, 1.2) / 1.2),
            const Color(0x00FFB703),
          ]),
      );
      // Bowl.
      final bowl = Path()
        ..moveTo(x - 60, y - 10)
        ..quadraticBezierTo(x - 55, y + 40, x, y + 42)
        ..quadraticBezierTo(x + 55, y + 40, x + 60, y - 10)
        ..quadraticBezierTo(x, y + 6, x - 60, y - 10)
        ..close();
      c.drawPath(bowl, Paint()..color = const Color(0xFFB5541B));
      c.drawPath(
        bowl,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFC94D),
      );
      for (var k = -2; k <= 2; k++) {
        c.drawCircle(Offset(x + k * 18, y + 18), 4, Paint()..color = const Color(0xFFFFE08A));
      }
      // Flame.
      c.save();
      c.translate(x + math.sin(t * 7 + i) * 2, y - 8);
      c.scale(1, flick);
      final flame = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-18, -22, 0, -62)
        ..quadraticBezierTo(18, -22, 0, 0)
        ..close();
      c.drawPath(flame, Paint()..color = const Color(0xFFFF8C00));
      c.scale(0.55, 0.6);
      c.drawPath(flame, Paint()..color = const Color(0xFFFFF3B0));
      c.restore();
    }
  }
}
