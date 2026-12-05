import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sprites.dart';
import 'upgrades.dart';

enum GameState { menu, playing, paused, levelUp, gameOver }

enum EnemyType { slime, bat, brute, archer, boss }

class PlayerStats {
  double maxHp = 100;
  double hp = 100;
  double speed = 66;
  double damage = 10;
  double fireRate = 2.2;
  double bulletSpeed = 190;
  double range = 120;
  double crit = 0.05;
  double regen = 0.5;
  double armor = 0;
  double splash = 0;
  int lifesteal = 0;
  int shots = 1;
  int pierce = 0;
  // تعزيزات سحرية
  int lightning = 0;
  int aura = 0;
  int meteor = 0;
  int orbs = 0;
  int frost = 0;
  int shieldMax = 0;
  int homing = 0;
}

class Enemy {
  final EnemyType type;
  Offset pos;
  double hp;
  final double maxHp;
  final double speed;
  final double radius;
  final double damage;
  final int xp;
  double flash = 0;
  double shootCd;
  double phase;
  double slow = 0;
  double orbCd = 0;
  final bool elite;
  Offset knock = Offset.zero;
  bool dead = false;

  Enemy({
    required this.type,
    required this.pos,
    required this.hp,
    required this.maxHp,
    required this.speed,
    required this.radius,
    required this.damage,
    required this.xp,
    required this.shootCd,
    required this.phase,
    this.elite = false,
  });
}

class Bullet {
  Offset pos;
  Offset vel;
  double damage;
  double life;
  double radius;
  int pierce;
  bool crit;
  bool enemy;
  final Set<Enemy> hit = <Enemy>{};

  Bullet({
    required this.pos,
    required this.vel,
    required this.damage,
    required this.life,
    required this.radius,
    required this.pierce,
    required this.crit,
    required this.enemy,
  });
}

class Particle {
  Offset pos;
  Offset vel;
  double life;
  final double maxLife;
  final double size;
  final Color color;

  Particle({
    required this.pos,
    required this.vel,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
  });
}

class FloatText {
  Offset pos;
  double life;
  final TextPainter tp;

  FloatText({required this.pos, required this.life, required this.tp});
}

class Decor {
  final Offset pos;
  final int kind;

  const Decor(this.pos, this.kind);
}

/// مؤثر سحري: 0 صاعقة، 1 حلقة متوسعة، 2 نيزك (إنذار ثم انفجار)
class Fx {
  final int kind;
  Offset pos;
  double life;
  final double maxLife;
  final double radius;
  final double damage;
  final Color color;
  final Offset? endPos;

  Fx({
    required this.kind,
    required this.pos,
    required this.life,
    required this.radius,
    this.damage = 0,
    this.color = const Color(0xFFFFFFFF),
    this.endPos,
  }) : maxLife = life;
}

double _cl(double v, double lo, double hi) {
  if (v < lo) return lo;
  if (v > hi) return hi;
  return v;
}

class GameEngine extends ChangeNotifier {
  static const double worldW = 1600;
  static const double worldH = 1200;
  static const double viewH = 170;
  static const double stickRadius = 56;

  final math.Random rng = math.Random();
  final Sprites sprites = Sprites.build();
  final List<Decor> decor = <Decor>[];

  GameState state = GameState.menu;
  Size screen = const Size(800, 360);
  Offset camera = Offset.zero;
  Offset shakeOffset = Offset.zero;
  double shake = 0;

  // اللاعب
  Offset pos = const Offset(worldW / 2, worldH / 2);
  PlayerStats stats = PlayerStats();
  double aimAngle = 0;
  double walkT = 0;
  double fireCd = 0;
  double invuln = 0;

  // التقدم
  int level = 1;
  int xp = 0;
  int xpNeed = 7;
  int kills = 0;
  double time = 0;
  double spawnTimer = 0.5;
  double bossTimer = 120;
  double alertTimer = 0;
  String alertText = '';
  int bossCount = 0;
  double waveTimer = 45;

  // السحر
  double lightningCd = 2;
  double auraTick = 0;
  double meteorCd = 3;
  double frostCd = 5;
  int shieldCharges = 0;
  double shieldTimer = 0;
  double orbAngle = 0;
  final List<Fx> fxs = <Fx>[];

  final List<Enemy> enemies = <Enemy>[];
  final List<Bullet> bullets = <Bullet>[];
  final List<Particle> particles = <Particle>[];
  final List<FloatText> texts = <FloatText>[];
  final Map<String, int> levels = <String, int>{};
  List<UpgradeDef> choices = <UpgradeDef>[];

  // التحكم (إحداثيات الشاشة)
  int? moveId;
  Offset moveOrigin = Offset.zero;
  Offset movePos = Offset.zero;
  int? aimId;
  Offset aimOrigin = Offset.zero;
  Offset aimPos = Offset.zero;

  /// الصور المحمّلة من مجلد assets (إن فشل تحميل صورة تُرسم بدائلها البكسلية).
  final Map<String, ui.Image> images = <String, ui.Image>{};

  GameEngine() {
    _genDecor();
    reset();
  }

  Future<void> loadImages() async {
    // الاسم -> (العرض المستهدف، الارتفاع المستهدف) لتصغير الصور الكبيرة بجودة جيدة.
    const specs = <String, List<int>>{
      'ground': [128, 0],
      'player': [0, 160],
      'gun': [0, 64],
      'slime': [0, 128],
      'zombie': [0, 128],
      'goblin': [0, 128],
      'boss': [0, 192],
    };
    for (final entry in specs.entries) {
      try {
        final data = await rootBundle.load('assets/${entry.key}.png');
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
          targetWidth: entry.value[0] > 0 ? entry.value[0] : null,
          targetHeight: entry.value[1] > 0 ? entry.value[1] : null,
        );
        final frame = await codec.getNextFrame();
        images[entry.key] = frame.image;
      } catch (_) {
        // نتجاهل الصورة المفقودة ونستخدم الرسم البديل.
      }
    }
    notifyListeners();
  }

  double get viewW {
    if (screen.height <= 0) return viewH * 2;
    return viewH * screen.width / screen.height;
  }

  String get timeText {
    final total = time.floor();
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int upgradeLevel(String id) => levels[id] ?? 0;

  void _genDecor() {
    final r = math.Random(7);
    for (int i = 0; i < 440; i++) {
      decor.add(Decor(
        Offset(12 + r.nextDouble() * (worldW - 24), 12 + r.nextDouble() * (worldH - 24)),
        r.nextInt(4),
      ));
    }
  }

  void setScreen(Size s) {
    screen = s;
    _updateCamera();
  }

  // ---------------------------------------------------------------- حالة اللعبة

  void reset() {
    pos = const Offset(worldW / 2, worldH / 2);
    stats = PlayerStats();
    level = 1;
    xp = 0;
    xpNeed = _needFor(1);
    kills = 0;
    time = 0;
    spawnTimer = 0.5;
    bossTimer = 120;
    alertTimer = 0;
    alertText = '';
    bossCount = 0;
    waveTimer = 45;
    lightningCd = 2;
    auraTick = 0;
    meteorCd = 3;
    frostCd = 5;
    shieldCharges = 0;
    shieldTimer = 0;
    orbAngle = 0;
    fireCd = 0;
    invuln = 0;
    shake = 0;
    walkT = 0;
    aimAngle = 0;
    enemies.clear();
    bullets.clear();
    particles.clear();
    texts.clear();
    fxs.clear();
    levels.clear();
    choices = <UpgradeDef>[];
    moveId = null;
    aimId = null;
    _updateCamera();
  }

  void start() {
    reset();
    state = GameState.playing;
    notifyListeners();
  }

  void pause() {
    if (state != GameState.playing) return;
    state = GameState.paused;
    moveId = null;
    aimId = null;
    notifyListeners();
  }

  void resume() {
    if (state != GameState.paused) return;
    state = GameState.playing;
    notifyListeners();
  }

  int _needFor(int lvl) => (4 + lvl * 2.0).round();

  // ---------------------------------------------------------------- الإدخال

  void pointerDown(int id, Offset p) {
    if (state != GameState.playing) return;
    if (p.dx < screen.width * 0.5) {
      if (moveId == null) {
        moveId = id;
        moveOrigin = p;
        movePos = p;
      }
    } else {
      if (aimId == null) {
        aimId = id;
        aimOrigin = p;
        aimPos = p;
      }
    }
  }

  void pointerMove(int id, Offset p) {
    if (id == moveId) {
      movePos = p;
      moveOrigin = _follow(moveOrigin, p);
    } else if (id == aimId) {
      aimPos = p;
      aimOrigin = _follow(aimOrigin, p);
    }
  }

  void pointerUp(int id) {
    if (id == moveId) moveId = null;
    if (id == aimId) aimId = null;
  }

  Offset _follow(Offset o, Offset p) {
    final d = p - o;
    final len = d.distance;
    const maxLen = stickRadius * 1.3;
    if (len > maxLen) {
      return p - d / len * maxLen;
    }
    return o;
  }

  Offset _stickVec(int? id, Offset o, Offset p) {
    if (id == null) return Offset.zero;
    final d = p - o;
    final len = d.distance;
    if (len < 6) return Offset.zero;
    final m = math.min(len, stickRadius) / stickRadius;
    return d / len * m;
  }

  Offset get moveDir => _stickVec(moveId, moveOrigin, movePos);
  Offset get aimDir => _stickVec(aimId, aimOrigin, aimPos);

  // ---------------------------------------------------------------- التحديث

  void update(double dt) {
    if (state != GameState.playing) return;
    if (dt > 0.05) dt = 0.05;
    if (dt <= 0) return;
    time += dt;
    if (alertTimer > 0) alertTimer = math.max(0.0, alertTimer - dt);
    _updatePlayer(dt);
    _spawn(dt);
    _updateEnemies(dt);
    _updateMagic(dt);
    _updateBullets(dt);
    _updateFx(dt);
    _updateCamera();
    if (stats.hp <= 0 && state == GameState.playing) {
      state = GameState.gameOver;
      moveId = null;
      aimId = null;
      HapticFeedback.heavyImpact();
    }
    notifyListeners();
  }

  void _updatePlayer(double dt) {
    final md = moveDir;
    pos = pos + md * (stats.speed * dt);
    pos = Offset(_cl(pos.dx, 8, worldW - 8), _cl(pos.dy, 10, worldH - 8));
    if (md.distance > 0.1) walkT += dt * 12;

    if (stats.regen > 0 && stats.hp < stats.maxHp) {
      stats.hp = math.min(stats.maxHp, stats.hp + stats.regen * dt);
    }
    if (invuln > 0) invuln = math.max(0.0, invuln - dt);

    Offset? aim;
    final ad = aimDir;
    if (ad != Offset.zero) {
      aim = ad / ad.distance;
    } else {
      final target = _nearestEnemy(stats.range * 0.95);
      if (target != null) {
        final d = target.pos - pos;
        if (d.distance > 0.001) aim = d / d.distance;
      }
    }

    fireCd -= dt;
    if (aim != null) {
      aimAngle = math.atan2(aim.dy, aim.dx);
      if (fireCd <= 0) {
        _fire(aim);
        fireCd = 1.0 / stats.fireRate;
      }
    }
  }

  Enemy? _nearestEnemy(double range) {
    Enemy? best;
    double bestD = range * range;
    for (final e in enemies) {
      if (e.dead) continue;
      final dx = e.pos.dx - pos.dx;
      final dy = e.pos.dy - pos.dy;
      final d2 = dx * dx + dy * dy;
      if (d2 < bestD) {
        bestD = d2;
        best = e;
      }
    }
    return best;
  }

  void _fire(Offset aim) {
    final base = math.atan2(aim.dy, aim.dx);
    final n = stats.shots;
    const spread = 0.16;
    for (int i = 0; i < n; i++) {
      final a = base + (i - (n - 1) / 2.0) * spread;
      final dir = Offset(math.cos(a), math.sin(a));
      final crit = rng.nextDouble() < stats.crit;
      final dmg = stats.damage * (0.9 + rng.nextDouble() * 0.2) * (crit ? 2.0 : 1.0);
      bullets.add(Bullet(
        pos: pos + dir * 8,
        vel: dir * stats.bulletSpeed,
        damage: dmg,
        life: stats.range / stats.bulletSpeed,
        radius: 2.5,
        pierce: stats.pierce,
        crit: crit,
        enemy: false,
      ));
    }
    _burst(pos + Offset(math.cos(base), math.sin(base)) * 11, const Color(0xFFFFE066), 2, 30);
  }

  // ---------------------------------------------------------------- الأعداء

  /// الحد الأقصى للأعداء الحاليين (بدون الزعماء): يبدأ 35 ويصل 70 تدريجيًا.
  int get enemyCap => math.min(70, 35 + (time / 10).floor());

  int _aliveNonBoss() {
    int n = 0;
    for (final e in enemies) {
      if (!e.dead && e.type != EnemyType.boss) n++;
    }
    return n;
  }

  void _showAlert(String text) {
    alertText = text;
    alertTimer = 3;
  }

  void _spawn(double dt) {
    final cap = enemyCap;
    spawnTimer -= dt;
    if (spawnTimer <= 0) {
      spawnTimer = math.max(0.3, 1.0 - time * 0.003);
      final batch = math.min(4, 1 + (time / 90).floor());
      int alive = _aliveNonBoss();
      final eliteChance = time > 180 ? math.min(0.25, (time - 180) / 1600.0) : 0.0;
      for (int i = 0; i < batch; i++) {
        if (alive >= cap) break; // لا أعداء جدد حتى يموت القدامى
        final elite = rng.nextDouble() < eliteChance;
        enemies.add(_makeEnemy(_pickType(), elite: elite));
        alive++;
      }
    }

    // موجة حلقية حول اللاعب
    if (time > 60) {
      waveTimer -= dt;
      if (waveTimer <= 0) {
        waveTimer = 45;
        _showAlert('⚠️ موجة قادمة!');
        const count = 12;
        int alive = _aliveNonBoss();
        for (int i = 0; i < count; i++) {
          if (alive >= cap + 10) break;
          final a = i * math.pi * 2 / count;
          final p = Offset(
            _cl(pos.dx + math.cos(a) * 130, 8, worldW - 8),
            _cl(pos.dy + math.sin(a) * 130, 8, worldH - 8),
          );
          enemies.add(_makeEnemy(_pickType(), at: p));
          alive++;
        }
      }
    }

    // الزعماء
    bossTimer -= dt;
    if (bossTimer <= 0) {
      bossTimer = 90;
      bossCount += 1;
      _showAlert('⚠️ زعيم قادم!');
      enemies.add(_makeEnemy(EnemyType.boss));
      if (bossCount >= 4) {
        enemies.add(_makeEnemy(EnemyType.boss));
      }
    }
  }

  EnemyType _pickType() {
    final r = rng.nextDouble();
    if (time > 100 && r < 0.08) return EnemyType.brute;
    if (time > 45 && r < 0.20) return EnemyType.archer;
    if (time > 10 && r < 0.45) return EnemyType.bat;
    return EnemyType.slime;
  }

  Offset _spawnPos() {
    for (int i = 0; i < 12; i++) {
      final side = rng.nextInt(4);
      double x;
      double y;
      if (side == 0) {
        x = camera.dx + rng.nextDouble() * viewW;
        y = camera.dy - 14;
      } else if (side == 1) {
        x = camera.dx + rng.nextDouble() * viewW;
        y = camera.dy + viewH + 14;
      } else if (side == 2) {
        x = camera.dx - 14;
        y = camera.dy + rng.nextDouble() * viewH;
      } else {
        x = camera.dx + viewW + 14;
        y = camera.dy + rng.nextDouble() * viewH;
      }
      if (x < 6 || x > worldW - 6 || y < 6 || y > worldH - 6) continue;
      return Offset(x, y);
    }
    return Offset(
      pos.dx < worldW / 2 ? worldW - 12 : 12,
      pos.dy < worldH / 2 ? worldH - 12 : 12,
    );
  }

  Enemy _makeEnemy(EnemyType t, {bool elite = false, Offset? at}) {
    final lt = time / 300.0;
    final hpMul = 1.0 + time / 150.0 + lt * lt;
    final dmgMul = math.min(4.0, 1.0 + time / 400.0 + lt * lt * 0.3);
    final spdMul = 1.0 + math.min(0.35, time / 600.0);
    double hp = 20;
    double speed = 30;
    double radius = 5.5;
    double dmg = 7;
    int xpv = 1;
    switch (t) {
      case EnemyType.slime:
        hp = 22 * hpMul;
        speed = 34;
        radius = 5.5;
        dmg = 6;
        xpv = 1;
        break;
      case EnemyType.bat:
        hp = 12 * hpMul;
        speed = 62 * (0.9 + rng.nextDouble() * 0.2);
        radius = 4.5;
        dmg = 6;
        xpv = 1;
        break;
      case EnemyType.brute:
        hp = 110 * hpMul;
        speed = 24;
        radius = 8;
        dmg = 12;
        xpv = 4;
        break;
      case EnemyType.archer:
        hp = 26 * hpMul;
        speed = 28;
        radius = 5.5;
        dmg = 9;
        xpv = 2;
        break;
      case EnemyType.boss:
        hp = 450 * (1.0 + time / 200.0) * (1.0 + 0.5 * bossCount);
        speed = 22;
        radius = 14;
        dmg = 18;
        xpv = 20;
        break;
    }
    if (elite && t != EnemyType.boss) {
      hp *= 3.5;
      dmg *= 1.4;
      speed *= 1.1;
      radius *= 1.25;
      xpv *= 3;
    }
    return Enemy(
      type: t,
      pos: at ?? _spawnPos(),
      hp: hp,
      maxHp: hp,
      speed: speed * spdMul,
      radius: radius,
      damage: dmg * (t == EnemyType.boss ? math.min(dmgMul, 2.5) : dmgMul),
      xp: xpv,
      shootCd: 1.0 + rng.nextDouble() * 2.0,
      phase: rng.nextDouble() * 6.28,
      elite: elite,
    );
  }

  void _enemyBullet(Offset from, Offset dir, double dmg, double spd) {
    bullets.add(Bullet(
      pos: from,
      vel: dir * spd,
      damage: dmg,
      life: 4,
      radius: 2.5,
      pierce: 0,
      crit: false,
      enemy: true,
    ));
  }

  void _updateEnemies(double dt) {
    for (final e in enemies) {
      if (e.dead) continue;
      e.flash = math.max(0.0, e.flash - dt);
      final d = pos - e.pos;
      final dist = math.max(0.001, d.distance);
      final dir = d / dist;
      Offset v = Offset.zero;
      switch (e.type) {
        case EnemyType.slime:
        case EnemyType.brute:
          v = dir * e.speed;
          break;
        case EnemyType.bat:
          e.phase += dt * 6;
          final perp = Offset(-dir.dy, dir.dx);
          v = dir * e.speed + perp * (math.sin(e.phase) * 30);
          break;
        case EnemyType.archer:
          if (dist > 105) {
            v = dir * e.speed;
          } else if (dist < 80) {
            v = dir * (-e.speed);
          }
          e.shootCd -= dt;
          if (e.shootCd <= 0 && dist < 150) {
            e.shootCd = 2.0 + rng.nextDouble();
            _enemyBullet(e.pos, dir, e.damage * 0.8, 65);
          }
          break;
        case EnemyType.boss:
          v = dir * e.speed;
          e.shootCd -= dt;
          if (e.shootCd <= 0) {
            e.shootCd = 4.0;
            final n = 8 + 2 * math.min(bossCount, 4);
            for (int i = 0; i < n; i++) {
              final a = i * math.pi * 2 / n + time;
              _enemyBullet(e.pos, Offset(math.cos(a), math.sin(a)), e.damage * 0.4, 55);
            }
          }
          break;
      }
      if (e.slow > 0) {
        e.slow = math.max(0.0, e.slow - dt);
        v = v * (e.type == EnemyType.boss ? 0.7 : 0.45);
      }
      e.pos = e.pos + (v + e.knock) * dt;
      e.knock = e.knock * math.max(0.0, 1.0 - dt * 8);
      e.pos = Offset(_cl(e.pos.dx, 4, worldW - 4), _cl(e.pos.dy, 4, worldH - 4));

      if (dist < e.radius + 6) {
        if (invuln <= 0) {
          e.knock = dir * -70;
        }
        _hurtPlayer(e.damage);
      }
    }

    // فصل الأعداء عن بعضهم
    final n = enemies.length;
    for (int i = 0; i < n; i++) {
      final a = enemies[i];
      for (int j = i + 1; j < n; j++) {
        final b = enemies[j];
        final dx = b.pos.dx - a.pos.dx;
        final dy = b.pos.dy - a.pos.dy;
        final minD = (a.radius + b.radius) * 0.9;
        final d2 = dx * dx + dy * dy;
        if (d2 < minD * minD && d2 > 0.0001) {
          final d = math.sqrt(d2);
          final push = (minD - d) * 0.5;
          final off = Offset(dx / d * push, dy / d * push);
          a.pos = a.pos - off;
          b.pos = b.pos + off;
        }
      }
    }
  }

  void _hurtPlayer(double dmg) {
    if (invuln > 0 || state != GameState.playing) return;
    if (shieldCharges > 0) {
      shieldCharges -= 1;
      invuln = 0.8;
      _burst(pos, const Color(0xFF5CE1E6), 10, 70);
      _addText(pos + const Offset(0, -10), 'درع!', const Color(0xFF5CE1E6));
      return;
    }
    final eff = dmg * (1.0 - stats.armor);
    stats.hp -= eff;
    invuln = 0.8;
    shake = 0.25;
    _burst(pos, const Color(0xFFFF4D4D), 8, 60);
    _addText(pos + const Offset(0, -10), '-${eff.round()}', const Color(0xFFFF6B6B));
    HapticFeedback.lightImpact();
  }

  // ---------------------------------------------------------------- الرصاص

  void _homing(Bullet b, double dt) {
    final reach = 50.0 + stats.homing * 30.0;
    Enemy? target;
    double best = reach * reach;
    for (final e in enemies) {
      if (e.dead || b.hit.contains(e)) continue;
      final dx = e.pos.dx - b.pos.dx;
      final dy = e.pos.dy - b.pos.dy;
      final d2 = dx * dx + dy * dy;
      if (d2 < best) {
        best = d2;
        target = e;
      }
    }
    if (target == null) return;
    final want = target.pos - b.pos;
    final wl = want.distance;
    final sp = b.vel.distance;
    if (wl < 0.01 || sp < 0.01) return;
    final cur = b.vel / sp;
    final tgt = want / wl;
    final k = math.min(1.0, dt * (3.0 + stats.homing * 2.0));
    final nd = cur + (tgt - cur) * k;
    final nl = nd.distance;
    if (nl > 0.001) b.vel = nd / nl * sp;
  }

  void _updateBullets(double dt) {
    for (final b in bullets) {
      if (!b.enemy && stats.homing > 0) _homing(b, dt);
      b.pos = b.pos + b.vel * dt;
      b.life -= dt;
      if (b.pos.dx < 0 || b.pos.dx > worldW || b.pos.dy < 0 || b.pos.dy > worldH) {
        b.life = 0;
      }
      if (b.life <= 0) continue;

      if (b.enemy) {
        if ((b.pos - pos).distance < b.radius + 5) {
          _hurtPlayer(b.damage);
          b.life = 0;
        }
        continue;
      }

      for (final e in enemies) {
        if (e.dead || b.hit.contains(e)) continue;
        final r = e.radius + b.radius;
        final dx = e.pos.dx - b.pos.dx;
        final dy = e.pos.dy - b.pos.dy;
        if (dx * dx + dy * dy <= r * r) {
          b.hit.add(e);
          _damageEnemy(e, b.damage, b.crit, b.vel);
          if (stats.splash > 0) _splash(b.pos, e, b.damage);
          if (b.pierce <= 0) {
            b.life = 0;
            break;
          } else {
            b.pierce -= 1;
          }
        }
      }
    }
    bullets.removeWhere((b) => b.life <= 0);
    enemies.removeWhere((e) => e.dead);
  }

  void _splash(Offset at, Enemy origin, double dmg) {
    final r = stats.splash;
    for (final e in enemies) {
      if (e.dead || identical(e, origin)) continue;
      final dx = e.pos.dx - at.dx;
      final dy = e.pos.dy - at.dy;
      final rr = r + e.radius;
      if (dx * dx + dy * dy <= rr * rr) {
        _damageEnemy(e, dmg * 0.5, false, Offset.zero);
      }
    }
    _burst(at, const Color(0xFFFF9F43), 6, 70);
  }

  void _damageEnemy(Enemy e, double dmg, bool crit, Offset vel) {
    e.hp -= dmg;
    e.flash = 0.08;
    if (e.type != EnemyType.boss && vel != Offset.zero) {
      e.knock = e.knock + vel / vel.distance * 35;
    }
    if (crit) {
      _addText(e.pos + Offset(0, -e.radius - 4), dmg.round().toString(), const Color(0xFFFFD93D));
    }
    if (e.hp <= 0 && !e.dead) {
      _kill(e);
    }
  }

  void _kill(Enemy e) {
    e.dead = true;
    kills += 1;
    xp += e.xp;
    if (stats.lifesteal > 0) {
      stats.hp = math.min(stats.maxHp, stats.hp + stats.lifesteal);
    }
    _burst(e.pos, _enemyColor(e.type), e.type == EnemyType.boss ? 30 : 10, 90);
    _addText(e.pos + Offset(0, -e.radius), '+${e.xp}', const Color(0xFF5CE1E6));
    if (e.type == EnemyType.boss) shake = 0.6;
    if (xp >= xpNeed && state == GameState.playing) {
      _levelUp();
    }
  }

  Color _enemyColor(EnemyType t) {
    switch (t) {
      case EnemyType.slime:
        return const Color(0xFF59C94B);
      case EnemyType.bat:
        return const Color(0xFF8E4FD1);
      case EnemyType.brute:
        return const Color(0xFFD9534F);
      case EnemyType.archer:
        return const Color(0xFF2E9E57);
      case EnemyType.boss:
        return const Color(0xFF8E44AD);
    }
  }

  // ---------------------------------------------------------------- المستويات والتعزيزات

  void _levelUp() {
    xp -= xpNeed;
    level += 1;
    stats.hp = math.min(stats.maxHp, stats.hp + stats.maxHp * 0.25);
    xpNeed = _needFor(level);
    choices = _rollChoices();
    state = GameState.levelUp;
    moveId = null;
    aimId = null;
    HapticFeedback.mediumImpact();
  }

  List<UpgradeDef> _rollChoices() {
    final pool = <UpgradeDef>[];
    for (final u in kUpgrades) {
      if (upgradeLevel(u.id) < u.maxLevel) pool.add(u);
    }
    pool.shuffle(rng);
    final result = <UpgradeDef>[];
    for (final u in pool) {
      if (result.length >= 3) break;
      result.add(u);
    }
    while (result.length < 3) {
      result.add(kHealDef);
    }
    return result;
  }

  void choose(int i) {
    if (state != GameState.levelUp) return;
    if (i < 0 || i >= choices.length) return;
    final def = choices[i];
    _apply(def.id);
    if (def.maxLevel > 0) {
      levels[def.id] = upgradeLevel(def.id) + 1;
    }
    state = GameState.playing;
    if (xp >= xpNeed) {
      _levelUp();
    }
    notifyListeners();
  }

  void _apply(String id) {
    switch (id) {
      case 'dmg':
        stats.damage *= 1.2;
        break;
      case 'rate':
        stats.fireRate *= 1.18;
        break;
      case 'multi':
        stats.shots += 1;
        break;
      case 'pierce':
        stats.pierce += 1;
        break;
      case 'speed':
        stats.speed *= 1.1;
        break;
      case 'hp':
        stats.maxHp += 30;
        stats.hp = math.min(stats.maxHp, stats.hp + 30);
        break;
      case 'regen':
        stats.regen += 1;
        break;
      case 'crit':
        stats.crit += 0.12;
        break;
      case 'range':
        stats.range *= 1.2;
        break;
      case 'bspeed':
        stats.bulletSpeed *= 1.2;
        break;
      case 'vamp':
        stats.lifesteal += 1;
        break;
      case 'boom':
        stats.splash += 12;
        break;
      case 'armor':
        stats.armor = math.min(0.6, stats.armor + 0.1);
        break;
      case 'lightning':
        stats.lightning += 1;
        break;
      case 'aura':
        stats.aura += 1;
        break;
      case 'meteor':
        stats.meteor += 1;
        break;
      case 'orbs':
        stats.orbs += 1;
        break;
      case 'frost':
        stats.frost += 1;
        break;
      case 'shield':
        stats.shieldMax += 1;
        shieldCharges += 1;
        break;
      case 'homing':
        stats.homing += 1;
        break;
      case 'heal':
        stats.hp = math.min(stats.maxHp, stats.hp + stats.maxHp * 0.5);
        break;
      default:
        break;
    }
  }

  // ---------------------------------------------------------------- السحر

  List<Enemy> _enemiesNear(Offset c, double r) {
    final out = <Enemy>[];
    final r2 = r * r;
    for (final e in enemies) {
      if (e.dead) continue;
      final dx = e.pos.dx - c.dx;
      final dy = e.pos.dy - c.dy;
      if (dx * dx + dy * dy <= r2) out.add(e);
    }
    return out;
  }

  void _updateMagic(double dt) {
    final pending = <Fx>[];
    orbAngle += dt * 3.2;

    // الدرع السحري: يتجدد شحنة كل 8 ثوانٍ
    if (stats.shieldMax > 0) {
      if (shieldCharges < stats.shieldMax) {
        shieldTimer += dt;
        if (shieldTimer >= 8) {
          shieldTimer = 0;
          shieldCharges += 1;
        }
      } else {
        shieldTimer = 0;
      }
    }

    // الصاعقة
    if (stats.lightning > 0) {
      lightningCd -= dt;
      if (lightningCd <= 0) {
        final l = stats.lightning;
        lightningCd = math.max(0.8, 2.6 - l * 0.3);
        final strikes = 1 + l ~/ 2;
        final targets = _enemiesNear(pos, 170);
        targets.shuffle(rng);
        for (int i = 0; i < strikes && i < targets.length; i++) {
          final e = targets[i];
          pending.add(Fx(
            kind: 0,
            pos: Offset(e.pos.dx, e.pos.dy - 70),
            endPos: e.pos,
            life: 0.22,
            radius: 0,
            color: const Color(0xFFFFF176),
          ));
          _burst(e.pos, const Color(0xFFFFF176), 6, 70);
          _damageEnemy(e, stats.damage * (2.0 + 0.6 * l), false, Offset.zero);
        }
      }
    }

    // هالة النار
    if (stats.aura > 0) {
      auraTick -= dt;
      if (auraTick <= 0) {
        auraTick = 0.4;
        final r = 24.0 + stats.aura * 7.0;
        final dmg = stats.damage * (0.25 + 0.1 * stats.aura);
        for (final e in _enemiesNear(pos, r)) {
          _damageEnemy(e, dmg, false, Offset.zero);
        }
      }
    }

    // النيزك
    if (stats.meteor > 0) {
      meteorCd -= dt;
      if (meteorCd <= 0) {
        final l = stats.meteor;
        meteorCd = math.max(1.2, 4.0 - 0.45 * l);
        final count = 1 + l ~/ 3;
        final targets = _enemiesNear(pos, 200);
        targets.shuffle(rng);
        for (int i = 0; i < count; i++) {
          Offset at;
          if (i < targets.length) {
            at = targets[i].pos;
          } else {
            final a = rng.nextDouble() * math.pi * 2;
            at = pos + Offset(math.cos(a), math.sin(a)) * (30 + rng.nextDouble() * 60);
          }
          at = Offset(_cl(at.dx, 8, worldW - 8), _cl(at.dy, 8, worldH - 8));
          pending.add(Fx(
            kind: 2,
            pos: at,
            life: 0.8,
            radius: 28.0 + 3.0 * l,
            damage: stats.damage * (4.0 + l),
          ));
        }
      }
    }

    // عاصفة الجليد
    if (stats.frost > 0) {
      frostCd -= dt;
      if (frostCd <= 0) {
        final l = stats.frost;
        frostCd = math.max(3.5, 8.0 - 0.8 * l);
        final r = 70.0 + 10.0 * l;
        pending.add(Fx(
          kind: 1,
          pos: pos,
          life: 0.5,
          radius: r,
          color: const Color(0xFF70E1F5),
        ));
        for (final e in _enemiesNear(pos, r)) {
          e.slow = 2.0 + 0.4 * l;
          _damageEnemy(e, stats.damage * (1.0 + 0.4 * l), false, Offset.zero);
        }
      }
    }

    // الكرات السحرية
    if (stats.orbs > 0) {
      final n = stats.orbs;
      const orbitR = 24.0;
      for (int i = 0; i < n; i++) {
        final a = orbAngle + i * (math.pi * 2 / n);
        final op = pos + Offset(math.cos(a), math.sin(a)) * orbitR;
        for (final e in enemies) {
          if (e.dead) continue;
          e.orbCd = math.max(0.0, e.orbCd - dt / n);
          final dx = e.pos.dx - op.dx;
          final dy = e.pos.dy - op.dy;
          final rr = e.radius + 4.0;
          if (e.orbCd <= 0 && dx * dx + dy * dy <= rr * rr) {
            e.orbCd = 0.5;
            _damageEnemy(e, stats.damage * 0.8, false, Offset(dx, dy));
          }
        }
        for (final b in bullets) {
          if (!b.enemy || b.life <= 0) continue;
          if ((b.pos - op).distance < 6.5) {
            b.life = 0;
            _burst(b.pos, const Color(0xFFC77DFF), 4, 40);
          }
        }
      }
    }

    // تحديث المؤثرات (والنيازك تنفجر عند انتهاء مدتها)
    for (final fx in fxs) {
      fx.life -= dt;
      if (fx.kind == 2 && fx.life <= 0) {
        for (final e in _enemiesNear(fx.pos, fx.radius)) {
          _damageEnemy(e, fx.damage, false, Offset.zero);
        }
        _burst(fx.pos, const Color(0xFFFF9F43), 14, 100);
        shake = math.max(shake, 0.12);
        pending.add(Fx(
          kind: 1,
          pos: fx.pos,
          life: 0.35,
          radius: fx.radius,
          color: const Color(0xFFFF9F43),
        ));
      }
    }
    fxs.removeWhere((f) => f.life <= 0);
    fxs.addAll(pending);
  }

  // ---------------------------------------------------------------- المؤثرات

  void _burst(Offset at, Color color, int n, double speed) {
    for (int i = 0; i < n; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final sp = speed * (0.3 + rng.nextDouble() * 0.7);
      particles.add(Particle(
        pos: at,
        vel: Offset(math.cos(a), math.sin(a)) * sp,
        life: 0.35 + rng.nextDouble() * 0.25,
        maxLife: 0.6,
        size: 1.5 + rng.nextDouble() * 1.5,
        color: color,
      ));
    }
    if (particles.length > 260) {
      particles.removeRange(0, particles.length - 260);
    }
  }

  void _addText(Offset at, String s, Color c) {
    if (texts.length >= 18) return;
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: c,
          fontSize: 13,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Color(0xFF000000), offset: Offset(1, 1))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    texts.add(FloatText(pos: at, life: 0.7, tp: tp));
  }

  void _updateFx(double dt) {
    for (final p in particles) {
      p.pos = p.pos + p.vel * dt;
      p.vel = p.vel * math.max(0.0, 1.0 - dt * 4);
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0);
    for (final t in texts) {
      t.pos = t.pos + Offset(0, -22 * dt);
      t.life -= dt;
    }
    texts.removeWhere((t) => t.life <= 0);
    if (shake > 0) shake = math.max(0.0, shake - dt);
  }

  void _updateCamera() {
    final vw = viewW;
    final tx = pos.dx - vw / 2;
    final ty = pos.dy - viewH / 2;
    final cx = vw >= worldW ? (worldW - vw) / 2 : _cl(tx, 0, worldW - vw);
    final cy = _cl(ty, 0, worldH - viewH);
    camera = Offset(cx, cy);
    if (shake > 0) {
      shakeOffset = Offset(
        (rng.nextDouble() - 0.5) * shake * 10,
        (rng.nextDouble() - 0.5) * shake * 10,
      );
    } else {
      shakeOffset = Offset.zero;
    }
  }
}
