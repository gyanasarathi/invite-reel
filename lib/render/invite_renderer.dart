import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import '../models.dart';
import 'effects.dart';
import 'util.dart';

/// Scene boundaries in seconds.
class Timeline {
  static const s1 = (0.0, 4.0);
  static const s2 = (4.0, 8.5);
  static const s3 = (8.5, 12.4);
  static const s4 = (12.4, kDuration);
}

class _Block {
  _Block(this.tp, {this.gap = 24, this.delay = 0, this.pop = false});
  final TextPainter tp;
  final double gap;
  final double delay;
  final bool pop;
}

/// Draws one frame of an invite at time [t] (seconds).
///
/// The same code runs for the live preview (CustomPainter) and for export
/// (PictureRecorder -> image -> video), so what users see is what they get.
class InviteRenderer {
  InviteRenderer(this.input);

  final RenderInput input;
  final Map<String, TextPainter> _textCache = {};
  ui.Picture? _mandala;

  InviteTemplate get tpl => input.template;
  InvitePalette get pal => tpl.palette;
  InviteData get d => input.data;

  void dispose() {
    _mandala?.dispose();
    _textCache.clear();
  }

  /// Paints a frame into a canvas of [size] pixels.
  void paint(Canvas c, Size size, double t) {
    c.save();
    c.scale(size.width / kW, size.height / kH);
    c.clipRect(const Rect.fromLTWH(0, 0, kW, kH));
    _background(c, t);
    for (final e in tpl.effects) {
      EffectPainter.paintBackground(c, e, t, pal);
    }
    _ornament(c, t);

    _scene(c, t, Timeline.s1, _scene1);
    _scene(c, t, Timeline.s2, _scene2);
    _scene(c, t, Timeline.s3, _scene3);
    _scene(c, t, Timeline.s4, _scene4, last: true);

    for (final e in tpl.effects) {
      EffectPainter.paintForeground(c, e, t, pal);
    }
    if (input.watermark) _watermark(c);
    c.restore();
  }

  // ---------------------------------------------------------------- text

  TextPainter _text(String text, String font, double size, Color color,
      {double maxWidth = 860, double spacing = 0, double height = 1.15, FontWeight? weight}) {
    final key = '$text|$font|$size|${color.toARGB32()}|$maxWidth|$spacing|$weight';
    final cached = _textCache[key];
    if (cached != null) return cached;
    if (_textCache.length > 120) _textCache.clear();
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: font,
          fontSize: size,
          color: color,
          letterSpacing: spacing,
          height: height,
          fontWeight: weight,
          shadows: const [Shadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    _textCache[key] = tp;
    return tp;
  }

  bool get _scriptTitle => tpl.titleFont == 'GreatVibes';

  /// Lays out [blocks] centred around [centerY] with staggered entrances.
  void _stack(Canvas c, double localT, List<_Block> blocks, double centerY) {
    var total = 0.0;
    for (var i = 0; i < blocks.length; i++) {
      total += blocks[i].tp.height + (i < blocks.length - 1 ? blocks[i].gap : 0);
    }
    var y = centerY - total / 2;
    for (final b in blocks) {
      final p = b.pop ? easeOutBack(prog(localT, b.delay, 0.9)) : easeOutCubic(prog(localT, b.delay, 0.7));
      final a = clamp01(prog(localT, b.delay, 0.5));
      if (a > 0) {
        final h = b.tp.height;
        c.saveLayer(Rect.fromLTWH(0, y - 60, kW, h + 120), Paint()..color = Color.fromRGBO(0, 0, 0, a));
        c.translate(kW / 2, y + h / 2 + (1 - p) * 40);
        final s = b.pop ? 0.7 + 0.3 * p : 1.0;
        c.scale(s, s);
        b.tp.paint(c, Offset(-b.tp.width / 2, -h / 2));
        c.restore();
      }
      y += b.tp.height + b.gap;
    }
  }

  // ------------------------------------------------------------- scenes

  void _scene(Canvas c, double t, (double, double) span, void Function(Canvas, double) draw,
      {bool last = false}) {
    final a = sceneAlpha(t, span.$1, span.$2, last: last, fadeIn: span.$1 == 0 ? 0.01 : 0.45, fadeOut: 0.4);
    if (a <= 0) return;
    c.saveLayer(const Rect.fromLTWH(0, 0, kW, kH), Paint()..color = Color.fromRGBO(0, 0, 0, a));
    draw(c, t - span.$1);
    c.restore();
  }

  void _scene1(Canvas c, double lt) {
    final blocks = <_Block>[
      if (d.headline.trim().isNotEmpty)
        _Block(_text(d.headline.toUpperCase(), tpl.headingFont, 64, pal.accent, spacing: 5, weight: FontWeight.w700),
            gap: 70, delay: 0.0),
      _Block(_text(d.title, tpl.titleFont, _scriptTitle ? 150 : 110, pal.text, height: 1.1),
          gap: 50, delay: 0.35, pop: true),
      if (d.subtitle.trim().isNotEmpty)
        _Block(_text(d.subtitle, tpl.bodyFont, 42, pal.muted, maxWidth: 780, height: 1.35), delay: 0.8),
    ];
    _stack(c, lt, blocks, kH * 0.47);
    // Divider between headline and title.
    _divider(c, kH * 0.47 - _dividerOffset(blocks), prog(lt, 0.2, 0.9));
  }

  double _dividerOffset(List<_Block> blocks) {
    if (blocks.length < 2 || d.headline.trim().isEmpty) return 99999;
    var total = 0.0;
    for (var i = 0; i < blocks.length; i++) {
      total += blocks[i].tp.height + (i < blocks.length - 1 ? blocks[i].gap : 0);
    }
    final headlineBottom = -total / 2 + blocks[0].tp.height;
    return -(headlineBottom + blocks[0].gap / 2);
  }

  void _divider(Canvas c, double y, double p) {
    if (y < 0 || y > kH || p <= 0) return;
    final w = 260 * easeOutCubic(p);
    final paint = Paint()
      ..color = pal.accent
      ..strokeWidth = 3;
    c.drawLine(Offset(kW / 2 - w, y), Offset(kW / 2 - 22, y), paint);
    c.drawLine(Offset(kW / 2 + 22, y), Offset(kW / 2 + w, y), paint);
    c.save();
    c.translate(kW / 2, y);
    c.rotate(math.pi / 4);
    c.drawRect(const Rect.fromLTWH(-9, -9, 18, 18), paint);
    c.restore();
  }

  void _scene2(Canvas c, double lt) {
    const center = Offset(kW / 2, kH * 0.40);
    final appear = easeOutCubic(prog(lt, 0, 0.9));
    final photos = input.photos;
    final frame = _framePath(center, tpl.photoFrame);

    c.save();
    c.translate(center.dx, center.dy);
    final s = 0.85 + 0.15 * appear;
    c.scale(s, s);
    c.translate(-center.dx, -center.dy);

    // Glow behind the frame.
    c.drawPath(
      frame.shift(const Offset(0, 10)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );

    c.save();
    c.clipPath(frame);
    final bounds = frame.getBounds();
    if (photos.isEmpty) {
      _monogram(c, bounds, lt);
    } else {
      final per = 4.8 / photos.length;
      for (var i = 0; i < photos.length; i++) {
        final start = i * per;
        final a = i == 0 ? 1.0 : clamp01((lt - start) / 0.5);
        if (lt < start) break;
        final kb = 1.04 + 0.10 * clamp01((lt - start) / (per + 0.5));
        _drawCover(c, photos[i], bounds, kb, a, i);
      }
    }
    c.restore();

    c.drawPath(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = pal.accent,
    );
    c.drawPath(
      _framePath(center, tpl.photoFrame, inflate: 22),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = pal.accent.withValues(alpha: 0.7),
    );
    c.restore();

    final blocks = <_Block>[
      _Block(_text('SAVE THE DATE', tpl.headingFont, 46, pal.accent, spacing: 6, weight: FontWeight.w700),
          gap: 18, delay: 0.5),
      _Block(_text(d.dateText, tpl.bodyFont, 52, pal.text, weight: FontWeight.w600), delay: 0.8),
    ];
    _stack(c, lt, blocks, kH * 0.77);
  }

  Path _framePath(Offset center, PhotoFrame f, {double inflate = 0}) {
    switch (f) {
      case PhotoFrame.circle:
        return Path()..addOval(Rect.fromCircle(center: center, radius: 300 + inflate));
      case PhotoFrame.roundedRect:
        return Path()
          ..addRRect(RRect.fromRectAndRadius(
              Rect.fromCenter(center: center, width: 600 + inflate * 2, height: 720 + inflate * 2),
              Radius.circular(40 + inflate)));
      case PhotoFrame.arch:
        final w = 580 + inflate * 2;
        final h = 760 + inflate * 2;
        final r = Rect.fromCenter(center: center, width: w, height: h);
        return Path()
          ..moveTo(r.left, r.bottom)
          ..lineTo(r.left, r.top + w / 2)
          ..arcToPoint(Offset(r.right, r.top + w / 2), radius: Radius.circular(w / 2))
          ..lineTo(r.right, r.bottom)
          ..close();
    }
  }

  void _drawCover(Canvas c, ui.Image img, Rect dst, double zoom, double alpha, int i) {
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    final scale = math.max(dst.width / iw, dst.height / ih) * zoom;
    final w = iw * scale, h = ih * scale;
    // Slow pan direction alternates per photo.
    final pan = (zoom - 1.04) / 0.10;
    final dx = (i.isEven ? -1 : 1) * (w - dst.width) * 0.3 * pan;
    final rect = Rect.fromCenter(center: dst.center + Offset(dx, 0), width: w, height: h);
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, iw, ih),
      rect,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, alpha),
    );
  }

  void _monogram(Canvas c, Rect r, double lt) {
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter,
            [pal.background.first, pal.background.last.withValues(alpha: 0.9)]),
    );
    c.save();
    c.translate(r.center.dx, r.center.dy);
    c.rotate(lt * 0.15);
    c.translate(-r.center.dx, -r.center.dy);
    _drawMandala(c, r.center, 0.75, pal.accent.withValues(alpha: 0.35));
    c.restore();
    final tp = _text(_initials(d.title), tpl.titleFont, 150, pal.accent, maxWidth: 2000);
    final fit = math.min(1.0, (r.width - 90) / tp.width);
    c.save();
    c.translate(r.center.dx, r.center.dy);
    c.scale(fit, fit);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }

  static String _initials(String title) {
    final parts = title.split(RegExp(r'\s*(?:&|and|weds|\+)\s*', caseSensitive: false));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0].trim().characters.first} & ${parts[1].trim().characters.first}';
    }
    final t = title.trim();
    return t.isEmpty ? '♥' : t.characters.first;
  }

  void _scene3(Canvas c, double lt) {
    final blocks = <_Block>[
      _Block(_text('WHEN', tpl.headingFont, 40, pal.accent, spacing: 6, weight: FontWeight.w700), gap: 14, delay: 0.1),
      _Block(_text(d.dateText, tpl.bodyFont, 50, pal.text, weight: FontWeight.w600), gap: 8, delay: 0.3),
      if (d.timeText.trim().isNotEmpty)
        _Block(_text(d.timeText, tpl.bodyFont, 42, pal.muted), gap: 90, delay: 0.5),
      _Block(_text('WHERE', tpl.headingFont, 40, pal.accent, spacing: 6, weight: FontWeight.w700),
          gap: 14, delay: 1.0),
      _Block(_text(d.venue, tpl.bodyFont, 50, pal.text, weight: FontWeight.w600), gap: 8, delay: 1.2),
      if (d.address.trim().isNotEmpty) _Block(_text(d.address, tpl.bodyFont, 42, pal.muted), delay: 1.4),
    ];
    _stack(c, lt, blocks, kH * 0.48);
  }

  void _scene4(Canvas c, double lt) {
    final blocks = <_Block>[
      _Block(
          _text(d.closing, _scriptTitle ? tpl.titleFont : tpl.headingFont, _scriptTitle ? 100 : 72, pal.text,
              height: 1.2),
          gap: 80,
          delay: 0.1,
          pop: true),
      if (d.hosts.trim().isNotEmpty) _Block(_text(d.hosts, tpl.bodyFont, 46, pal.accent, weight: FontWeight.w600), gap: 20, delay: 0.7),
      if (d.contact.trim().isNotEmpty) _Block(_text(d.contact, tpl.bodyFont, 40, pal.muted), delay: 0.9),
    ];
    _stack(c, lt, blocks, kH * 0.48);
  }

  // --------------------------------------------------------- background

  void _background(Canvas c, double t) {
    final colors = pal.background;
    c.drawRect(
      const Rect.fromLTWH(0, 0, kW, kH),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(kW * 0.3, kH),
          colors,
          List.generate(colors.length, (i) => i / (colors.length - 1)),
        ),
    );
    // Soft vignette-like light that drifts slowly.
    final light = Offset(kW / 2 + math.sin(t * 0.4) * 120, kH * 0.35);
    c.drawCircle(
      light,
      700,
      Paint()
        ..shader = ui.Gradient.radial(light, 700, [const Color(0x22FFFFFF), const Color(0x00FFFFFF)]),
    );
    if (tpl.mandala) {
      c.save();
      c.translate(kW / 2, kH * 0.47);
      c.rotate(t * 0.08);
      c.translate(-kW / 2, -kH * 0.47);
      _mandala ??= _recordMandala();
      c.drawPicture(_mandala!);
      c.restore();
    }
  }

  ui.Picture _recordMandala() {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    _drawMandala(c, const Offset(kW / 2, kH * 0.47), 1.6, pal.accent.withValues(alpha: 0.12));
    return rec.endRecording();
  }

  void _drawMandala(Canvas c, Offset o, double scale, Color color) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = color;
    final fill = Paint()..color = color;
    const rings = [(90.0, 8, 40.0), (160.0, 12, 55.0), (240.0, 16, 65.0), (330.0, 24, 60.0)];
    for (final (r0, n, len) in rings) {
      final r = r0 * scale, l = len * scale;
      c.drawCircle(o, r, stroke);
      for (var k = 0; k < n; k++) {
        final a = 2 * math.pi * k / n;
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(a);
        final petal = Path()
          ..moveTo(r, 0)
          ..quadraticBezierTo(r + l * 0.5, -l * 0.45, r + l, 0)
          ..quadraticBezierTo(r + l * 0.5, l * 0.45, r, 0)
          ..close();
        c.drawPath(petal, stroke);
        c.drawCircle(Offset(r + l + 10 * scale, 0), 5 * scale, fill);
        c.restore();
      }
    }
  }

  // ----------------------------------------------------------- ornaments

  void _ornament(Canvas c, double t) {
    switch (tpl.ornament) {
      case Ornament.goldBorder:
        _goldBorder(c);
      case Ornament.floralCorners:
        _floralCorners(c, t);
      case Ornament.toran:
        _toran(c, t);
      case Ornament.none:
        break;
    }
  }

  void _goldBorder(Canvas c) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..color = pal.accent
      ..strokeWidth = 4;
    c.drawRect(const Rect.fromLTWH(36, 36, kW - 72, kH - 72), p);
    p.strokeWidth = 2;
    c.drawRect(const Rect.fromLTWH(52, 52, kW - 104, kH - 104), p);
    for (final (x, y, sx, sy) in [(52.0, 52.0, 1.0, 1.0), (kW - 52, 52.0, -1.0, 1.0), (52.0, kH - 52, 1.0, -1.0), (kW - 52, kH - 52, -1.0, -1.0)]) {
      c.save();
      c.translate(x, y);
      c.scale(sx, sy);
      final curl = Path()
        ..moveTo(0, 110)
        ..quadraticBezierTo(0, 0, 110, 0)
        ..moveTo(20, 80)
        ..quadraticBezierTo(22, 22, 80, 20);
      c.drawPath(curl, p..strokeWidth = 3);
      c.drawCircle(const Offset(34, 34), 9, Paint()..color = pal.accent);
      c.restore();
    }
  }

  void _flower(Canvas c, Offset o, double r, Color petal, Color center, double rot) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(rot);
    final p = Paint()..color = petal;
    for (var k = 0; k < 6; k++) {
      final a = k * math.pi / 3;
      c.drawOval(
          Rect.fromCenter(center: Offset(math.cos(a) * r * 0.55, math.sin(a) * r * 0.55), width: r * 0.9, height: r * 0.62)
              .shift(Offset.zero),
          p);
    }
    c.drawCircle(Offset.zero, r * 0.28, Paint()..color = center);
    c.restore();
  }

  void _floralCorners(Canvas c, double t) {
    final leaf = Paint()..color = const Color(0xFF8DB596);
    for (final (o, flip) in [(const Offset(0, 0), 1.0), (const Offset(kW, kH), -1.0)]) {
      c.save();
      c.translate(o.dx, o.dy);
      c.scale(flip, flip);
      c.rotate(math.sin(t * 0.8) * 0.015);
      for (var k = 0; k < 5; k++) {
        c.save();
        c.translate(40.0 + k * 40, 160.0 - k * 25);
        c.rotate(-0.6 + k * 0.3);
        c.drawOval(const Rect.fromLTWH(0, -14, 90, 28), leaf);
        c.restore();
      }
      _flower(c, const Offset(70, 70), 110, const Color(0xFFF4A3B5), const Color(0xFFFFE08A), t * 0.1);
      _flower(c, const Offset(200, 40), 70, const Color(0xFFFFC2D1), const Color(0xFFFFE08A), -t * 0.12);
      _flower(c, const Offset(40, 210), 64, const Color(0xFFE5989B), const Color(0xFFFFE08A), t * 0.15);
      c.restore();
    }
  }

  void _toran(Canvas c, double t) {
    final string = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFF7A3E00);
    final swing = math.sin(t * 1.3) * 6;
    final path = Path()
      ..moveTo(-20, 40)
      ..quadraticBezierTo(kW / 2, 120 + swing, kW + 20, 40);
    c.drawPath(path, string);
    final metric = path.computeMetrics().first;
    const n = 15;
    for (var i = 0; i <= n; i++) {
      final pos = metric.getTangentForOffset(metric.length * i / n)!.position;
      if (i.isOdd) {
        // Mango leaf.
        c.save();
        c.translate(pos.dx, pos.dy);
        c.rotate(math.sin(t * 2 + i) * 0.08);
        final leaf = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-22, 45, 0, 95)
          ..quadraticBezierTo(22, 45, 0, 0)
          ..close();
        c.drawPath(leaf, Paint()..color = const Color(0xFF2D6A4F));
        c.drawLine(const Offset(0, 5), const Offset(0, 88), Paint()..color = const Color(0xFF95D5B2)..strokeWidth = 2);
        c.restore();
      } else {
        // Marigold.
        for (var k = 0; k < 3; k++) {
          final o = pos + Offset(math.sin(t * 2 + i) * 3, 22.0 + k * 34);
          c.drawCircle(o, 19, Paint()..color = k.isEven ? const Color(0xFFFF8C00) : const Color(0xFFFFB703));
          c.drawCircle(o, 19, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0x55A03000));
        }
      }
    }
  }

  void _watermark(Canvas c) {
    final tp = _text('Made with InviteReel', 'Poppins', 26, pal.text.withValues(alpha: 0.7), spacing: 1);
    final y = tpl.effects.contains(Effect.diyas) ? kH - 215 : kH - 92;
    final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(kW / 2, y + tp.height / 2), width: tp.width + 40, height: tp.height + 14),
        const Radius.circular(30));
    c.drawRRect(r, Paint()..color = const Color(0x33000000));
    tp.paint(c, Offset(kW / 2 - tp.width / 2, y));
  }
}
