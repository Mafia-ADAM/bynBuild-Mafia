import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'engine.dart';
import 'sprites.dart';

class GamePainter extends CustomPainter {
  final GameEngine g;

  GamePainter(this.g) : super(repaint: g);

  static const Color _bg = Color(0xFF14101E);
  static const Color _grass1 = Color(0xFF3F8F3B);
  static const Color _grass2 = Color(0xFF449A40);
  static const Color _stone = Color(0xFF6B6F80);
  static const Color _stoneDark = Color(0xFF45485A);
  static const Color _ink = Color(0xFF1A1020);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / GameEngine.viewH;
    final p = Paint()..isAntiAlias = false;

    p.color = _bg;
    canvas.drawRect(Offset.zero & size, p);

    canvas.save();
    canvas.scale(s, s);
    canvas.translate(
      -g.camera.dx + g.shakeOffset.dx,
      -g.camera.dy + g.shakeOffset.dy,
    );

    _ground(canvas, p);
    _decor(canvas, p);
    _magicGround(canvas, p);
    _entities(canvas, p);
    _magicTop(canvas, p);
    _bullets(canvas, p);
    _particles(canvas, p);

    canvas.restore();

    _floatTexts(canvas, s);
    _hurtVignette(canvas, size, p);
    if (g.state == GameState.playing || g.state == GameState.paused) {
      _sticks(canvas, size);
    }
  }

  // ------------------------------------------------------------ الأرضية

  void _ground(Canvas c, Paint p) {
    final img = g.images['ground'];
    if (img != null) {
      const tile = 64.0;
      final x0 = math.max<int>(0, (g.camera.dx / tile).floor() - 1);
      final x1 = math.min<int>(
        (GameEngine.worldW / tile).ceil() - 1,
        ((g.camera.dx + g.viewW) / tile).floor() + 1,
      );
      final y0 = math.max<int>(0, (g.camera.dy / tile).floor() - 1);
      final y1 = math.min<int>(
        (GameEngine.worldH / tile).ceil() - 1,
        ((g.camera.dy + GameEngine.viewH) / tile).floor() + 1,
      );
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      for (int ty = y0; ty <= y1; ty++) {
        for (int tx = x0; tx <= x1; tx++) {
          final dst = Rect.fromLTWH(tx * tile, ty * tile, tile, tile);
          c.drawImageRect(img, src, dst, p);
        }
      }
    } else {
      const t = 16.0;
      final x0 = math.max<int>(0, (g.camera.dx / t).floor() - 1);
      final x1 = math.min<int>(
        (GameEngine.worldW / t).ceil() - 1,
        ((g.camera.dx + g.viewW) / t).floor() + 1,
      );
      final y0 = math.max<int>(0, (g.camera.dy / t).floor() - 1);
      final y1 = math.min<int>(
        (GameEngine.worldH / t).ceil() - 1,
        ((g.camera.dy + GameEngine.viewH) / t).floor() + 1,
      );
      for (int ty = y0; ty <= y1; ty++) {
        for (int tx = x0; tx <= x1; tx++) {
          p.color = ((tx + ty) & 1) == 0 ? _grass1 : _grass2;
          c.drawRect(Rect.fromLTWH(tx * t, ty * t, t, t), p);
        }
      }
    }

    const w = GameEngine.worldW;
    const hh = GameEngine.worldH;
    p.color = _stone;
    c.drawRect(Rect.fromLTWH(0, 0, w, 5), p);
    c.drawRect(Rect.fromLTWH(0, hh - 5, w, 5), p);
    c.drawRect(Rect.fromLTWH(0, 0, 5, hh), p);
    c.drawRect(Rect.fromLTWH(w - 5, 0, 5, hh), p);
    p.color = _stoneDark;
    c.drawRect(Rect.fromLTWH(0, 5, w, 1.5), p);
    c.drawRect(Rect.fromLTWH(0, hh - 6.5, w, 1.5), p);
    c.drawRect(Rect.fromLTWH(5, 0, 1.5, hh), p);
    c.drawRect(Rect.fromLTWH(w - 6.5, 0, 1.5, hh), p);
  }

  void _decor(Canvas c, Paint p) {
    final x0 = g.camera.dx - 10;
    final x1 = g.camera.dx + g.viewW + 10;
    final y0 = g.camera.dy - 10;
    final y1 = g.camera.dy + GameEngine.viewH + 10;
    for (final d in g.decor) {
      final x = d.pos.dx;
      final y = d.pos.dy;
      if (x < x0 || x > x1 || y < y0 || y > y1) continue;
      final ix = x.roundToDouble();
      final iy = y.roundToDouble();
      switch (d.kind) {
        case 0:
          p.color = const Color(0xFF2E7D32);
          c.drawRect(Rect.fromLTWH(ix, iy, 1, 3), p);
          c.drawRect(Rect.fromLTWH(ix + 2, iy + 1, 1, 2), p);
          c.drawRect(Rect.fromLTWH(ix - 2, iy + 1, 1, 2), p);
          break;
        case 1:
          p.color = const Color(0xFF2E7D32);
          c.drawRect(Rect.fromLTWH(ix, iy + 2, 1, 2), p);
          p.color = const Color(0xFFFF5C5C);
          c.drawRect(Rect.fromLTWH(ix - 1, iy, 3, 2), p);
          break;
        case 2:
          p.color = const Color(0xFF2E7D32);
          c.drawRect(Rect.fromLTWH(ix, iy + 2, 1, 2), p);
          p.color = const Color(0xFFFFE066);
          c.drawRect(Rect.fromLTWH(ix - 1, iy, 3, 2), p);
          break;
        default:
          p.color = _stoneDark;
          c.drawRect(Rect.fromLTWH(ix, iy + 1, 6, 4), p);
          p.color = _stone;
          c.drawRect(Rect.fromLTWH(ix + 1, iy, 4, 3), p);
          break;
      }
    }
  }

  // ------------------------------------------------------------ السحر

  void _magicGround(Canvas c, Paint p) {
    if (g.stats.aura > 0) {
      final r = 24.0 + g.stats.aura * 7.0;
      p.style = PaintingStyle.fill;
      p.color = const Color(0x28FF6B35);
      c.drawCircle(g.pos, r, p);
      p.style = PaintingStyle.stroke;
      p.strokeWidth = 1.5;
      p.color = const Color(0x99FF9F43);
      c.drawCircle(g.pos, r, p);
      p.style = PaintingStyle.fill;
    }

    for (final fx in g.fxs) {
      if (fx.kind == 1) {
        final prog = 1.0 - (fx.life / fx.maxLife).clamp(0.0, 1.0);
        final r = fx.radius * prog;
        p.style = PaintingStyle.stroke;
        p.strokeWidth = 2.5;
        p.color = fx.color.withAlpha(((1.0 - prog) * 220).round());
        c.drawCircle(fx.pos, r, p);
        p.style = PaintingStyle.fill;
      } else if (fx.kind == 2) {
        final prog = 1.0 - (fx.life / fx.maxLife).clamp(0.0, 1.0);
        p.style = PaintingStyle.fill;
        p.color = const Color(0x33FF4D4D);
        c.drawCircle(fx.pos, fx.radius, p);
        p.style = PaintingStyle.stroke;
        p.strokeWidth = 1.5;
        p.color = const Color(0xCCFF5C5C);
        c.drawCircle(fx.pos, fx.radius * (1.0 - prog * 0.7), p);
        p.style = PaintingStyle.fill;
        if (fx.life > 0.15) {
          final dropY = fx.pos.dy - (1.0 - prog) * 90;
          p.color = const Color(0xFFFF9F43);
          c.drawCircle(Offset(fx.pos.dx, dropY), 5, p);
          p.color = const Color(0xFFFFE066);
          c.drawCircle(Offset(fx.pos.dx, dropY), 2.5, p);
        }
      }
    }
  }

  void _magicTop(Canvas c, Paint p) {
    if (g.shieldCharges > 0) {
      p.style = PaintingStyle.stroke;
      p.strokeWidth = 1.5;
      p.color = const Color(0xAA5CE1E6);
      c.drawCircle(g.pos, 13.0, p);
      p.style = PaintingStyle.fill;
    }

    if (g.stats.orbs > 0) {
      const orbitR = 24.0;
      for (int i = 0; i < g.stats.orbs; i++) {
        final a = g.orbAngle + i * (math.pi * 2 / g.stats.orbs);
        final op = g.pos + Offset(math.cos(a), math.sin(a)) * orbitR;
        p.color = _ink;
        c.drawCircle(op, 4.5, p);
        p.color = const Color(0xFFC77DFF);
        c.drawCircle(op, 3.2, p);
        p.color = const Color(0xFFFFFFFF);
        c.drawCircle(op, 1.4, p);
      }
    }

    for (final fx in g.fxs) {
      if (fx.kind == 0 && fx.endPos != null) {
        final a = (fx.life / fx.maxLife).clamp(0.0, 1.0);
        p.style = PaintingStyle.stroke;
        p.strokeWidth = 2.0;
        p.color = fx.color.withAlpha((a * 255).round());
        final mid = Offset(
          (fx.pos.dx + fx.endPos!.dx) * 0.5 + (g.rng.nextDouble() - 0.5) * 10,
          (fx.pos.dy + fx.endPos!.dy) * 0.5 + (g.rng.nextDouble() - 0.5) * 10,
        );
        final path = Path()
          ..moveTo(fx.pos.dx, fx.pos.dy)
          ..lineTo(mid.dx, mid.dy)
          ..lineTo(fx.endPos!.dx, fx.endPos!.dy);
        c.drawPath(path, p);
        p.style = PaintingStyle.fill;
      }
    }
  }

  // ------------------------------------------------------------ الكيانات

  ui.Image? _imageFor(EnemyType t) {
    switch (t) {
      case EnemyType.slime:
        return g.images['slime'];
      case EnemyType.bat:
        return g.images['zombie'];
      case EnemyType.brute:
        return g.images['goblin'];
      case EnemyType.archer:
        return g.images['zombie'];
      case EnemyType.boss:
        return g.images['boss'];
    }
  }

  PixelSprite _spriteFor(EnemyType t) {
    switch (t) {
      case EnemyType.slime:
        return g.sprites.slime;
      case EnemyType.bat:
        return g.sprites.bat;
      case EnemyType.brute:
        return g.sprites.brute;
      case EnemyType.archer:
        return g.sprites.archer;
      case EnemyType.boss:
        return g.sprites.boss;
    }
  }

  void _drawImageEntity(Canvas c, Paint p, ui.Image img, Offset center,
      double targetH, bool flash, bool frozen, double bob) {
    final ratio = img.width / img.height;
    final h = targetH;
    final w = h * ratio;

    p.color = const Color(0x55000000);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + h * 0.45),
        width: w * 0.75,
        height: math.max<double>(3.5, h * 0.18),
      ),
      p,
    );

    final imgPaint = Paint()..isAntiAlias = false;
    if (flash) {
      imgPaint.colorFilter = const ColorFilter.mode(
        Color(0xCCFFFFFF),
        BlendMode.srcATop,
      );
    } else if (frozen) {
      imgPaint.colorFilter = const ColorFilter.mode(
        Color(0x8870E1F5),
        BlendMode.srcATop,
      );
    }

    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final dst = Rect.fromCenter(
      center: Offset(center.dx, center.dy + bob),
      width: w,
      height: h,
    );
    c.drawImageRect(img, src, dst, imgPaint);
  }

  void _sprite(Canvas c, Paint p, PixelSprite sp, Offset center, double scale,
      bool flash, double bob) {
    p.color = const Color(0x55000000);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + sp.h * scale * 0.5 - 1),
        width: sp.w * scale * 0.8,
        height: math.max<double>(3.0, 3.0 * scale),
      ),
      p,
    );
    c.save();
    c.translate(center.dx.roundToDouble(), (center.dy + bob).roundToDouble());
    c.scale(scale, scale);
    c.translate(-sp.w / 2.0, -sp.h / 2.0);
    c.drawPicture(flash ? sp.flash : sp.normal);
    c.restore();
  }

  void _bar(Canvas c, Paint p, Offset topLeft, double w, double ratio, Color fill) {
    p.color = _ink;
    c.drawRect(Rect.fromLTWH(topLeft.dx - 1, topLeft.dy - 1, w + 2, 4), p);
    p.color = const Color(0xFF5A2A2A);
    c.drawRect(Rect.fromLTWH(topLeft.dx, topLeft.dy, w, 2), p);
    p.color = fill;
    c.drawRect(Rect.fromLTWH(topLeft.dx, topLeft.dy, w * ratio.clamp(0.0, 1.0), 2), p);
  }

  void _entities(Canvas c, Paint p) {
    final sorted = List<Enemy>.of(g.enemies);
    sorted.sort((a, b) => a.pos.dy.compareTo(b.pos.dy));

    bool playerDrawn = false;
    for (final e in sorted) {
      if (!playerDrawn && e.pos.dy > g.pos.dy) {
        _player(c, p);
        playerDrawn = true;
      }
      _enemy(c, p, e);
    }
    if (!playerDrawn) _player(c, p);
  }

  void _enemy(Canvas c, Paint p, Enemy e) {
    final bob = math.sin(g.time * 9 + e.phase) * 0.8;
    final img = _imageFor(e.type);
    double targetH = 15.0;
    if (e.type == EnemyType.slime) targetH = 12.0;
    if (e.type == EnemyType.bat) targetH = 16.0;
    if (e.type == EnemyType.archer) targetH = 15.0;
    if (e.type == EnemyType.brute) targetH = 21.0;
    if (e.type == EnemyType.boss) targetH = 34.0;

    if (img != null) {
      _drawImageEntity(c, p, img, e.pos, targetH, e.flash > 0, e.slow > 0, bob);
    } else {
      final sp = _spriteFor(e.type);
      final scale = e.type == EnemyType.boss ? 2.0 : 1.0;
      _sprite(c, p, sp, e.pos, scale, e.flash > 0, bob);
    }

    if (e.hp < e.maxHp) {
      final bw = e.type == EnemyType.boss ? 30.0 : 14.0;
      final top = e.pos.dy - targetH * 0.5 - 5;
      _bar(c, p, Offset((e.pos.dx - bw / 2).roundToDouble(), top.roundToDouble()), bw,
          e.hp / e.maxHp, const Color(0xFFFF5C5C));
    }
  }

  void _player(Canvas c, Paint p) {
    final blink = g.invuln > 0 && ((g.time * 20).floor() % 2 == 0);
    final bob = math.sin(g.walkT) * 0.8;
    final pImg = g.images['player'];

    if (pImg != null) {
      _drawImageEntity(c, p, pImg, g.pos, 18.0, blink, false, bob);
    } else {
      _sprite(c, p, g.sprites.player, g.pos, 1.0, blink, bob);
    }

    final gunImg = g.images['gun'];
    c.save();
    c.translate(g.pos.dx, g.pos.dy + 1.5);
    c.rotate(g.aimAngle);
    if (g.aimAngle.abs() > math.pi / 2) {
      c.scale(1.0, -1.0);
    }
    if (gunImg != null) {
      final ratio = gunImg.width / gunImg.height;
      const gh = 6.5;
      final gw = gh * ratio;
      final src = Rect.fromLTWH(0, 0, gunImg.width.toDouble(), gunImg.height.toDouble());
      final dst = Rect.fromLTWH(2.0, -gh / 2, gw, gh);
      c.drawImageRect(gunImg, src, dst, p);
    } else {
      p.color = const Color(0xFF2B2B35);
      c.drawRect(const Rect.fromLTRB(4, -1.5, 13, 1.5), p);
      p.color = const Color(0xFFFFC857);
      c.drawRect(const Rect.fromLTRB(11, -1.5, 13, 1.5), p);
    }
    c.restore();

    _bar(
      c,
      p,
      Offset((g.pos.dx - 9).roundToDouble(), (g.pos.dy - 14).roundToDouble()),
      18,
      g.stats.hp / g.stats.maxHp,
      const Color(0xFF59C94B),
    );
  }

  void _bullets(Canvas c, Paint p) {
    for (final b in g.bullets) {
      if (b.enemy) {
        p.color = _ink;
        c.drawRect(Rect.fromCenter(center: b.pos, width: 6, height: 6), p);
        p.color = const Color(0xFFFF4D8D);
        c.drawRect(Rect.fromCenter(center: b.pos, width: 4, height: 4), p);
      } else {
        p.color = _ink;
        c.drawRect(Rect.fromCenter(center: b.pos, width: 6, height: 6), p);
        p.color = b.crit ? const Color(0xFFFF9F43) : const Color(0xFFFFE066);
        c.drawRect(Rect.fromCenter(center: b.pos, width: 4, height: 4), p);
        p.color = const Color(0xFFFFFFFF);
        c.drawRect(Rect.fromCenter(center: b.pos, width: 2, height: 2), p);
      }
    }
  }

  void _particles(Canvas c, Paint p) {
    for (final pt in g.particles) {
      final a = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      p.color = pt.color.withAlpha((a * 255).round());
      c.drawRect(
        Rect.fromCenter(center: pt.pos, width: pt.size, height: pt.size),
        p,
      );
    }
  }

  void _floatTexts(Canvas canvas, double s) {
    for (final t in g.texts) {
      final sx = (t.pos.dx - g.camera.dx + g.shakeOffset.dx) * s;
      final sy = (t.pos.dy - g.camera.dy + g.shakeOffset.dy) * s;
      t.tp.paint(canvas, Offset(sx - t.tp.width / 2, sy - t.tp.height / 2));
    }
  }

  void _hurtVignette(Canvas canvas, Size size, Paint p) {
    if (g.invuln > 0.25) {
      final a = ((g.invuln - 0.25) / 0.35).clamp(0.0, 1.0);
      p.color = const Color(0xFFFF0000).withAlpha((a * 60).round());
      canvas.drawRect(Offset.zero & size, p);
    }
  }

  void _sticks(Canvas canvas, Size size) {
    final fill = Paint()..style = PaintingStyle.fill;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    const r = GameEngine.stickRadius;

    void drawStick(int? id, Offset origin, Offset cur, Offset idle, Color tint) {
      if (id == null) {
        ring.color = tint.withAlpha(45);
        canvas.drawCircle(idle, r, ring);
        fill.color = tint.withAlpha(18);
        canvas.drawCircle(idle, r * 0.45, fill);
        return;
      }
      ring.color = tint.withAlpha(130);
      fill.color = tint.withAlpha(40);
      canvas.drawCircle(origin, r, fill);
      canvas.drawCircle(origin, r, ring);
      final d = cur - origin;
      final len = d.distance;
      Offset knob = cur;
      if (len > r) knob = origin + d / len * r;
      fill.color = tint.withAlpha(170);
      canvas.drawCircle(knob, r * 0.45, fill);
    }

    drawStick(
      g.moveId,
      g.moveOrigin,
      g.movePos,
      Offset(size.width * 0.15, size.height * 0.72),
      const Color(0xFFFFFFFF),
    );
    drawStick(
      g.aimId,
      g.aimOrigin,
      g.aimPos,
      Offset(size.width * 0.85, size.height * 0.72),
      const Color(0xFFFFC857),
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}