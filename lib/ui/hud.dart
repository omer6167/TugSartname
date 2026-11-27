import 'package:flutter/material.dart';

import '../game/data.dart';
import '../game/painter.dart';
import '../game/tug_game.dart';

const _gold = Color(0xFFD9A441);
const _panel = Color(0xE61E1A16);

/// Oyun sırasında ekranda duran arayüz: altın, çağ, butonlar.
class Hud extends StatelessWidget {
  const Hud({super.key, required this.game});

  final TugGame game;

  @override
  Widget build(BuildContext context) {
    final h = game.hud;
    return Stack(
      children: [
        Positioned(
          left: 12,
          top: 10,
          child: AnimatedBuilder(
            animation: h.all,
            builder: (context, _) =>
                _TopLeft(h: h, onAdvance: game.playerEraUp),
          ),
        ),
        Positioned(
          right: 12,
          top: 10,
          child: AnimatedBuilder(
            animation: h.all,
            builder: (context, _) => _TopRight(game: game),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 74,
          child: IgnorePointer(
            child: Center(
              child: ValueListenableBuilder<String?>(
                valueListenable: h.toast,
                builder: (context, text, _) => AnimatedOpacity(
                  opacity: text == null ? 0 : 1,
                  duration: const Duration(milliseconds: 250),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _gold),
                    ),
                    child: Text(
                      text ?? '',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 8,
          right: 8,
          bottom: 8,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedBuilder(
                animation: h.all,
                builder: (context, _) => _BottomBar(game: game),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopLeft extends StatelessWidget {
  const _TopLeft({required this.h, required this.onAdvance});
  final VoidCallback onAdvance;

  final HudModel h;

  @override
  Widget build(BuildContext context) {
    final era = eras[h.era.value];
    final next = era.nextXp;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold.withAlpha(120)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monetization_on, color: _gold, size: 20),
              const SizedBox(width: 6),
              Text(
                '${h.gold.value}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${era.name} çağı · ${h.difficulty.value.label}',
              style: const TextStyle(
                  color: _gold, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          SizedBox(
            width: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: next == null ? 1 : (h.xp.value / next).clamp(0.0, 1.0),
                minHeight: 6,
                color: _gold,
                backgroundColor: Colors.white12,
              ),
            ),
          ),
          const SizedBox(height: 2),
          if (next != null && h.xp.value >= next)
            TextButton.icon(
                onPressed: onAdvance,
                icon: const Icon(Icons.upgrade),
                label: Text('Çağ atla · ${eras[h.era.value + 1].name}'))
          else
            Text(
              next == null ? 'Son çağ' : 'Tecrübe ${h.xp.value} / $next',
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
        ],
      ),
    );
  }
}

class _TopRight extends StatelessWidget {
  const _TopRight({required this.game});

  final TugGame game;

  @override
  Widget build(BuildContext context) {
    final h = game.hud;
    final cd = h.adGoldCd.value;
    final amount = 100 * (h.era.value + 1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SmallButton(
          icon: Icons.ondemand_video,
          label: cd > 0 ? '$cd sn' : '+$amount altın',
          enabled: cd == 0,
          onTap: game.rewardedGold,
        ),
        const SizedBox(width: 8),
        _SmallButton(
          icon: Icons.pause,
          label: '',
          enabled: true,
          onTap: game.pauseGame,
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.game});

  final TugGame game;

  static const _roleIcons = {
    UnitRole.melee: Icons.shield,
    UnitRole.ranged: Icons.gps_fixed,
    UnitRole.cavalry: Icons.bolt,
  };

  @override
  Widget build(BuildContext context) {
    final h = game.hud;
    final eraIndex = h.era.value;
    final era = eras[eraIndex];
    final gold = h.gold.value;
    final queueFull = h.queue.value >= TugGame.trainingCapacity;
    final specialCd = h.specialCd.value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(children: [
              _QueueRow(
                  units: game.player.queue, progress: h.trainPct.value / 100),
              const SizedBox(height: 4),
              Row(children: [
                for (var i = 0; i < era.units.length; i++)
                  _HudButton(
                    icon: _roleIcons[era.units[i].role]!,
                    portrait: era.units[i],
                    title: era.units[i].name,
                    subtitle: '${era.units[i].cost} altın',
                    enabled: !queueFull &&
                        (gold >= era.units[i].cost || h.adGoldCd.value == 0),
                    onTap: () async {
                      if (game.player.gold >= era.units[i].cost) {
                        game.buyUnit(i);
                        return;
                      }
                      game.pauseEngine();
                      final watch = await showDialog<bool>(
                          context: context,
                          builder: (dialog) => AlertDialog(
                                title: Text(era.units[i].name),
                                content: Text(
                                    '${era.units[i].cost - game.player.gold.floor()} altın eksik.'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialog, false),
                                      child: const Text('Vazgeç')),
                                  FilledButton.icon(
                                      onPressed: () =>
                                          Navigator.pop(dialog, true),
                                      icon: const Icon(Icons.ondemand_video),
                                      label: Text(
                                          'Reklam izle · +${100 * (eraIndex + 1)} altın')),
                                ],
                              ));
                      game.resumeEngine();
                      if (watch == true) await game.rewardedGold();
                    },
                  ),
              ])
            ]),
            _HudButton(
              icon: Icons.castle,
              title: 'Kule',
              subtitle:
                  '${game.player.slots.where((w) => w != null).length}/${game.player.slotCount} kat dolu',
              enabled: true,
              onTap: game.toggleTowerPanel,
            ),
            _HudButton(
              icon: Icons.auto_awesome,
              title: era.special.name,
              subtitle: specialCd > 0 ? '$specialCd sn' : 'Hazır',
              enabled: specialCd == 0,
              onTap: game.usePlayerSpecial,
              accent: const Color(0xFFE07A5F),
            ),
          ],
        ),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.units, required this.progress});

  final List<UnitDef> units;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration:
          BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Eğitim',
              style: TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(width: 8),
          for (var i = 0; i < TugGame.trainingCapacity; i++)
            Container(
              width: 18,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: _gold.withAlpha(150)),
                color:
                    i < units.length ? _gold.withAlpha(70) : Colors.transparent,
              ),
              child: Stack(alignment: Alignment.center, children: [
                if (i == 0 && units.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      heightFactor: 1,
                      child: const ColoredBox(color: _gold),
                    ),
                  ),
                if (i < units.length)
                  Icon(_BottomBar._roleIcons[units[i].role],
                      size: 11, color: Colors.white)
              ]),
            ),
        ],
      ),
    );
  }
}

class _HudButton extends StatelessWidget {
  const _HudButton({
    required this.icon,
    this.portrait,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
    this.accent = _gold,
  });

  final IconData icon;

  /// Verilirse ikon yerine askerin küçük resmi çizilir.
  final UnitDef? portrait;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: _panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: accent, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: icon == Icons.castle ? 80 : 116,
              height: 82,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 36,
                      child: portrait != null
                          ? CustomPaint(
                              size: const Size(48, 36),
                              painter: _PortraitPainter(portrait!),
                            )
                          : Center(child: Icon(icon, color: accent, size: 26)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11),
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

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: _panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: _gold.withAlpha(160)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: _gold, size: 20),
                if (label.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Buton üzerindeki küçük asker resmi. Oyundaki çizim fonksiyonunu kullanır.
class _PortraitPainter extends CustomPainter {
  _PortraitPainter(this.def);

  final UnitDef def;

  @override
  void paint(Canvas canvas, Size size) {
    final h = def.mounted ? 80.0 : 74.0;
    final k = size.height / h;
    canvas.save();
    canvas.translate(size.width / 2, size.height);
    canvas.scale(k);
    drawSoldier(canvas, def, enemy: false, t: 0, moving: false, attack: 0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PortraitPainter old) => old.def != def;
}
