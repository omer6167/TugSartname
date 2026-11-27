import 'package:flutter/material.dart';

import '../game/data.dart';
import '../game/painter.dart';
import '../game/tug_game.dart';

const _gold = Color(0xFFD9A441);
const _panel = Color(0xF21E1A16);

/// Kule paneli: katlar ve satın alınabilecek silahlar.
/// Oyun bu panel açıkken durmaz.
class TowerPanel extends StatelessWidget {
  const TowerPanel({super.key, required this.game});

  final TugGame game;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 120, left: 8, right: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedBuilder(
            animation: game.hud.all,
            builder: (context, _) => _content(),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final s = game.player;
    final gold = game.hud.gold.value;
    final hasEmpty = s.firstEmptySlot != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 14),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.castle, color: _gold, size: 20),
              const SizedBox(width: 8),
              const Text('Kule',
                  style: TextStyle(color: _gold, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(width: 12),
              const Text('Silah seç: ilk boş kata yerleşir. Dolu kata dokununca satılır.',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(width: 12),
              IconButton(
                onPressed: game.toggleTowerPanel,
                icon: const Icon(Icons.close, color: Colors.white70),
                tooltip: 'Kapat',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Label('Katlar'),
              for (var i = 0; i < kMaxTowerSlots; i++) _floorCard(i, gold),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Label('Silahlar'),
              for (final w in weaponsUpTo(s.era))
                _Card(
                  weapon: w,
                  title: w.name,
                  subtitle: '${w.cost} altın${w.splash > 0 ? ' · alan' : ''}',
                  enabled: gold >= w.cost && hasEmpty,
                  onTap: () => game.buyPlayerWeapon(w),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _floorCard(int i, int gold) {
    final s = game.player;
    if (i < s.slotCount) {
      final w = s.slots[i];
      if (w == null) {
        return _Card(
          title: '${i + 1}. kat',
          subtitle: 'Boş',
          icon: Icons.crop_square,
          enabled: true,
          onTap: null,
        );
      }
      return _Card(
        weapon: w.def,
        title: '${i + 1}. kat · ${w.def.name}',
        subtitle: 'Sat +${w.def.sellValue}',
        enabled: true,
        accent: const Color(0xFFE07A5F),
        onTap: () => game.sellPlayerWeapon(i),
      );
    }
    if (i == s.slotCount) {
      final cost = kTowerSlotCosts[i];
      return _Card(
        title: 'Kat ekle',
        subtitle: '$cost altın',
        icon: Icons.add_box_outlined,
        enabled: gold >= cost,
        onTap: game.buyPlayerSlot,
      );
    }
    return const _Card(
      title: 'Kilitli',
      subtitle: 'Önce alt katı ekle',
      icon: Icons.lock_outline,
      enabled: false,
      onTap: null,
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Text(text, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
    this.weapon,
    this.icon,
    this.accent = _gold,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback? onTap;
  final TowerWeaponDef? weapon;
  final IconData? icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: const Color(0xFF2A231C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: accent.withAlpha(180)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: 128,
              height: 84,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 38,
                      child: weapon != null
                          ? CustomPaint(
                              size: const Size(56, 38),
                              painter: _WeaponPainter(weapon!.look),
                            )
                          : Center(child: Icon(icon, color: accent, size: 26)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartın üzerindeki küçük silah resmi. Oyundaki çizim fonksiyonunu kullanır.
class _WeaponPainter extends CustomPainter {
  _WeaponPainter(this.look);

  final WeaponLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final isArcher = look == WeaponLook.archer || look == WeaponLook.fireArcher;
    final h = isArcher ? 70.0 : 40.0;
    final k = size.height / h;
    canvas.save();
    canvas.translate(size.width / 2, size.height);
    canvas.scale(k);
    drawTowerWeapon(canvas, look, enemy: false, attack: 0, t: 0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WeaponPainter old) => old.look != look;
}
