import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/text.dart' show TextPaint;
import 'package:flutter/material.dart';

import 'data.dart';
import 'painter.dart';
import 'tug_game.dart';

/// Yeniden başlatmada temizlenecek bileşenleri işaretler.
mixin Transient on Component {}

/// Vurulabilen her şey: askerler ve üsler.
abstract class Hittable {
  Team get team;
  bool get alive;
  Vector2 get hitPoint;
  void hit(double damage, {bool bySpecial = false});
}

Color _withAlpha(Color c, double a) =>
    c.withAlpha((a.clamp(0.0, 1.0) * 255).round());

// -----------------------------------------------------------------------------
// Arka plan

class SkyBackground extends Component {
  SkyBackground() : super(priority: -10);

  final Paint _sky = Paint()
    ..shader = ui.Gradient.linear(
      Offset.zero,
      const Offset(0, kGroundY),
      const [Color(0xFF9CC9E3), Color(0xFFF6E2BC)],
    );

  final Paint _ground = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, kGroundY),
      const Offset(0, kH),
      const [Color(0xFFB89A5C), Color(0xFF8E7240)],
    );

  static const List<List<double>> _peaks = [
    [90, 330],
    [180, 400],
    [290, 300],
    [400, 390],
    [520, 320],
    [640, 410],
    [760, 310],
    [880, 395],
    [1000, 335],
    [1120, 405],
    [1220, 340],
    [1280, 380],
  ];

  @override
  void render(Canvas canvas) {
    // Ekran sarsıntısında kenarlar boş görünmesin diye arka plan taşar.
    canvas.drawRect(
        const Rect.fromLTWH(-40, -40, kW + 80, kGroundY + 40), _sky);

    // Güneş ve hâlesi
    canvas.drawCircle(
        const Offset(980, 150), 90, Paint()..color = const Color(0x33FFE6A3));
    canvas.drawCircle(
        const Offset(980, 150), 52, Paint()..color = const Color(0xFFF7C35F));

    // Uzak dağlar
    final ridge = Path()..moveTo(-40, 340);
    for (var x = -40.0; x <= kW + 40; x += 14) {
      ridge.lineTo(
          x, 314 + 36 * sin(x / 88) + 20 * sin(x / 44) + 8 * sin(x / 17));
    }
    ridge
      ..lineTo(kW + 40, kGroundY)
      ..lineTo(-40, kGroundY)
      ..close();
    canvas.drawPath(ridge, Paint()..color = const Color(0xffb6bfc1));
    final mountains = Path()..moveTo(0, 430);
    for (final p in _peaks) {
      mountains.lineTo(p[0], p[1]);
    }
    mountains
      ..lineTo(kW, kGroundY)
      ..lineTo(0, kGroundY)
      ..close();
    canvas.drawPath(mountains, Paint()..color = const Color(0xFF9FA9B8));

    // Karlı zirveler
    for (var i = 0; i < _peaks.length - 1; i += 2) {
      final p = _peaks[i];
      final slope = Path()
        ..moveTo(p[0], p[1])
        ..lineTo(_peaks[i + 1][0], _peaks[i + 1][1])
        ..lineTo(p[0] + 42, _peaks[i + 1][1] + 15)
        ..lineTo(p[0] + 18, p[1] + 35)
        ..close();
      canvas.drawPath(slope, Paint()..color = const Color(0xff909faa));
    }
    final snow = Paint()..color = const Color(0xFFE9EEF3);
    for (final p in [_peaks[2], _peaks[6]]) {
      final s = Path()
        ..moveTo(p[0], p[1])
        ..lineTo(p[0] - 22, p[1] + 26)
        ..lineTo(p[0] - 6, p[1] + 20)
        ..lineTo(p[0] + 4, p[1] + 28)
        ..lineTo(p[0] + 20, p[1] + 22)
        ..close();
      canvas.drawPath(s, snow);
    }

    // Tepeler (iki katman)
    final hillsBack = Path()
      ..moveTo(0, 470)
      ..quadraticBezierTo(220, 400, 440, 455)
      ..quadraticBezierTo(660, 390, 880, 450)
      ..quadraticBezierTo(1080, 405, 1280, 455)
      ..lineTo(kW, kGroundY)
      ..lineTo(0, kGroundY)
      ..close();
    canvas.drawPath(hillsBack, Paint()..color = const Color(0xFFC9B37F));
    final hillsFront = Path()
      ..moveTo(0, 530)
      ..quadraticBezierTo(300, 480, 620, 525)
      ..quadraticBezierTo(950, 480, 1280, 520)
      ..lineTo(kW, kGroundY)
      ..lineTo(0, kGroundY)
      ..close();
    canvas.drawPath(hillsFront, Paint()..color = const Color(0xFFB59B62));

    // Zemin: uzak taraf açık, yakın taraf koyu (perspektif hissi)
    canvas.drawRect(
        const Rect.fromLTWH(-40, kGroundY - 8, kW + 80, kH - kGroundY + 48),
        _ground);
    canvas.drawRect(const Rect.fromLTWH(-40, kGroundY - 8, kW + 80, 4),
        Paint()..color = const Color(0xFF8C7140));

    // Savaş yolu: sıraların üzerinde aşınmış toprak şerit
    final road = Path()
      ..moveTo(-40, kRowY[0] - 10)
      ..lineTo(kW + 40, kRowY[0] - 10)
      ..lineTo(kW + 40, kRowY[2] + 12)
      ..lineTo(-40, kRowY[2] + 12)
      ..close();
    canvas.drawPath(road, Paint()..color = const Color(0x33E8D3A6));
    // Teker izleri: uzakta ince, yakında kalın
    for (var r = 0; r < kRows; r++) {
      canvas.drawLine(
        Offset(-40, kRowY[r] + 3),
        Offset(kW + 40, kRowY[r] + 3),
        Paint()
          ..color = const Color(0x228C7140)
          ..strokeWidth = 1.5 + r,
      );
    }

    // Çimen ve taşlar: aşağıdakiler (yakın) daha büyük
    final grass = Paint()
      ..color = const Color(0xFF7E8C3E)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 70; i++) {
      final x = (i * 157.0) % kW;
      final y = kGroundY + 2 + (i * 53.0) % 108;
      final k = 0.6 + (y - kGroundY) / 110;
      grass.strokeWidth = 1.5 * k;
      canvas.drawLine(Offset(x, y), Offset(x - 3 * k, y - 8 * k), grass);
      canvas.drawLine(
          Offset(x + 2 * k, y), Offset(x + 4 * k, y - 10 * k), grass);
    }
    final rock = Paint()..color = const Color(0xFF8A7A62);
    final rockTop = Paint()..color = const Color(0xFFA2927A);
    for (var i = 0; i < 14; i++) {
      final x = (i * 233.0 + 60) % kW;
      final y = kGroundY + 6 + (i * 71.0) % 104;
      final k = 0.6 + (y - kGroundY) / 110;
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 16 * k, height: 8 * k),
          rock);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x - 2 * k, y - 2 * k),
              width: 9 * k,
              height: 4 * k),
          rockTop);
    }
  }
}

class Clouds extends Component {
  Clouds() : super(priority: -9);

  // x, y, ölçek, hız
  final List<List<double>> _clouds = [
    [100, 90, 1.0, 8],
    [420, 150, 0.7, 5],
    [760, 70, 1.2, 10],
    [1100, 200, 0.6, 4],
    [1350, 120, 0.9, 7],
  ];

  @override
  void update(double dt) {
    for (final c in _clouds) {
      c[0] += c[3] * dt;
      if (c[0] > kW + 120) c[0] = -120;
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xE6FFFFFF);
    for (final c in _clouds) {
      canvas.save();
      canvas.translate(c[0], c[1]);
      canvas.scale(c[2]);
      canvas.drawCircle(const Offset(-30, 8), 22, paint);
      canvas.drawCircle(const Offset(0, -4), 30, paint);
      canvas.drawCircle(const Offset(32, 6), 24, paint);
      canvas.drawRRect(
        RRect.fromLTRBR(-52, 4, 56, 28, const Radius.circular(12)),
        paint,
      );
      canvas.restore();
    }
  }
}

// -----------------------------------------------------------------------------
// Üs

class Base extends PositionComponent
    with HasGameReference<TugGame>
    implements Hittable {
  Base(this.team)
      : super(
          position: Vector2(
              team == Team.player ? 0.0 : kW - kBaseW, kGroundY - kBaseH),
          size: Vector2(kBaseW, kBaseH),
          priority: 1,
        );

  @override
  final Team team;
  double maxHp = 2000;
  double hp = 2000;
  double _shake = 0;

  // Hacimli bina çizimi pahalı (birkaç kopya üst üste); çağ değişene kadar önbellekte tutulur.
  ui.Picture? _pic;
  int _picEra = -1;

  double get frontX => team == Team.player ? kBaseW : kW - kBaseW;

  @override
  bool get alive => hp > 0;

  @override
  Vector2 get hitPoint => Vector2(frontX - team.dir * 30, kGroundY - 80);

  void reset() {
    maxHp = 2000;
    hp = maxHp;
  }

  @override
  void hit(double damage, {bool bySpecial = false}) {
    if (!alive || game.isOver) return;
    hp = max(0, hp - damage);
    _shake = 0.15;
    if (damage >= 50) game.feedback(FeedbackTier.small);
    if (hp <= 0) game.onBaseDestroyed(team);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_shake > 0) _shake = max(0, _shake - dt);
  }

  @override
  void render(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(kBaseW / 2, kBaseH),
          width: kBaseW + 20,
          height: 16),
      Paint()..color = const Color(0x33000000),
    );
    final era = game.sideOf(team).era;
    if (_pic == null || _picEra != era) {
      _pic?.dispose();
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.save();
      c.translate(team == Team.player ? kBaseW - 16 : -40, kBaseH * 0.54);
      c.scale(0.38);
      c.saveLayer(const Rect.fromLTRB(-40, -40, 220, kBaseH + 20),
          Paint()..color = const Color(0x99ffffff));
      drawBase(c, enemy: team == Team.enemy, era: era);
      c.restore();
      c.restore();
      drawExtruded(c, () => drawBase(c, enemy: team == Team.enemy, era: era, showBanner: false));
      _pic = rec.endRecording();
      _picEra = era;
    }
    canvas.save();
    if (_shake > 0) canvas.translate(sin(_shake * 90) * 2, 0);
    canvas.drawPicture(_pic!);
    if (team == Team.enemy && game.captureProgress < 0.7) {
      final t = game.captureProgress / 0.7;
      final y = 12.0 - era * 18 + t * 34;
      final banner = Path()..moveTo(78,y)..lineTo(48,y)..lineTo(56,y+10)
        ..lineTo(48,y+20)..lineTo(78,y+20)..close();
      canvas.drawPath(banner, Paint()..color = _withAlpha(kEnemyTrim,1-t));
    }
    if (team == Team.enemy && game.captureProgress > 0) {
      final t = game.captureProgress;
      final y = 120.0 - era * 18 - 70 - 52 * t;
      const x = 98.0;
      canvas.drawLine(
          Offset(x, y - 3),
          Offset(x, kBaseH - 45),
          Paint()
            ..color = const Color(0xff775230)
            ..strokeWidth = 3);
      final flag = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 12, y - 5, x + 24, y)
        ..lineTo(x + 40, y + 3)
        ..lineTo(x + 31, y + 10)
        ..lineTo(x + 39, y + 18)
        ..quadraticBezierTo(x + 18, y + 10, x, y + 18)
        ..close();
      canvas.drawPath(flag, Paint()..color = const Color(0xffab352d));
      canvas.drawCircle(
          Offset(x + 12, y + 7), 4, Paint()..color = const Color(0xffffd894));
    }
    canvas.restore();

    // Can çubuğu
    const w = 120.0;
    final left = (kBaseW - w) / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(
          left - 2, -32, left + w + 2, -20, const Radius.circular(4)),
      Paint()..color = const Color(0xCC1E1A16),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
          left, -30, left + w * (hp / maxHp), -22, const Radius.circular(3)),
      Paint()
        ..color = team == Team.player
            ? const Color(0xFF4CAF50)
            : const Color(0xFFE24B4A),
    );
  }
}

// -----------------------------------------------------------------------------
// Asker

class Unit extends PositionComponent
    with HasGameReference<TugGame>, Transient
    implements Hittable {
  Unit({required this.def, required this.team, required double x, this.row = 1})
      : hp = def.hp,
        super(
          position: Vector2(x, kRowY[row]),
          size: (def.mounted ? Vector2(56, 76) : Vector2(26, 52))
            ..scale(kUnitScale * kRowScale[row]),
          anchor: Anchor.bottomCenter,
          // Arka sıra önce çizilir, ön sıra üstte kalır.
          priority: 3 + row,
        );

  final UnitDef def;

  /// Derinlik sırası (0 arka, 1 orta, 2 ön).
  final int row;
  @override
  final Team team;
  double hp;
  bool _alive = true;
  bool killedBySpecial = false;
  double _t = 0;
  double _cd = 0.3;
  double _attackAnim = 0;
  double _flash = 0;
  bool _moving = false;
  double _deathT = 0;

  double get halfW => size.x / 2;

  /// Düşmana bu kadar yaklaşınca durur (yakın dövüş menzilinden büyük olmamalı).
  static const double _contactRange = 6;
  static const double _popTime = 0.2;

  @override
  bool get alive => _alive;

  @override
  Vector2 get hitPoint => Vector2(position.x, position.y - size.y * 0.55);

  @override
  void onMount() {
    super.onMount();
    game.world.add(DustPuff(Vector2(position.x, position.y), big: def.mounted));
  }

  @override
  void hit(double damage, {bool bySpecial = false}) {
    if (!_alive) return;
    hp -= damage;
    _flash = 0.12;
    if (hp <= 0) {
      _alive = false;
      killedBySpecial = bySpecial;
      game.world.add(DustPuff(Vector2(position.x, position.y), big: true));
      game.onUnitKilled(this);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_flash > 0) _flash = max(0, _flash - dt);
    if (!_alive) {
      _deathT += dt;
      if (_deathT > 0.5) removeFromParent();
      return;
    }
    _cd -= dt;
    if (_attackAnim > 0) _attackAnim = max(0, _attackAnim - dt / 0.3);

    // Saldırı ve yürüme birbirinden bağımsız: menzildeki hedefe ateş eder,
    // ama düşmanla burun buruna gelmediği ve önü boş olduğu sürece ilerler.
    // Böylece okçular da öndeki askerin arkasına kadar sokulur.
    final target = game.findTarget(this);
    if (target != null) {
      if (_cd <= 0) {
        _cd = def.attackCooldown;
        _attackAnim = 1;
        final dmg = def.damage * game.dmgMult(team);
        if (def.isRanged) {
          game.world.add(Projectile(
            from:
                Vector2(position.x + team.dir * 16, position.y - size.y * 0.6),
            target: target,
            damage: dmg,
            kind: def.weapon == Weapon.musket ? ProjKind.ball : ProjKind.arrow,
          ));
        } else {
          target.hit(dmg);
          game.world.add(HitSpark(target.hitPoint));
        }
      }
    }
    final inContact =
        game.findTarget(this, min(def.range, _contactRange)) != null;
    final step = inContact
        ? 0.0
        : game.advanceDistance(this, def.speed * game.speedMult(team) * dt);
    _moving = step > 0;
    if (_moving) {
      position.x += team.dir * step;
    }
  }

  @override
  void render(Canvas canvas) {
    final saveCount = canvas.getSaveCount();
    canvas.save();
    canvas.translate(size.x / 2, size.y);

    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(0, -1), width: size.x * 0.9, height: 7),
      Paint()..color = const Color(0x33000000),
    );
    if (_moving && _alive) {
      final phase = (_t * 11 / pi) % 1;
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(
                  -team.dir * (size.x * 0.3 + phase * 9), -2 - phase * 4),
              width: (def.mounted ? 10 : 5) + phase * 6,
              height: 2 + phase * 3),
          Paint()
            ..color = _withAlpha(const Color(0xffb89969), (1 - phase) * 0.48));
    }
    if (_alive && game.sideOf(team).buffT > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: size.x + 14, height: 9),
        Paint()..color = const Color(0x99D9A441),
      );
    }

    if (!_alive) {
      final k = (1 - _deathT / 0.5).clamp(0.0, 1.0);
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(255, 255, 255, k));
      canvas.rotate(-team.dir * (1 - k) * 1.2);
    } else if (_flash > 0) {
      canvas.saveLayer(
        null,
        Paint()
          ..colorFilter =
              const ColorFilter.mode(Color(0xB3FFFFFF), BlendMode.srcATop),
      );
    }

    // Sahaya çıkışta kısa bir esneme (squash and stretch)
    if (_alive && _t < _popTime) {
      final k = easeOutBack(_t / _popTime);
      canvas.scale(1.3 + (1 - 1.3) * k, 0.7 + (1 - 0.7) * k);
    }
    canvas.scale(kUnitScale * kRowScale[row]);
    if (team == Team.enemy) canvas.scale(-1, 1);
    drawSoldier(canvas, def,
        enemy: team == Team.enemy, t: _t, moving: _moving, attack: _attackAnim);
    canvas.restoreToCount(saveCount);

    if (_alive && hp < def.hp) {
      final w = def.mounted ? 40.0 : 28.0;
      final left = (size.x - w) / 2;
      canvas.drawRect(Rect.fromLTWH(left, -7, w, 4),
          Paint()..color = const Color(0xAA000000));
      canvas.drawRect(
        Rect.fromLTWH(left, -7, w * (hp / def.hp).clamp(0.0, 1.0), 4),
        Paint()
          ..color = team == Team.player
              ? const Color(0xFF7CD67F)
              : const Color(0xFFFF7A7A),
      );
    }
  }
}

// -----------------------------------------------------------------------------
// Mermiler

/// Mermi türü: görünüşü, uçuş biçimi ve hızı.
enum ProjKind { arrow, fireArrow, stone, ball, bigBall, bomb }

class Projectile extends PositionComponent
    with HasGameReference<TugGame>, Transient {
  Projectile({
    required Vector2 from,
    required this.target,
    required this.damage,
    this.kind = ProjKind.arrow,
    this.splash = 0,
    this.bySpecial = false,
  })  : _start = from.clone(),
        super(position: from, priority: 5);

  final Hittable target;
  final double damage;
  final ProjKind kind;

  /// Alan hasarı yarıçapı. Çevredeki askerler hasarın %70'ini alır.
  final double splash;
  final bool bySpecial;
  final Vector2 _start;
  double _t = 0;
  double? _duration;
  double _angle = 0;

  bool get _straight => kind == ProjKind.ball || kind == ProjKind.bigBall;

  double get _arc => switch (kind) {
        ProjKind.stone => 0.45,
        ProjKind.bomb => 0.6,
        _ => 0.22,
      };

  double get _speed => switch (kind) {
        ProjKind.stone => 380.0,
        ProjKind.bomb => 360.0,
        _ => 520.0,
      };

  @override
  void update(double dt) {
    super.update(dt);
    if (!target.alive) {
      removeFromParent();
      return;
    }
    final to = target.hitPoint;

    if (_straight) {
      // Gülle: hızlı ve düz
      final d = to - position;
      final step = 900 * dt;
      if (d.length <= step) {
        _impact();
      } else {
        position.add(d.normalized()..scale(step));
      }
      return;
    }

    // Ok, taş, humbara: kavis çizerek uçar
    _duration ??= max(0.3, _start.distanceTo(to) / _speed);
    _t += dt;
    final p = (_t / _duration!).clamp(0.0, 1.0);
    final h = (_start.x - to.x).abs() * _arc;
    final nx = _start.x + (to.x - _start.x) * p;
    final ny = _start.y + (to.y - _start.y) * p - 4 * h * p * (1 - p);
    final dx = nx - position.x;
    final dy = ny - position.y;
    if (dx != 0 || dy != 0) _angle = atan2(dy, dx);
    position.setValues(nx, ny);
    if (p >= 1) _impact();
  }

  void _impact() {
    target.hit(damage, bySpecial: bySpecial);
    if (splash > 0) {
      for (final u in game.units.toList()) {
        if (identical(u, target) || u.team != target.team || !u.alive) continue;
        if ((u.position.x - position.x).abs() <= splash) {
          u.hit(damage * 0.7, bySpecial: bySpecial);
        }
      }
      game.world
          .add(Explosion(Vector2(position.x, position.y), radius: splash));
      game.feedback(FeedbackTier.medium);
    } else {
      if (kind == ProjKind.bigBall) game.feedback(FeedbackTier.small);
      game.world
          .add(HitSpark(position.clone(), small: kind != ProjKind.bigBall));
    }
    removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    switch (kind) {
      case ProjKind.ball:
      case ProjKind.bigBall:
        canvas.drawCircle(Offset.zero, kind == ProjKind.bigBall ? 6 : 3,
            Paint()..color = const Color(0xFF222222));
      case ProjKind.stone:
        canvas.drawCircle(
            Offset.zero, 5.5, Paint()..color = const Color(0xFF8A8A8A));
        canvas.drawCircle(
            Offset.zero,
            5.5,
            Paint()
              ..color = const Color(0x66000000)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);
      case ProjKind.bomb:
        canvas.drawCircle(
            Offset.zero, 6.5, Paint()..color = const Color(0xFF1A1A1A));
        canvas.drawCircle(
            const Offset(3, -6), 2.5, Paint()..color = const Color(0xFFFFB347));
      case ProjKind.arrow:
      case ProjKind.fireArrow:
        final shaft = Paint()
          ..color = const Color(0xFF5A3D27)
          ..strokeWidth = 2;
        final feather = Paint()
          ..color = const Color(0xFFE8E2D4)
          ..strokeWidth = 2;
        canvas.save();
        canvas.rotate(_angle);
        canvas.drawLine(const Offset(-16, 0), Offset.zero, shaft);
        canvas.drawLine(const Offset(-16, -3), const Offset(-12, 0), feather);
        canvas.drawLine(const Offset(-16, 3), const Offset(-12, 0), feather);
        if (kind == ProjKind.fireArrow) {
          canvas.drawCircle(
              Offset.zero, 4, Paint()..color = const Color(0xFFF08A24));
          canvas.drawCircle(
              Offset.zero, 2, Paint()..color = const Color(0xFFFFD166));
        }
        canvas.restore();
    }
  }
}

// -----------------------------------------------------------------------------
// Kule

double towerX(Team t) => t == Team.player ? 112.0 : kW - 112;

/// Katlı kulenin iskeleti. Kat sayısı ve çağ değiştikçe görünümü değişir.
class TowerFrame extends PositionComponent with HasGameReference<TugGame> {
  TowerFrame(this.team)
      : super(position: Vector2(towerX(team), kGroundY), priority: 2);

  final Team team;
  ui.Picture? _pic;
  int _key = -1;

  @override
  void render(Canvas canvas) {
    final s = game.sideOf(team);
    final key = s.era * 10 + s.slotCount;
    if (_pic == null || _key != key) {
      _pic?.dispose();
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      drawExtruded(c, () {
        c.save();
        if (team == Team.enemy) c.scale(-1, 1);
        drawTowerFrame(c,
            enemy: team == Team.enemy, era: s.era, floors: s.slotCount);
        c.restore();
      });
      _pic = rec.endRecording();
      _key = key;
    }
    canvas.drawPicture(_pic!);

  }
}

/// Kulenin bir katına yerleştirilmiş silah.
class TowerWeapon extends PositionComponent
    with HasGameReference<TugGame>, Transient {
  TowerWeapon({required this.team, required this.slot, required this.def})
      : super(
          position: Vector2(towerX(team), kGroundY + towerFloorY(slot)),
          priority: 2,
        );

  final Team team;
  final int slot;
  final TowerWeaponDef def;
  double _cd = 0.6;
  double _attack = 0;
  double _t = 0;

  ProjKind get _proj => switch (def.look) {
        WeaponLook.archer => ProjKind.arrow,
        WeaponLook.fireArcher => ProjKind.fireArrow,
        WeaponLook.crossbow => ProjKind.arrow,
        WeaponLook.catapult => ProjKind.stone,
        WeaponLook.cannon => ProjKind.bigBall,
        WeaponLook.mortar => ProjKind.bomb,
      };

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_attack > 0) _attack = max(0, _attack - dt / 0.4);
    _cd -= dt;
    if (_cd > 0) return;

    final front = game.baseOf(team).frontX;
    Unit? best;
    var bestD = double.infinity;
    for (final u in game.units) {
      if (u.team == team || !u.alive) continue;
      final d = (u.position.x - front) * team.dir;
      if (d >= -20 && d <= def.range && d < bestD) {
        best = u;
        bestD = d;
      }
    }
    if (best == null) {
      _cd = 0.2;
      return;
    }
    _cd = def.cooldown;
    _attack = 1;
    game.world.add(Projectile(
      from: Vector2(position.x + team.dir * 18, position.y - 22),
      target: best,
      damage: def.damage * game.dmgMult(team),
      kind: _proj,
      splash: def.splash,
    ));
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (team == Team.enemy) canvas.scale(-1, 1);
    drawTowerWeapon(canvas, def.look,
        enemy: team == Team.enemy, attack: _attack, t: _t);
    canvas.restore();
  }
}

// -----------------------------------------------------------------------------
// Özel güçler

class _Rider {
  _Rider({required this.x, required this.lane});

  double x;

  /// Derinlik sırası (kRowY indeksi).
  final int lane;

  /// Bu atlının vuracağı düşmanlar, yakından uzağa.
  final List<Unit> targets = [];
  double attack = 0;
}

/// Bozkır akını: dört atlı okçu üsten dörtnala çıkar. Çağrıldığı anda
/// sahadaki düşmanların en az [killFraction] kadarını (yukarı yuvarlanır)
/// rastgele seçer ve atlılara paylaştırır. Her ok seçilen hedefi kesin öldürür.
/// Atlılar düşman kalesinin önüne kadar gider, sonra geri döner.
class SteppeRaid extends Component with HasGameReference<TugGame>, Transient {
  SteppeRaid({required this.team, required this.targets}) : super(priority: 6);

  final Team team;
  final List<Unit> targets;
  final List<_Rider> _riders = [];
  double _t = 0;
  bool _returning = false;

  static const _riderCount = 4;
  static const _speed = 240.0;
  static const _shootRange = 230.0;

  @override
  void onMount() {
    super.onMount();
    targets.sort(
        (a, b) => ((a.position.x - b.position.x) * team.dir).sign.toInt());
    final startX = team == Team.player ? 40.0 : kW - 40;
    for (var i = 0; i < _riderCount; i++) {
      _riders
          .add(_Rider(x: startX - team.dir * i * 64, lane: i.isEven ? 2 : 1));
    }
    // Hedefler sırayla atlılara dağıtılır (yakındaki hedef öndeki atlıya).
    for (var i = 0; i < targets.length; i++) {
      _riders[i % _riderCount].targets.add(targets[i]);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    final dir = _returning ? -team.dir : team.dir;
    for (final r in _riders) {
      r.x += dir * _speed * dt;
      if (r.attack > 0) r.attack = max(0, r.attack - dt / 0.35);
      r.targets.removeWhere((u) => !u.alive);
      if (r.targets.isEmpty || r.attack > 0.5) continue;
      final tg = r.targets.first;
      final ahead = (tg.position.x - r.x) * team.dir;
      if (ahead <= _shootRange) {
        r.attack = 1;
        game.world.add(Projectile(
          from: Vector2(r.x + team.dir * 22,
              kRowY[r.lane] - 62 * kUnitScale * kRowScale[r.lane]),
          target: tg,
          // Kesin öldürür: hedefin kalan canından fazla hasar.
          damage: tg.hp + 1,
          bySpecial: true,
        ));
        r.targets.removeAt(0);
      }
    }

    if (!_returning) {
      // Düşman kalesinin önüne kadar git, sonra dön. Atış bekleyen atlı varsa
      // biraz daha bekler ki oklarını atabilsin.
      final limit = team == Team.player ? kW - kBaseW - 60 : kBaseW + 60;
      final atLimit = _riders.every((r) => (r.x - limit) * team.dir >= 0);
      final busy = _riders.any((r) => r.targets.isNotEmpty);
      if ((_riders.first.x - limit) * team.dir >= 0) {
        for (final r in _riders) {
          if ((r.x - limit) * team.dir > 0) r.x = limit;
        }
      }
      if (atLimit && !busy) _returning = true;
    } else {
      final home = team == Team.player ? -120.0 : kW + 120;
      if (_riders.every((r) => (r.x - home) * team.dir <= 0))
        removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final facing = _returning ? -team.dir : team.dir;
    for (var i = 0; i < _riders.length; i++) {
      final r = _riders[i];
      canvas.save();
      canvas.translate(r.x, kRowY[r.lane]);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -1), width: 70, height: 8),
        Paint()..color = const Color(0x33000000),
      );
      canvas.scale(kUnitScale * kRowScale[r.lane]);
      if (facing < 0) canvas.scale(-1, 1);
      drawSoldier(canvas, kRaiderDef,
          enemy: false, t: _t * 1.6 + i * 0.4, moving: true, attack: r.attack);
      canvas.restore();
    }
  }
}

/// Ok yağmuru: düşmanın en öndeki askerlerinin olduğu bölgeye yağar.
/// Bütün sahaya değil, yaklaşık 340 piksellik bir alana etki eder.
class ArrowRain extends Component with HasGameReference<TugGame>, Transient {
  ArrowRain({required this.team, required this.damage}) : super(priority: 6);

  final Team team;
  final double damage;
  double _t = 0;
  bool _done = false;
  double _x0 = 0;
  double _x1 = 0;

  static const _fall = 0.75;

  @override
  void onMount() {
    super.onMount();
    final foe = team.opponent;
    double? front;
    for (final u in game.units) {
      if (u.team != foe || !u.alive) continue;
      final x = u.position.x;
      if (front == null) {
        front = x;
      } else if (team == Team.player) {
        front = min(front, x);
      } else {
        front = max(front, x);
      }
    }
    final f = front ?? game.baseOf(foe).frontX;
    if (team == Team.player) {
      _x0 = f - 40;
      _x1 = f + 300;
    } else {
      _x0 = f - 300;
      _x1 = f + 40;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (!_done && _t >= _fall) {
      _done = true;
      game.feedback(FeedbackTier.medium);
      for (final u in game.units.toList()) {
        if (u.team != team &&
            u.alive &&
            u.position.x >= _x0 &&
            u.position.x <= _x1) {
          u.hit(damage, bySpecial: true);
        }
      }
    }
    if (_t > 1.1) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..color = team == Team.player
          ? const Color(0xFF3A2416)
          : const Color(0xFF1A171D)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final span = max(1.0, _x1 - _x0);
    for (var i = 0; i < 40; i++) {
      final x = _x0 + (i * 97.0) % span;
      final offset = (i * 37.0) % 140;
      final y =
          min(kRowY[i % kRows], -60 - offset + (_t / _fall) * (kGroundY + 60));
      final dx = team.dir * 7;
      canvas.drawLine(Offset(x - dx, y - 18), Offset(x, y), paint);
    }
  }
}

// -----------------------------------------------------------------------------
// Küçük efektler

/// Vuruş anında çıkan kıvılcım.
class HitSpark extends PositionComponent with Transient {
  HitSpark(Vector2 pos, {this.small = false})
      : super(position: pos, priority: 7);

  final bool small;
  double _t = 0;
  static const _life = 0.18;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_t > _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = _t / _life;
    final r1 = (small ? 4.0 : 6.0) + k * (small ? 6.0 : 10.0);
    final r2 = r1 + (small ? 4.0 : 7.0);
    final paint = Paint()
      ..color = _withAlpha(const Color(0xFFFFE9A8), 1 - k)
      ..strokeWidth = small ? 1.5 : 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3 + 0.3;
      canvas.drawLine(Offset(cos(a) * r1, sin(a) * r1),
          Offset(cos(a) * r2, sin(a) * r2), paint);
    }
  }
}

/// Asker sahaya çıkarken ya da düşerken kalkan toz.
class DustPuff extends PositionComponent with Transient {
  DustPuff(Vector2 pos, {this.big = false}) : super(position: pos, priority: 4);

  final bool big;
  double _t = 0;
  static const _life = 0.45;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_t > _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = _t / _life;
    final paint = Paint()
      ..color = _withAlpha(const Color(0xFFC8B08A), 0.7 * (1 - k));
    final spread = (big ? 30.0 : 18.0) * (0.4 + k);
    for (var i = 0; i < 5; i++) {
      final dx = (i - 2) * spread / 2;
      final dy = -k * 12 - (i.isEven ? 4 : 0);
      canvas.drawCircle(Offset(dx, dy), (big ? 8.0 : 6.0) * (0.6 + k), paint);
    }
  }
}

/// Taş, ateşli ok ve humbaranın alan hasarı patlaması.
class Explosion extends PositionComponent with Transient {
  Explosion(Vector2 pos, {required this.radius})
      : super(position: pos, priority: 7);

  final double radius;
  double _t = 0;
  static const _life = 0.4;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    if (_t > _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = _t / _life;
    final r = radius * (0.35 + 0.65 * k);
    canvas.drawCircle(Offset.zero, r,
        Paint()..color = _withAlpha(const Color(0xFFF08A24), 0.55 * (1 - k)));
    canvas.drawCircle(Offset.zero, r * 0.55,
        Paint()..color = _withAlpha(const Color(0xFFFFD166), 0.8 * (1 - k)));
    final dust = Paint()
      ..color = _withAlpha(const Color(0xFF8C7A5E), 0.5 * (1 - k));
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3;
      canvas.drawCircle(
          Offset(cos(a) * r * 0.9, sin(a) * r * 0.5), 6 + k * 6, dust);
    }
  }
}

class FloatingText extends TextComponent with Transient {
  FloatingText(String text, Vector2 pos, Color color)
      : super(
          text: text,
          position: pos,
          anchor: Anchor.bottomCenter,
          priority: 10,
          textRenderer: TextPaint(
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              shadows: const [Shadow(blurRadius: 3, color: Color(0xFF000000))],
            ),
          ),
        );

  double _life = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _life += dt;
    position.y -= 34 * dt;
    // Belirirken büyükten normale esneyerek oturur.
    scale.setAll(1.5 - 0.5 * easeOutBack(min(_life / 0.18, 1.0)));
    if (_life > 0.9) removeFromParent();
  }
}


