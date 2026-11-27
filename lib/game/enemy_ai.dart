import 'dart:math';

import 'data.dart';
import 'tug_game.dart';

/// Kara Tümen'i yöneten yapay zekâ.
///
/// Zorluk seviyesi gelirini, tırmanış hızını ve aynı anda kaç asker
/// sıraya koyabileceğini belirler. Oyunun başında bir "ısınma" süresi
/// vardır: düşman yavaş başlar, oyuncu ekonomisini kurabilir.
class EnemyAi {
  EnemyAi(this.game);

  final TugGame game;
  final _rnd = Random();
  double _think = 2;
  double elapsed = 0;
  bool _orderedFirstUnit = false;

  Difficulty get _d => game.difficulty;

  bool get warmingUp => elapsed < _d.warmupSeconds;

  /// Düşmanın gelir çarpanı.
  double get incomeMult {
    if (warmingUp) return _d.aiIncome * 0.5;
    var m = _d.aiIncome + (elapsed - _d.warmupSeconds) / _d.aiRampSeconds;
    // Oyuncu çağ olarak öndeyse düşman toparlanabilsin (kartopu etkisini azaltır).
    if (game.player.era > game.enemy.era) m += 0.25;
    return m;
  }

  void reset() {
    _think = 2;
    elapsed = 0;
    _orderedFirstUnit = false;
  }

  void update(double dt) {
    elapsed += dt;
    _think -= dt;
    if (_think > 0) return;
    _think = (warmingUp ? 1.4 : 0.6) + _rnd.nextDouble() * 0.6;

    final s = game.enemy;
    final archer =
        eras.first.weapons.firstWhere((w) => w.look == WeaponLook.archer);
    final needsArcher = s.slots.every((w) => w == null);
    final reserve = needsArcher && _orderedFirstUnit ? archer.cost : 0;
    if (reserve > 0 && s.gold >= reserve) {
      final threatened = game.units.any((u) {
        final distance = game.enemyBase.frontX - u.position.x;
        return u.alive &&
            u.team == Team.player &&
            distance >= -20 &&
            distance <= archer.range;
      });
      if ((!warmingUp || threatened) && game.buyWeapon(Team.enemy, archer))
        return;
    }
    if (game.canEraUp(s)) {
      game.eraUp(Team.enemy);
      return;
    }

    if (_d.aiUsesVolley && s.specialCd == 0 && _playerUnitsNearFront() >= 4) {
      game.useSpecial(Team.enemy);
      return;
    }

    final era = eras[s.era];
    if (!needsArcher &&
        !warmingUp &&
        _rnd.nextDouble() < 0.25 &&
        _manageTower()) return;

    final maxQueue = warmingUp ? 1 : _d.aiMaxQueue;
    if (s.queue.length >= maxQueue) return;

    // Isınmada sadece hafif birlikler (süvari yok).
    final pool = warmingUp ? era.units.take(2) : era.units;
    final options = pool.where((u) => u.cost <= s.gold - reserve).toList();
    if (options.isEmpty) return;
    // Bazen pahalı birlik için altın biriktir.
    if (!warmingUp && _rnd.nextDouble() < 0.3 && s.gold < era.units.last.cost)
      return;
    if (game.enqueue(Team.enemy, options[_rnd.nextInt(options.length)]))
      _orderedFirstUnit = true;
  }

  /// Kuleye silah koyar, kat ekler ya da eski çağ silahını yeniler.
  /// Bir işlem yaptıysa true döner.
  bool _manageTower() {
    final s = game.enemy;
    final current = eras[s.era].weapons;
    final empty = s.firstEmptySlot;
    if (empty != null) {
      final w = current[_rnd.nextInt(current.length)];
      return s.gold >= w.cost + 60 && game.buyWeapon(Team.enemy, w);
    }
    if (s.slotCount < kMaxTowerSlots &&
        s.gold >= kTowerSlotCosts[s.slotCount] + 150) {
      return game.buySlot(Team.enemy);
    }
    for (var i = 0; i < s.slotCount; i++) {
      final old = s.slots[i];
      if (old == null || eraOfWeapon(old.def) >= s.era) continue;
      final w = current.first;
      if (s.gold + old.def.sellValue >= w.cost + 80) {
        game.sellWeapon(Team.enemy, i);
        return game.buyWeapon(Team.enemy, w);
      }
    }
    return false;
  }

  int _playerUnitsNearFront() {
    var n = 0;
    for (final u in game.units) {
      if (u.team == Team.player && u.alive && u.position.x > kW * 0.45) n++;
    }
    return n;
  }
}
