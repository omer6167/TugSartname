// Tüm çizimler kodla yapılıyor: hiç görsel dosyası yok, bu yüzden
// web indirme boyutuna neredeyse sıfır yük getiriyor.
import 'dart:math';
import 'dart:ui';

import 'data.dart';

const _skin = Color(0xFFF1C9A0);
const _skinEnemy = Color(0xFFD9B08C);
const _dark = Color(0xFF2B1B12);
const _boot = Color(0xFF4A2E1B);
const _wood = Color(0xFF6B3F1F);
const _steel = Color(0xFFB8C0C8);
const _gold = Color(0xFFD9A441);

const kEnemyCoat = Color(0xFF3B3346);
const kEnemyTrim = Color(0xFF9C2F2F);

Paint _fill(Color c) => Paint()..color = c;

/// Çizgi film görünümü için ince koyu kontur.
final Paint _outline = Paint()
  ..color = const Color(0x66000000)
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1.4;

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

/// Düz bir çizimi hacimli gösterir: arkasına koyulaştırılmış kopyaları
/// sağ-yukarı doğru kaydırarak üst üste çizer (eğik izdüşüm), sonra asıl
/// çizimi en öne koyar. Sonuç bir resim olarak önbelleğe alınmalıdır.
void drawExtruded(Canvas c, void Function() draw,
    {Offset depth = const Offset(10, -7), int steps = 5}) {
  c.saveLayer(
    null,
    Paint()
      ..colorFilter =
          const ColorFilter.mode(Color(0x99231A12), BlendMode.srcATop),
  );
  for (var i = steps; i >= 1; i--) {
    c.save();
    c.translate(depth.dx * i / steps, depth.dy * i / steps);
    draw();
    c.restore();
  }
  c.restore();
  draw();
}

/// Bir askeri çizer. Orijin ayak hizasının ortası, yüz sağa (+x) bakar.
/// [attack] 1'den 0'a inen saldırı animasyonu ilerlemesidir (0: saldırmıyor).
void drawSoldier(
  Canvas c,
  UnitDef d, {
  required bool enemy,
  required double t,
  required bool moving,
  required double attack,
}) {
  final coat = enemy ? kEnemyCoat : d.coat;
  final trim = enemy ? kEnemyTrim : d.trim;
  final hat = enemy ? Hat.kask : d.hat;
  final swing = moving ? sin(t * 11) : 0.0;

  if (d.mounted) {
    _drawHorse(c, enemy, swing);
    c.save();
    c.translate(-2, -22);
    // Binicinin bacağı atın yanından sarkar.
    c.drawLine(const Offset(0, -14), const Offset(4, -3), _line(_boot, 5));
    _drawUpper(c, d, coat, trim, hat, enemy,
        bob: moving ? sin(t * 11) * 1.2 : 0, attack: attack);
    c.restore();
  } else {
    c.drawLine(Offset(-3, -14), Offset(-3 + swing * 5, -1), _line(_boot, 5));
    c.drawLine(Offset(3, -14), Offset(3 - swing * 5, -1), _line(_boot, 5));
    _drawUpper(c, d, coat, trim, hat, enemy,
        bob: moving ? -sin(t * 22).abs() * 1.5 : 0, attack: attack);
  }
}

void _drawUpper(
  Canvas c,
  UnitDef d,
  Color coat,
  Color trim,
  Hat hat,
  bool enemy, {
  required double bob,
  required double attack,
}) {
  c.save();
  c.translate(0, bob);

  // Kaftan
  final body = RRect.fromLTRBR(-9, -31, 9, -12, const Radius.circular(5));
  c.drawRRect(body, _fill(coat));
  c.drawRRect(body, _outline);
  final skirt = Path()
    ..moveTo(-10, -17)
    ..lineTo(10, -17)
    ..lineTo(12, -11)
    ..lineTo(-12, -11)
    ..close();
  c.drawPath(skirt, _fill(coat));
  c.drawRect(const Rect.fromLTRB(-9.5, -21, 9.5, -18), _fill(trim));
  c.drawLine(const Offset(0, -31), const Offset(4, -24), _line(trim, 2));

  // Kafa
  c.drawCircle(const Offset(0, -41), 11, _fill(enemy ? _skinEnemy : _skin));
  c.drawCircle(const Offset(0, -41), 11, _outline);
  c.drawCircle(const Offset(4, -42), 1.8, _fill(_dark));
  c.drawCircle(const Offset(8.5, -42), 1.6, _fill(_dark));
  if (!enemy) {
    c.drawCircle(const Offset(6, -37), 2.4, _fill(const Color(0x66F09595)));
    c.drawLine(
        const Offset(3, -36.5), const Offset(9, -36.5), _line(_dark, 1.6));
  }

  _drawHat(c, hat);
  _drawWeapon(c, d.weapon, coat, attack, enemy);

  c.restore();
}

void _drawHat(Canvas c, Hat hat) {
  switch (hat) {
    case Hat.bork:
      final dome = Path()
        ..moveTo(-11, -45)
        ..quadraticBezierTo(-9, -62, 0, -63)
        ..quadraticBezierTo(9, -62, 11, -45)
        ..close();
      c.drawPath(dome, _fill(const Color(0xFF2F4E7A)));
      c.drawRRect(
        RRect.fromLTRBR(-12.5, -49, 12.5, -43, const Radius.circular(3)),
        _fill(const Color(0xFF8A6A4A)),
      );
      c.drawCircle(const Offset(3, -64), 2, _fill(_gold));
    case Hat.kalpak:
      c.drawRRect(
        RRect.fromLTRBR(-10.5, -60, 10.5, -45, const Radius.circular(4)),
        _fill(const Color(0xFF5A3D27)),
      );
      c.drawLine(const Offset(-8, -56), const Offset(8, -56),
          _line(const Color(0xFF7A5A3F), 2));
    case Hat.migfer:
      final dome = Path()
        ..moveTo(-11.5, -44)
        ..quadraticBezierTo(-10, -58, 0, -66)
        ..quadraticBezierTo(10, -58, 11.5, -44)
        ..close();
      c.drawPath(dome, _fill(const Color(0xFF9AA3AD)));
      c.drawRect(const Rect.fromLTRB(-12, -46, 12, -43),
          _fill(const Color(0xFF6E7781)));
      c.drawLine(const Offset(0, -66), const Offset(0, -71),
          _line(const Color(0xFF6E7781), 2));
    case Hat.akBork:
      final flap = Path()
        ..moveTo(-6, -66)
        ..quadraticBezierTo(-20, -60, -16, -40)
        ..lineTo(-11, -42)
        ..close();
      c.drawPath(flap, _fill(const Color(0xFFE4DFD2)));
      final cap = Path()
        ..moveTo(-9, -46)
        ..lineTo(-6, -70)
        ..quadraticBezierTo(0, -74, 4, -70)
        ..lineTo(9, -46)
        ..close();
      c.drawPath(cap, _fill(const Color(0xFFF2EFE6)));
      c.drawRect(const Rect.fromLTRB(3, -56, 7, -46), _fill(_gold));
    case Hat.kask:
      final plume = Path()
        ..moveTo(0, -60)
        ..quadraticBezierTo(-12, -70, -18, -58)
        ..quadraticBezierTo(-8, -62, 0, -57)
        ..close();
      c.drawPath(plume, _fill(kEnemyTrim));
      final dome = Path()
        ..moveTo(-12, -42)
        ..quadraticBezierTo(-12, -60, 0, -60)
        ..quadraticBezierTo(12, -60, 12, -42)
        ..close();
      c.drawPath(dome, _fill(const Color(0xFF2B2830)));
      c.drawRect(const Rect.fromLTRB(8, -46, 10.5, -35),
          _fill(const Color(0xFF2B2830)));
      c.drawRect(const Rect.fromLTRB(-12, -44, -6, -34),
          _fill(const Color(0xFF2B2830)));
  }
}

void _drawWeapon(Canvas c, Weapon w, Color coat, double attack, bool enemy) {
  final skin = enemy ? _skinEnemy : _skin;
  final sleeve = _line(coat, 5);
  c.save();
  c.translate(3, -27);
  switch (w) {
    case Weapon.sword:
    case Weapon.mace:
      c.rotate(attack > 0 ? -1.4 + (1 - attack) * 2.2 : 0.5);
      c.drawLine(Offset.zero, const Offset(10, 0), sleeve);
      c.drawCircle(const Offset(11, 0), 3, _fill(skin));
      if (w == Weapon.sword) {
        c.drawLine(
            const Offset(12, 0), const Offset(28, 0), _line(_steel, 2.5));
        c.drawLine(const Offset(12, -3), const Offset(12, 3), _line(_gold, 2));
      } else {
        c.drawLine(const Offset(12, 0), const Offset(24, 0), _line(_wood, 2.5));
        c.drawCircle(const Offset(25, 0), 4.5, _fill(const Color(0xFF6E7781)));
      }
    case Weapon.spear:
      final thrust = attack > 0 ? sin(attack * pi) * 9 : 0.0;
      c.translate(thrust, 0);
      c.rotate(-0.15);
      c.drawLine(Offset.zero, const Offset(10, 0), sleeve);
      c.drawCircle(const Offset(11, 0), 3, _fill(skin));
      c.drawLine(const Offset(-10, 0), const Offset(34, 0), _line(_wood, 2.5));
      final tip = Path()
        ..moveTo(34, -3)
        ..lineTo(41, 0)
        ..lineTo(34, 3)
        ..close();
      c.drawPath(tip, _fill(_steel));
    case Weapon.bow:
      c.drawLine(Offset.zero, const Offset(11, 0), sleeve);
      c.drawCircle(const Offset(12, 0), 3, _fill(skin));
      final bow = Path()
        ..moveTo(12, -14)
        ..quadraticBezierTo(23, 0, 12, 14);
      c.drawPath(bow, _line(_wood, 2.5));
      final pull = attack > 0 ? 7 * attack : 0.0;
      final string = Path()
        ..moveTo(12, -14)
        ..lineTo(12 - pull, 0)
        ..lineTo(12, 14);
      c.drawPath(string, _line(const Color(0xFFE8E2D4), 1));
      if (attack > 0) {
        c.drawLine(Offset(12 - pull, 0), const Offset(27, 0),
            _line(const Color(0xFFE8E2D4), 1.5));
      }
    case Weapon.musket:
      c.rotate(-0.05);
      c.drawLine(Offset.zero, const Offset(10, 0), sleeve);
      c.drawCircle(const Offset(11, 0), 3, _fill(skin));
      c.drawLine(const Offset(-4, 1), const Offset(22, 0),
          _line(const Color(0xFF3A2416), 4));
      c.drawLine(const Offset(10, -1), const Offset(33, -1),
          _line(const Color(0xFF555555), 2.5));
      if (attack > 0.6) {
        c.drawCircle(const Offset(37, -1), 6, _fill(const Color(0xFFFFD166)));
      }
  }
  c.restore();
}

void _drawHorse(Canvas c, bool enemy, double swing) {
  final hc = enemy ? const Color(0xFF2E2A2A) : const Color(0xFF8A5A35);
  final legC = enemy ? const Color(0xFF221F1F) : const Color(0xFF6E4527);
  final mane = enemy ? const Color(0xFF111111) : const Color(0xFF3A2416);
  final leg = _line(legC, 5);

  c.drawLine(const Offset(-14, -22), Offset(-14 + swing * 6, -1), leg);
  c.drawLine(const Offset(-9, -22), Offset(-9 - swing * 6, -1), leg);
  c.drawLine(const Offset(13, -22), Offset(13 - swing * 6, -1), leg);
  c.drawLine(const Offset(18, -22), Offset(18 + swing * 6, -1), leg);

  final tail = Path()
    ..moveTo(-22, -32)
    ..quadraticBezierTo(-32, -26 + swing * 3, -28, -12);
  c.drawPath(tail, _line(mane, 4));

  final horseBody =
      Rect.fromCenter(center: const Offset(0, -28), width: 46, height: 20);
  c.drawOval(horseBody, _fill(hc));
  c.drawOval(horseBody, _outline);
  final cloth = Path()
    ..moveTo(-13, -36)
    ..lineTo(9, -36)
    ..lineTo(7, -24)
    ..lineTo(-3, -19)
    ..lineTo(-12, -24)
    ..close();
  c.drawPath(cloth, _fill(enemy ? kEnemyTrim : const Color(0xff8c332f)));
  c.drawPath(cloth, _line(_gold, 1));
  final neck = Path()
    ..moveTo(12, -34)
    ..lineTo(24, -50)
    ..lineTo(30, -46)
    ..lineTo(20, -26)
    ..close();
  c.drawPath(neck, _fill(hc));
  c.drawRRect(
    RRect.fromLTRBR(22, -55, 37, -44, const Radius.circular(4)),
    _fill(hc),
  );
  c.drawCircle(const Offset(31, -51), 1.5, _fill(_dark));
  c.drawLine(const Offset(13, -36), const Offset(24, -53), _line(mane, 4));
  c.drawRect(const Rect.fromLTRB(-8, -39, 8, -33),
      _fill(enemy ? kEnemyTrim : const Color(0xFFB33A2E)));
}

/// Üs çizimi. Yerel koordinatlar: (0,0) sol üst, (kBaseW, kBaseH) sağ alt.
/// Düşman üssü yatay aynalanarak çizilir.
void drawBase(Canvas c, {required bool enemy, required int era, bool showBanner = true}) {
  c.save();
  if (enemy) {
    c.translate(kBaseW, 0);
    c.scale(-1, 1);
  }
  if (enemy) {
    _drawEnemyFort(c, era, showBanner);
  } else {
    switch (era) {
      case 0:
        _drawTent(c);
      case 1:
        _drawSeljukTower(c);
      default:
        _drawOttomanCastle(c);
    }
  }
  c.restore();
}

void _drawTug(Canvas c, double x, double topY, Color band) {
  c.drawLine(Offset(x, kBaseH), Offset(x, topY), _line(_wood, 5));
  c.drawCircle(Offset(x, topY - 4), 7, _fill(_gold));
  final hair = Path()
    ..moveTo(x - 10, topY + 16)
    ..quadraticBezierTo(x - 22, topY + 60, x - 12, topY + 100)
    ..quadraticBezierTo(x - 2, topY + 80, x - 3, topY + 56)
    ..quadraticBezierTo(x + 2, topY + 85, x + 10, topY + 104)
    ..quadraticBezierTo(x + 22, topY + 60, x + 10, topY + 16)
    ..close();
  c.drawPath(hair, _fill(const Color(0xFF2B2420)));
  c.drawRect(Rect.fromLTRB(x - 11, topY + 8, x + 11, topY + 18), _fill(band));
}

void _drawTent(Canvas c) {
  final tent = Path()
    ..moveTo(6, kBaseH)
    ..lineTo(6, 140)
    ..quadraticBezierTo(62, 66, 118, 140)
    ..lineTo(118, kBaseH)
    ..close();
  c.drawPath(tent, _fill(const Color(0xFFE9DCC0)));
  c.drawRect(
      const Rect.fromLTRB(6, 146, 118, 158), _fill(const Color(0xFFB33A2E)));
  c.drawRect(const Rect.fromLTRB(6, 158, 118, 162), _fill(_gold));
  final door = Path()
    ..moveTo(44, kBaseH)
    ..lineTo(44, 190)
    ..quadraticBezierTo(62, 170, 80, 190)
    ..lineTo(80, kBaseH)
    ..close();
  c.drawPath(door, _fill(const Color(0xFF5A3D27)));
  c.drawCircle(const Offset(62, 92), 6, _fill(_gold));
  _drawTug(c, 128, 40, const Color(0xFFB33A2E));
}

void _drawSeljukTower(Canvas c) {
  c.drawRect(
      const Rect.fromLTRB(14, 96, 112, kBaseH), _fill(const Color(0xFFC9B79A)));
  for (var y = 112.0; y < kBaseH; y += 22) {
    c.drawLine(
        Offset(14, y), Offset(112, y), _line(const Color(0xFFB09C7C), 1.5));
  }
  final dome = Path()
    ..moveTo(22, 98)
    ..quadraticBezierTo(63, 20, 104, 98)
    ..close();
  c.drawPath(dome, _fill(const Color(0xFF1F6F8B)));
  c.drawLine(const Offset(63, 44), const Offset(63, 26), _line(_gold, 3));
  c.drawCircle(const Offset(63, 24), 4, _fill(_gold));
  c.drawRect(
      const Rect.fromLTRB(14, 120, 112, 128), _fill(const Color(0xFF1F6F8B)));
  final door = Path()
    ..moveTo(46, kBaseH)
    ..lineTo(46, 186)
    ..quadraticBezierTo(63, 166, 80, 186)
    ..lineTo(80, kBaseH)
    ..close();
  c.drawPath(door, _fill(const Color(0xFF3A2416)));
  _drawTug(c, 128, 30, const Color(0xFF1F6F8B));
}

void _drawOttomanCastle(Canvas c) {
  c.drawRect(
      const Rect.fromLTRB(2, 112, 124, kBaseH), _fill(const Color(0xFFBFA987)));
  for (var x = 2.0; x < 124; x += 20) {
    c.drawRect(
        Rect.fromLTRB(x, 100, x + 11, 112), _fill(const Color(0xFFBFA987)));
  }
  c.drawRect(
      const Rect.fromLTRB(36, 44, 92, kBaseH), _fill(const Color(0xFFD2BE98)));
  for (var x = 36.0; x < 92; x += 14) {
    c.drawRect(Rect.fromLTRB(x, 34, x + 8, 44), _fill(const Color(0xFFD2BE98)));
  }
  c.drawRect(
      const Rect.fromLTRB(78, 44, 92, kBaseH), _fill(const Color(0xffad9676)));
  for (var row = 0; row < 13; row++) {
    final y = 52.0 + row * 14;
    c.drawLine(Offset(36, y), Offset(92, y), _line(const Color(0x387e684e), 1));
    for (var x = 43.0 + (row % 2) * 9; x < 90; x += 19) {
      c.drawLine(
          Offset(x, y), Offset(x, y + 13), _line(const Color(0x307e684e), 1));
    }
  }
  c.drawRect(
      const Rect.fromLTRB(56, 66, 72, 88), _fill(const Color(0xFF3A2416)));
  final door = Path()
    ..moveTo(48, kBaseH)
    ..lineTo(48, 182)
    ..quadraticBezierTo(64, 160, 80, 182)
    ..lineTo(80, kBaseH)
    ..close();
  c.drawPath(door, _fill(const Color(0xFF3A2416)));
  c.drawLine(const Offset(64, 34), const Offset(64, 0), _line(_wood, 3));
  final flag = Path()
    ..moveTo(64, 2)
    ..lineTo(100, 10)
    ..lineTo(64, 20)
    ..close();
  c.drawPath(flag, _fill(const Color(0xFFB33A2E)));
  _drawTug(c, 132, 50, const Color(0xFFB33A2E));
}

void _drawEnemyFort(Canvas c, int era, bool showBanner) {
  const wall = Color(0xFF4A4552);
  const tower = Color(0xFF3B3346);
  final top = 120.0 - era * 18;
  c.drawRect(Rect.fromLTRB(4, top, 120, kBaseH), _fill(wall));
  for (var x = 4.0; x < 120; x += 18) {
    c.drawRect(Rect.fromLTRB(x, top - 12, x + 10, top), _fill(wall));
  }
  c.drawRect(Rect.fromLTRB(40, top - 60, 84, kBaseH), _fill(tower));
  for (var x = 40.0; x < 84; x += 14) {
    c.drawRect(Rect.fromLTRB(x, top - 70, x + 8, top - 60), _fill(tower));
  }
  c.drawRect(Rect.fromLTRB(56, top - 40, 68, top - 22),
      _fill(const Color(0xFF1A171D)));
  final door = Path()
    ..moveTo(46, kBaseH)
    ..lineTo(46, 186)
    ..quadraticBezierTo(62, 168, 78, 186)
    ..lineTo(78, kBaseH)
    ..close();
  c.drawPath(door, _fill(const Color(0xFF1A171D)));
  c.drawLine(Offset(62, top - 70), Offset(62, top - 110),
      _line(const Color(0xFF2B2830), 3));
  if (!showBanner) return;
  final banner = Path()
    ..moveTo(62, top - 108)
    ..lineTo(92, top - 108)
    ..lineTo(84, top - 98)
    ..lineTo(92, top - 88)
    ..lineTo(62, top - 88)
    ..close();
  c.drawPath(banner, _fill(kEnemyTrim));
}

/// Kule katının platform yüksekliği (yerden yukarı, negatif y).
double towerFloorY(int floor) => -(96.0 + floor * 58.0);

/// Katlı kule iskeleti. Orijin kulenin yer hizasındaki ortası.
/// Bozkır çağında ahşap, sonraki çağlarda taş.
void drawTowerFrame(Canvas c,
    {required bool enemy, required int era, required int floors}) {
  final topY = towerFloorY(floors - 1);
  if (era == 0) {
    final wood = enemy ? const Color(0xFF2B2830) : _wood;
    final leg = _line(wood, 5);
    c.drawLine(const Offset(-17, 0), Offset(-12, topY), leg);
    c.drawLine(const Offset(17, 0), Offset(12, topY), leg);
    var y0 = 0.0;
    for (var i = 0; i < floors; i++) {
      final y1 = towerFloorY(i);
      c.drawLine(Offset(-15, y0 - 6), Offset(13, y1 + 10), _line(wood, 3));
      c.drawLine(Offset(15, y0 - 6), Offset(-13, y1 + 10), _line(wood, 3));
      y0 = y1;
    }
  } else {
    final stone = enemy ? const Color(0xFF4A4552) : const Color(0xFFC9B79A);
    final seam = enemy ? const Color(0xFF3B3346) : const Color(0xFFB09C7C);
    final body = Rect.fromLTRB(-20, topY, 20, 0);
    c.drawRect(body, _fill(stone));
    for (var y = -18.0; y > topY; y -= 18) {
      c.drawLine(Offset(-20, y), Offset(20, y), _line(seam, 1.5));
    }
    c.drawRect(body, _outline);
  }
  for (var i = 0; i < floors; i++) {
    final y = towerFloorY(i);
    final plank = enemy ? const Color(0xFF221F25) : const Color(0xFF5A3D27);
    c.drawRect(Rect.fromLTRB(-25, y, 25, y + 8), _fill(plank));
    c.drawRect(Rect.fromLTRB(-25, y, 25, y + 8), _outline);
  }
}

/// Kule silahı. Orijin platformun üst yüzeyinin ortası, sağa bakar.
/// [attack] 1'den 0'a inen atış animasyonu.
void drawTowerWeapon(
  Canvas c,
  WeaponLook look, {
  required bool enemy,
  required double attack,
  required double t,
}) {
  final wood = enemy ? const Color(0xFF2B2830) : _wood;
  final metal = enemy ? const Color(0xFF1A171D) : const Color(0xFF3A3A3A);
  final recoil = attack > 0.6 ? (attack - 0.6) * 15 : 0.0;
  switch (look) {
    case WeaponLook.archer:
    case WeaponLook.fireArcher:
      if (look == WeaponLook.fireArcher) {
        // Ateş kabı
        c.drawRect(const Rect.fromLTRB(-22, -10, -12, 0), _fill(metal));
        final flick = sin(t * 14) * 1.5;
        c.drawCircle(
            Offset(-17, -13 + flick), 5, _fill(const Color(0xFFF08A24)));
        c.drawCircle(
            Offset(-17, -15 + flick), 2.5, _fill(const Color(0xFFFFD166)));
      }
      c.save();
      c.scale(0.9);
      drawSoldier(c, eras[0].units[1],
          enemy: enemy, t: t, moving: false, attack: attack);
      c.restore();
    case WeaponLook.crossbow:
      c.save();
      c.translate(-recoil, 0);
      c.drawLine(const Offset(-6, 0), const Offset(0, -12), _line(wood, 3));
      c.drawLine(const Offset(6, 0), const Offset(0, -12), _line(wood, 3));
      c.drawRect(const Rect.fromLTRB(-16, -16, 18, -11), _fill(wood));
      c.drawLine(const Offset(14, -28), const Offset(14, 1),
          _line(enemy ? const Color(0xFF555060) : _steel, 3));
      final pull = attack > 0 ? 0.0 : 8.0;
      final string = Path()
        ..moveTo(14, -28)
        ..lineTo(14 - pull, -13.5)
        ..lineTo(14, 1);
      c.drawPath(string, _line(const Color(0xFFE8E2D4), 1.2));
      c.restore();
    case WeaponLook.catapult:
      c.drawRect(const Rect.fromLTRB(-18, -10, 18, -4), _fill(wood));
      c.drawCircle(const Offset(-12, -4), 4, _fill(metal));
      c.drawCircle(const Offset(12, -4), 4, _fill(metal));
      c.drawLine(const Offset(-4, -8), const Offset(0, -24), _line(wood, 4));
      c.drawLine(const Offset(4, -8), const Offset(0, -24), _line(wood, 4));
      const rest = pi * 0.85;
      const fire = -pi * 0.3;
      final a = attack > 0 ? fire + (rest - fire) * (1 - attack) : rest;
      c.save();
      c.translate(0, -24);
      c.rotate(a);
      c.drawLine(Offset.zero, const Offset(30, 0), _line(wood, 4));
      c.drawCircle(const Offset(32, 0), 5, _fill(wood));
      if (attack == 0)
        c.drawCircle(const Offset(32, 0), 3.5, _fill(const Color(0xFF8A8A8A)));
      c.restore();
    case WeaponLook.cannon:
      c.save();
      c.translate(-recoil, 0);
      c.drawCircle(const Offset(-6, -7), 7, _fill(wood));
      c.drawRRect(RRect.fromLTRBR(-14, -20, 26, -10, const Radius.circular(4)),
          _fill(metal));
      c.drawRect(const Rect.fromLTRB(22, -21, 27, -9),
          _fill(enemy ? kEnemyTrim : _gold));
      if (attack > 0.7)
        c.drawCircle(const Offset(33, -15), 7, _fill(const Color(0xFFFFD166)));
      c.restore();
    case WeaponLook.mortar:
      c.drawRect(const Rect.fromLTRB(-14, -10, 14, 0), _fill(wood));
      c.save();
      c.translate(-recoil * 0.5, -10);
      c.rotate(-0.8);
      c.drawRRect(RRect.fromLTRBR(-4, -9, 22, 9, const Radius.circular(5)),
          _fill(metal));
      c.drawRect(const Rect.fromLTRB(18, -10, 22, 10),
          _fill(enemy ? kEnemyTrim : _gold));
      c.restore();
      if (attack > 0.7)
        c.drawCircle(const Offset(14, -30), 7, _fill(const Color(0xCCBBBBBB)));
  }
}

