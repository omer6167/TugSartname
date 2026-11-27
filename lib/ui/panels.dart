import 'package:flutter/material.dart';

import '../game/data.dart';
import '../game/tug_game.dart';

const _gold = Color(0xFFD9A441);

/// Oyun sonu ekranı. Poki kuralı gereği ödüllü "devam et" butonunun yanında
/// her zaman aynı boyutta normal bir buton bulunur.
class GameOverPanel extends StatelessWidget {
  const GameOverPanel({super.key, required this.game});

  final TugGame game;

  @override
  Widget build(BuildContext context) {
    final win = game.hud.win.value;
    final canContinue = !win && !game.hud.continueUsed.value;
    return _Scrim(
      victory: win,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            win ? 'Zafer!' : 'Üssün düştü',
            style: const TextStyle(
                color: _gold, fontSize: 34, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            win
                ? '$kEnemyName dağıldı. Cihan artık senin!'
                : 'Ordunu topla, yeniden dene.',
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BigButton(
                label: 'Yeniden başla',
                icon: Icons.refresh,
                onTap: game.restart,
              ),
              if (canContinue) ...[
                const SizedBox(width: 12),
                _BigButton(
                  label: 'Reklam izle, devam et',
                  icon: Icons.ondemand_video,
                  onTap: game.continueWithAd,
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          _DifficultyPicker(game: game),
        ],
      ),
    );
  }
}

class PausePanel extends StatelessWidget {
  const PausePanel({super.key, required this.game});

  final TugGame game;

  @override
  Widget build(BuildContext context) {
    return _Scrim(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Duraklatıldı',
              style: TextStyle(
                  color: _gold, fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          _BigButton(
              label: 'Devam et',
              icon: Icons.play_arrow,
              onTap: game.resumeGame),
          const SizedBox(height: 20),
          _DifficultyPicker(game: game),
          const SizedBox(height: 6),
          const Text(
            'Zorluğu değiştirince oyun baştan başlar.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<bool>(
            valueListenable: game.hud.shakeOn,
            builder: (context, on, _) => TextButton.icon(
              onPressed: () => game.hud.shakeOn.value = !on,
              icon: Icon(on ? Icons.vibration : Icons.mobile_off, color: _gold),
              label: Text(
                'Ekran sarsıntısı: ${on ? 'Açık' : 'Kapalı'}',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kolay / Normal / Zor seçici. Seçili olan altın çerçeveli görünür.
class _DifficultyPicker extends StatelessWidget {
  const _DifficultyPicker({required this.game});

  final TugGame game;

  @override
  Widget build(BuildContext context) {
    final current = game.difficulty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Zorluk',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final d in Difficulty.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: SizedBox(
                  width: 100,
                  height: 40,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          d == current ? const Color(0xFF1E1A16) : Colors.white,
                      backgroundColor:
                          d == current ? _gold : Colors.transparent,
                      side: const BorderSide(color: _gold),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      if (d != current) game.setDifficulty(d);
                    },
                    child: Text(d.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: d == current
                              ? const Color(0xFF1E1A16)
                              : Colors.white,
                        )),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim({required this.child, this.victory = false});
  final bool victory;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: victory ? const Color(0x440c1117) : const Color(0xAA000000),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: EdgeInsets.all(victory ? 18 : 28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xff352c24), Color(0xff1e1a16)]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton(
      {required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 56,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF3A2416),
          foregroundColor: Colors.white,
          side: const BorderSide(color: _gold),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        onPressed: onTap,
        icon: Icon(icon, color: _gold),
        label: Text(label),
      ),
    );
  }
}
