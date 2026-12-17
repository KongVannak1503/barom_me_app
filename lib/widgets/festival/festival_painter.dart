import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'festival_looks.dart';

/// Draws a festival over the whole screen: its particles (snow, confetti,
/// petals, lights, fireworks…) and the decoration hanging from the top bar
/// (string lights, bunting, lanterns, waves).
///
/// Everything is computed from the elapsed time, so there is no particle
/// state to keep. Full for the first seconds after opening, then it settles
/// to a calmer level. The web app draws the same thing on a canvas
/// (hrms-fronted src/modules/festival-themes/components/FestivalEffectCanvas.tsx).
class FestivalPainter extends CustomPainter {
  FestivalPainter({required this.look, required this.time, required this.top, required this.barBottom}) : super(repaint: time);

  final FestivalLook look;
  final ValueListenable<double> time;

  /// Y just under the status bar, where the decoration hangs: the top edge
  /// of the app bar. Decorations stay within [_decorDepth] of it, above an app
  /// bar's title and icons (they start ~17 px down), so they never cover text,
  /// also on screens without an app bar.
  final double top;

  /// Y of a standard app bar's bottom edge (fireworks burst below it).
  final double barBottom;

  static const _decorDepth = 16.0;

  static const _calm = 0.45;

  /// Fixed pseudo-random 0..1 for particle [i] (hash, so values are not correlated).
  static double h(int i, int salt) {
    final v = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  /// 1 for the first 8 s, easing to [_calm] by 12 s.
  static double intensity(double t) => t < 8 ? 1 : (t < 12 ? 1 - (t - 8) / 4 * (1 - _calm) : _calm);

  /// How much of particle [i] shows at [inten] (fades in/out instead of popping).
  static double share(int i, double inten) => ((inten - h(i, 19)) / 0.1).clamp(0.0, 1.0);

  static double _wind(double t) => math.sin(t * 0.21) * 0.7 + math.sin(t * 0.13 + 1.3) * 0.3;

  static const _counts = {
    ParticleKind.snow: 70,
    ParticleKind.confetti: 40,
    ParticleKind.petals: 22,
    ParticleKind.leaves: 20,
    ParticleKind.sparkles: 32,
    ParticleKind.orbs: 26,
    ParticleKind.fireworks: 2, // bursts at a time
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = time.value;
    final inten = intensity(t);

    for (final kind in look.particles) {
      final count = _counts[kind]!;
      for (var i = 0; i < count; i++) {
        final a = kind == ParticleKind.fireworks ? 1.0 : share(i, inten);
        if (a <= 0) continue;
        switch (kind) {
          case ParticleKind.snow:
            _snow(canvas, size, t, i, a);
          case ParticleKind.confetti:
            _confetti(canvas, size, t, i, a);
          case ParticleKind.petals:
            _petal(canvas, size, t, i, a, leaf: false);
          case ParticleKind.leaves:
            _petal(canvas, size, t, i, a, leaf: true);
          case ParticleKind.sparkles:
            _sparkle(canvas, size, t, i, a);
          case ParticleKind.orbs:
            _orb(canvas, size, t, i, a);
          case ParticleKind.fireworks:
            _firework(canvas, size, t, i);
        }
      }
    }

    // The decoration never reaches below the band (or into the status bar).
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, top, size.width, top + _decorDepth + 2));
    switch (look.header) {
      case HeaderDecor.lights:
        _lights(canvas, size, t);
      case HeaderDecor.bunting:
        _bunting(canvas, size, t);
      case HeaderDecor.lanterns:
        _lanterns(canvas, size, t);
      case HeaderDecor.waves:
        _waves(canvas, size, t);
    }
    if (look.snowCap) _snowCap(canvas, size);
    canvas.restore();
  }

  // ── Particles ──────────────────────────────────────────────────────────

  /// Position of a falling particle; [z] 0 = far (small, slow), 1 = near.
  Offset _fall(Size s, double t, int i, double seconds, double z, double margin) {
    final dur = seconds / (0.6 + z * 0.8);
    final p = (t / dur + h(i, 7)) % 1;
    final y = -margin + p * (s.height + margin * 2);
    final sway = math.sin(t * (0.6 + h(i, 5)) + h(i, 9) * 6.28) * (8 + 18 * z);
    final span = s.width + 80;
    final raw = h(i, 1) * span + sway + _wind(t) * (20 + 40 * z);
    final x = (raw % span + span) % span - 40;
    return Offset(x, y);
  }

  void _snow(Canvas c, Size s, double t, int i, double a) {
    final z = h(i, 17);
    final pos = _fall(s, t, i, 16, z, 14);
    final alpha = (0.5 + 0.45 * z) * a;
    if (z > 0.84) {
      _crystal(c, pos, 5 + 5 * (z - 0.84) / 0.16, t * (0.25 + h(i, 3) * 0.4) + i, alpha);
      return;
    }
    final r = 1.3 + z * 2.6;
    c.drawCircle(
      pos,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          Colors.white.withValues(alpha: alpha),
          const Color(0xFFF0F9FF).withValues(alpha: alpha * 0.9),
          const Color(0xFF93C5FD).withValues(alpha: alpha * 0.7),
        ], stops: const [0, 0.55, 1]).createShader(Rect.fromCircle(center: pos, radius: r)),
    );
  }

  /// Six-arm snow crystal.
  void _crystal(Canvas c, Offset p, double len, double rot, double alpha) {
    final edge = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: alpha * 0.45)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final path = Path();
    for (var k = 0; k < 6; k++) {
      final ang = rot + k * math.pi / 3;
      final dir = Offset(math.cos(ang), math.sin(ang));
      final tip = p + dir * len;
      path
        ..moveTo(p.dx, p.dy)
        ..lineTo(tip.dx, tip.dy);
      final mid = p + dir * (len * 0.55);
      for (final side in [-1, 1]) {
        final b = ang + side * math.pi / 4;
        final end = mid + Offset(math.cos(b), math.sin(b)) * (len * 0.32);
        path
          ..moveTo(mid.dx, mid.dy)
          ..lineTo(end.dx, end.dy);
      }
    }
    c.drawPath(path, edge..style = PaintingStyle.stroke);
    c.drawPath(path, line..style = PaintingStyle.stroke);
  }

  void _confetti(Canvas c, Size s, double t, int i, double a) {
    final z = h(i, 17);
    final pos = _fall(s, t, i, 11, z, 12);
    final w = 5 + 5 * z;
    final hgt = 2.5 + 2 * z;
    final flip = math.cos(t * (2 + h(i, 11) * 3) + i);
    final color = look.palette[i % look.palette.length];
    c.save();
    c.translate(pos.dx, pos.dy);
    c.rotate(t * (0.8 + h(i, 3) * 1.5) + i);
    c.scale(1, math.max(0.12, flip.abs()));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: hgt * 2), const Radius.circular(1)),
      Paint()..color = color.withValues(alpha: (flip < 0 ? 0.65 : 0.9) * a),
    );
    c.restore();
  }

  /// A petal (or a leaf, thinner with a midrib; every third leaf is a rice grain).
  void _petal(Canvas c, Size s, double t, int i, double a, {required bool leaf}) {
    final z = h(i, 17);
    final pos = _fall(s, t, i, 18, z, 22);
    final size = (leaf ? 6 : 5.5) + 7 * z;
    final color = look.palette[i % look.palette.length];
    final turn = 0.25 + 0.75 * math.cos(t * (1 + h(i, 11) * 1.5) + i).abs();
    c.save();
    c.translate(pos.dx, pos.dy);
    c.rotate(t * (0.4 + h(i, 3) * 0.8) + i * 2);
    c.scale(turn, 1);
    final alpha = (0.65 + 0.3 * z) * a;
    if (leaf && i % 3 == 0) {
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: size * 0.4, height: size), Paint()..color = const Color(0xFFEAB308).withValues(alpha: alpha));
      c.restore();
      return;
    }
    final wide = leaf ? 0.45 : 0.9;
    final path = Path()
      ..moveTo(0, -size)
      ..cubicTo(size * wide, -size * 0.6, size * wide * 0.8, size * 0.8, 0, size)
      ..cubicTo(-size * wide * 0.8, size * 0.8, -size * wide, -size * 0.6, 0, -size)
      ..close();
    c.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.35)!.withValues(alpha: alpha), color.withValues(alpha: alpha)],
        ).createShader(Rect.fromCenter(center: Offset.zero, width: size * 2, height: size * 2)),
    );
    c.drawLine(Offset(0, -size * 0.8), Offset(0, size * 0.8), Paint()
      ..color = Color.lerp(color, Colors.black, 0.25)!.withValues(alpha: alpha * (leaf ? 0.6 : 0.25))
      ..strokeWidth = 0.8);
    c.restore();
  }

  void _sparkle(Canvas c, Size s, double t, int i, double a) {
    final z = h(i, 17);
    final pos = _fall(s, t, i, 20, z, 10);
    final tw = 0.5 + 0.5 * math.sin(t * (3 + h(i, 3) * 4) + i * 2);
    final r = (2 + 4 * z) * (0.6 + 0.4 * tw);
    final color = look.palette[i % look.palette.length];
    c.drawCircle(pos, r * 2.2, Paint()
      ..shader = RadialGradient(colors: [color.withValues(alpha: 0.35 * a * tw), color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: pos, radius: r * 2.2)));
    final path = Path()
      ..moveTo(pos.dx, pos.dy - r)
      ..lineTo(pos.dx + r * 0.25, pos.dy - r * 0.25)
      ..lineTo(pos.dx + r, pos.dy)
      ..lineTo(pos.dx + r * 0.25, pos.dy + r * 0.25)
      ..lineTo(pos.dx, pos.dy + r)
      ..lineTo(pos.dx - r * 0.25, pos.dy + r * 0.25)
      ..lineTo(pos.dx - r, pos.dy)
      ..lineTo(pos.dx - r * 0.25, pos.dy - r * 0.25)
      ..close();
    c.drawPath(path, Paint()..color = color.withValues(alpha: (0.55 + 0.45 * tw) * a));
  }

  void _orb(Canvas c, Size s, double t, int i, double a) {
    final z = h(i, 17);
    final dur = 22 / (0.6 + z * 0.8);
    final p = (t / dur + h(i, 7)) % 1;
    final y = s.height + 20 - p * (s.height + 40);
    final x = h(i, 1) * s.width + math.sin(t * 0.4 + h(i, 9) * 6.28) * (12 + 18 * z);
    final fade = p < 0.12 ? p / 0.12 : (p > 0.75 ? (1 - p) / 0.25 : 1.0);
    final flicker = 0.8 + 0.2 * math.sin(t * (5 + h(i, 3) * 4) + i);
    final r = 2.5 + 4 * z;
    final color = look.palette[i % look.palette.length];
    final alpha = fade * flicker * a;
    final center = Offset(x, y);
    c.drawCircle(center, r * 4, Paint()
      ..shader = RadialGradient(colors: [color.withValues(alpha: 0.4 * alpha), color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: center, radius: r * 4)));
    c.drawCircle(center, r, Paint()
      ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: alpha), color.withValues(alpha: 0.9 * alpha)])
          .createShader(Rect.fromCircle(center: center, radius: r)));
  }

  void _firework(Canvas c, Size s, double t, int slot) {
    const period = 3.6;
    final local = t + slot * (period / 2) + 0.4;
    final cycle = (local / period).floor();
    final u = local / period - cycle;
    final seed = cycle * 7 + slot * 131;
    final cx = (0.15 + 0.7 * h(seed, 1)) * s.width;
    final cy = barBottom + 40 + 0.25 * h(seed, 2) * s.height;
    final color = look.palette[seed.abs() % look.palette.length];
    final second = look.palette[(seed.abs() + 1) % look.palette.length];
    if (u < 0.22) {
      final k = Curves.easeOut.transform(u / 0.22);
      final startY = s.height * 0.9;
      final y = startY + (cy - startY) * k;
      c.drawLine(Offset(cx, y + 16), Offset(cx, y), Paint()
        ..shader = LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.9)])
            .createShader(Rect.fromLTWH(cx - 1, y, 2, 16))
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);
      return;
    }
    final k = (u - 0.22) / 0.78;
    final scale = (s.shortestSide / 400).clamp(0.7, 1.4);
    final radius = (40 + 45 * h(seed, 3)) * Curves.easeOutCubic.transform(k) * scale;
    final drop = 28 * k * k;
    final alpha = 1 - k;
    const sparks = 28;
    for (var j = 0; j < sparks; j++) {
      final ang = j / sparks * math.pi * 2 + h(seed, 4);
      final dir = Offset(math.cos(ang), math.sin(ang));
      final p = Offset(cx, cy + drop) + dir * radius;
      final col = (j.isEven ? color : second).withValues(alpha: alpha);
      c.drawLine(p - dir * (8 * (1 - k) + 1), p, Paint()
        ..color = col.withValues(alpha: alpha * 0.6)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round);
      c.drawCircle(p, 1.8, Paint()..color = col);
    }
  }

  // ── Top bar decoration ─────────────────────────────────────────────────

  /// Point at [q] on a sagging string from [a] to [b].
  static Offset _sag(Offset a, Offset b, double sag, double q) {
    final ctrl = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + sag * 2);
    final m = 1 - q;
    return a * (m * m) + ctrl * (2 * m * q) + b * (q * q);
  }

  void _string(Canvas c, Offset a, Offset b, double sag, Color color) {
    final ctrl = Offset((a.dx + b.dx) / 2, a.dy + sag * 2);
    c.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color,
    );
  }

  void _lights(Canvas c, Size s, double t) {
    final y0 = top + 1;
    const spacing = 64.0;
    final segs = (s.width / spacing).ceil();
    var bulb = 0;
    for (var k = 0; k < segs; k++) {
      final a = Offset(k * spacing, y0);
      final b = Offset((k + 1) * spacing, y0);
      _string(c, a, b, 3, const Color(0xFF1F2937).withValues(alpha: 0.5));
      for (final q in const [0.3, 0.7]) {
        final p = _sag(a, b, 3, q);
        final color = look.decor[bulb % look.decor.length];
        final on = 0.5 + 0.5 * math.sin(t * 2.4 - bulb * 0.9);
        final bulbCenter = p + const Offset(0, 6);
        c.drawCircle(bulbCenter, 9, Paint()
          ..shader = RadialGradient(colors: [color.withValues(alpha: 0.5 * on), color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: bulbCenter, radius: 9)));
        c.drawRect(Rect.fromCenter(center: p + const Offset(0, 1.5), width: 3.5, height: 3), Paint()..color = const Color(0xFF374151));
        c.drawOval(Rect.fromCenter(center: bulbCenter, width: 5.5, height: 8), Paint()
          ..color = Color.lerp(color, Colors.white, 0.15 + 0.35 * on)!.withValues(alpha: 0.65 + 0.35 * on));
        bulb++;
      }
    }
  }

  void _snowCap(Canvas c, Size s) {
    final y0 = top;
    final path = Path()..moveTo(0, y0);
    for (double x = 0; x <= s.width + 6; x += 6) {
      final y = y0 + 1.5 + 2.5 * (0.5 + 0.5 * math.sin(x * 0.09)) + 2.5 * (0.5 + 0.5 * math.sin(x * 0.023 + 1));
      path.lineTo(x, y);
    }
    path
      ..lineTo(s.width + 6, y0)
      ..close();
    c.drawPath(path, Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5));
    c.drawPath(path, Paint()..color = Colors.white);
  }

  void _bunting(Canvas c, Size s, double t) {
    final y0 = top + 1;
    const spacing = 120.0;
    final segs = (s.width / spacing).ceil();
    var flag = 0;
    for (var k = 0; k < segs; k++) {
      final a = Offset(k * spacing, y0);
      final b = Offset((k + 1) * spacing, y0);
      _string(c, a, b, 3, const Color(0xFF1F2937).withValues(alpha: 0.4));
      for (var q = 0.12; q < 0.95; q += 0.19) {
        final p = _sag(a, b, 3, q);
        final color = look.decor[flag % look.decor.length];
        c.save();
        c.translate(p.dx, p.dy);
        c.rotate(math.sin(t * 1.4 + flag) * 0.07);
        final tri = Path()
          ..moveTo(-6.5, 0)
          ..lineTo(6.5, 0)
          ..lineTo(0, 12)
          ..close();
        c.drawPath(tri.shift(const Offset(0.8, 1.2)), Paint()..color = Colors.black.withValues(alpha: 0.12));
        c.drawPath(tri, Paint()..color = color);
        c.drawPath(tri, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = Colors.black.withValues(alpha: 0.15));
        c.restore();
        flag++;
      }
    }
  }

  void _lanterns(Canvas c, Size s, double t) {
    final y0 = top;
    final red = look.decor[0];
    final gold = look.decor.length > 1 ? look.decor[1] : const Color(0xFFF59E0B);
    const spots = [0.07, 0.22, 0.78, 0.93];
    const strings = [1.0, 3.0, 2.5, 1.0];
    for (var k = 0; k < spots.length; k++) {
      const sc = 0.42; // ~17 px tall with the tassel
      c.save();
      c.translate(spots[k] * s.width, y0);
      c.rotate(math.sin(t * 1.1 + k * 1.3) * 0.1);
      c.drawLine(Offset.zero, Offset(0, strings[k]), Paint()
        ..color = gold
        ..strokeWidth = 1);
      c.translate(0, strings[k]);
      c.scale(sc);
      c.drawCircle(const Offset(0, 15), 26, Paint()
        ..shader = RadialGradient(colors: [const Color(0xFFF97316).withValues(alpha: 0.28), const Color(0x00F97316)])
            .createShader(Rect.fromCircle(center: const Offset(0, 15), radius: 26)));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-7, 0, 14, 4), const Radius.circular(1.5)), Paint()..color = gold);
      const body = Rect.fromLTWH(-13, 3, 26, 24);
      c.drawOval(body, Paint()
        ..shader = RadialGradient(center: const Alignment(-0.3, -0.3), colors: [Color.lerp(red, Colors.white, 0.25)!, red, Color.lerp(red, Colors.black, 0.3)!], stops: const [0, 0.6, 1])
            .createShader(body));
      final rib = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Color.lerp(red, Colors.black, 0.35)!.withValues(alpha: 0.7);
      c.drawOval(const Rect.fromLTWH(-7, 3, 14, 24), rib);
      c.drawLine(const Offset(0, 3), const Offset(0, 27), rib);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, 26, 12, 3.5), const Radius.circular(1.5)), Paint()..color = gold);
      final tassel = Paint()
        ..color = gold
        ..strokeWidth = 1;
      for (final dx in const [-2.0, 0.0, 2.0]) {
        c.drawLine(Offset(dx * 0.5, 29.5), Offset(dx, 33), tassel);
      }
      c.restore();
    }
  }

  void _waves(Canvas c, Size s, double t) {
    final y0 = top;
    for (var layer = 0; layer < 2; layer++) {
      final path = Path()..moveTo(0, y0);
      for (double x = 0; x <= s.width + 8; x += 8) {
        path.lineTo(x, y0 + 8 - layer * 3 + math.sin(x * 0.025 + t * (1.2 + layer * 0.5) + layer) * 2.5);
      }
      path
        ..lineTo(s.width + 8, y0)
        ..close();
      c.drawPath(path, Paint()..color = look.decor[layer % look.decor.length].withValues(alpha: layer == 0 ? 0.14 : 0.2));
    }
  }

  @override
  bool shouldRepaint(FestivalPainter old) => old.look != look || old.top != top || old.barBottom != barBottom;
}
