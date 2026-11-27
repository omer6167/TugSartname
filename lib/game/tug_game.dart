import 'dart:math';

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../services/ad_service.dart';
import 'components.dart';
import 'data.dart';
import 'enemy_ai.dart';

/// Bir tarafın (oyuncu ya da düşman) ekonomisi ve durumu.
class SideState {
  SideState(this.team);

  final Team team;
  double gold = 0;
  double xp = 0;
  int era = 0;
  final List<UnitDef> queue = [];
  double trainT = 0;
  double specialCd = 0;

  /// Kulenin açık kat sayısı ve her kattaki silah (boşsa null).
  int slotCount = 1;
  final List<TowerWeapon?> slots =
      List<TowerWeapon?>.filled(kMaxTowerSlots, null);

  int? get firstEmptySlot {
    for (var i = 0; i < slotCount; i++) {
      if (slots[i] == null) return i;
    }
    return null;
  }

  /// Mehter güçlendirmesinin kalan süresi.
  double buffT = 0;

  void reset({required double startGold}) {
    gold = startGold;
    xp = 0;
    era = 0;
    queue.clear();
    trainT = 0;
    slotCount = 1;
    slots.fillRange(0, kMaxTowerSlots, null);
    specialCd = kFirstSpecialCd;
    buffT = 0;
  }
}

/// Flutter arayüzünün (HUD) dinlediği değerler.
/// ValueNotifier sadece değer değişince haber verir, bu yüzden her karede
/// güncellemek ucuzdur.
class HudModel {
  final gold = ValueNotifier<int>(0);
  final xp = ValueNotifier<int>(0);
  final era = ValueNotifier<int>(0);
  final queue = ValueNotifier<int>(0);
  final trainPct = ValueNotifier<int>(0);
  final specialCd = ValueNotifier<int>(0);
  final adGoldCd = ValueNotifier<int>(0);

  /// Kule her değiştiğinde artar; kule paneli bunu dinleyip yenilenir.
  final towerRev = ValueNotifier<int>(0);
  final difficulty = ValueNotifier<Difficulty>(Difficulty.normal);
  final toast = ValueNotifier<String?>(null);
  final win = ValueNotifier<bool>(false);
  final continueUsed = ValueNotifier<bool>(false);
  final shakeOn = ValueNotifier<bool>(true);

  late final Listenable all = Listenable.merge([
    gold,
    xp,
    era,
    queue,
    trainPct,
    specialCd,
    adGoldCd,
    towerRev,
    difficulty
  ]);
}

class TugGame extends FlameGame {
  TugGame({AdService? ads})
      : ads = ads ?? DebugAdService(),
        super(
            camera: CameraComponent.withFixedResolution(width: kW, height: kH));

  final AdService ads;
  final player = SideState(Team.player);
  final enemy = SideState(Team.enemy);
  final hud = HudModel();
  late final EnemyAi ai = EnemyAi(this);
  late final Base playerBase;
  late final Base enemyBase;

  /// Sahadaki canlı askerler. Ölen asker hemen listeden çıkar.
  final List<Unit> units = [];

  Difficulty difficulty = Difficulty.normal;
  bool isOver = false;
  double adGoldCd = 0;
  double _toastT = 0;

  // Game feel: sarsıntı "travma" değeri (0..1), kısa donma ve oyun sonu gecikmesi.
  double _trauma = 0;
  double _shakeT = 0;
  double _hitStop = 0;
  double _endDelay = 0;
  double get captureProgress =>
      isOver && hud.win.value ? (1 - _endDelay / 1.5).clamp(0.0, 1.0) : 0;

  static const trainingCapacity = 5;
  static const _adGoldCooldown = 120.0;

  @override
  Color backgroundColor() => const Color(0xFF1E1A16);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    playerBase = Base(Team.player);
    enemyBase = Base(Team.enemy);
    await world.addAll([
      SkyBackground(),
      Clouds(),
      playerBase,
      enemyBase,
      TowerFrame(Team.player),
      TowerFrame(Team.enemy),
    ]);
    _resetState();
    ads.loadingFinished();
    ads.gameplayStart();
  }

  // ---------------------------------------------------------------------------
  // Sorgular

  SideState sideOf(Team t) => t == Team.player ? player : enemy;
  Base baseOf(Team t) => t == Team.player ? playerBase : enemyBase;
  double dmgMult(Team t) => sideOf(t).buffT > 0 ? 1.4 : 1.0;
  double speedMult(Team t) => sideOf(t).buffT > 0 ? 1.25 : 1.0;

  /// Askerin menzilindeki en yakın hedef: önce düşman askerleri, sonra üs.
  ///
  /// [range] verilmezse askerin kendi menzili kullanılır.
  Hittable? findTarget(Unit u, [double? range]) {
    final r = range ?? u.def.range;
    final dir = u.team.dir;
    Unit? best;
    var bestGap = double.infinity;
    for (final o in units) {
      if (o.team == u.team || !o.alive) continue;
      final reach = o.halfW + u.halfW;
      final gap = (o.position.x - u.position.x) * dir - reach;
      if (gap < -reach * 2) continue; // arkada kalmış
      if (gap <= r && gap < bestGap) {
        best = o;
        bestGap = gap;
      }
    }
    if (best != null) return best;
    final base = baseOf(u.team.opponent);
    final baseGap = (base.frontX - u.position.x) * dir - u.halfW;
    if (baseGap <= r) return base;
    return null;
  }

  /// Önünde yol tıkayan dost asker var mı?
  double advanceDistance(Unit u, double step) {
    for (final other in units) {
      if (!other.alive || identical(u, other)) continue;
      final ahead = (other.position.x - u.position.x) * u.team.dir;
      if (ahead > 0) {
        final gap = other.team == u.team ? 4.0 : min(u.def.range, 5.0);
        step = min(step, max(0.0, ahead - other.halfW - u.halfW - gap));
      }
    }
    return step;
  }

  double _spawnX(Team t) => t == Team.player ? kBaseW + 16 : kW - kBaseW - 16;

  bool spawnClear(Team team, UnitDef def) {
    final halfWidth = (def.mounted ? 28 : 13) * kUnitScale * kRowScale[1];
    return units.every((u) =>
        !u.alive ||
        (u.position.x - _spawnX(team)).abs() >= u.halfW + halfWidth + 4);
  }

  bool canEraUp(SideState s) {
    final next = eras[s.era].nextXp;
    return next != null && s.xp >= next;
  }

  // ---------------------------------------------------------------------------
  // Eylemler (oyuncu ve yapay zekâ ortak kullanır)

  bool enqueue(Team t, UnitDef def) {
    final s = sideOf(t);
    if (isOver || s.queue.length >= trainingCapacity || s.gold < def.cost)
      return false;
    s.gold -= def.cost;
    s.queue.add(def);
    return true;
  }

  /// Silahı kulenin ilk boş katına yerleştirir.
  bool buyWeapon(Team t, TowerWeaponDef w) {
    final s = sideOf(t);
    if (isOver || eraOfWeapon(w) > s.era || s.gold < w.cost) return false;
    final slot = s.firstEmptySlot;
    if (slot == null) {
      if (t == Team.player)
        showToast('Boş kat yok. Yeni kat ekle ya da bir silahı sat.', 2.5);
      return false;
    }
    s.gold -= w.cost;
    final weapon = TowerWeapon(team: t, slot: slot, def: w);
    s.slots[slot] = weapon;
    world.add(weapon);
    hud.towerRev.value++;
    return true;
  }

  /// Kuleye yeni bir kat ekler.
  bool buySlot(Team t) {
    final s = sideOf(t);
    if (isOver || s.slotCount >= kMaxTowerSlots) return false;
    final cost = kTowerSlotCosts[s.slotCount];
    if (s.gold < cost) return false;
    s.gold -= cost;
    s.slotCount++;
    hud.towerRev.value++;
    return true;
  }

  /// Kattaki silahı satar, maliyetin yarısını geri verir.
  void sellWeapon(Team t, int slot) {
    final s = sideOf(t);
    final w = s.slots[slot];
    if (isOver || w == null) return;
    s.gold += w.def.sellValue;
    w.removeFromParent();
    s.slots[slot] = null;
    hud.towerRev.value++;
  }

  void eraUp(Team t) {
    final s = sideOf(t);
    if (isOver || !canEraUp(s)) return;
    s.era++;
    final base = baseOf(t);
    base.maxHp += 600;
    base.hp += 600;
    if (t == Team.player) {
      feedback(FeedbackTier.medium);
      showToast('${eras[s.era].name} çağına geçtin!', 3);
    } else {
      showToast('$kEnemyName ${eras[s.era].name} çağına geçti!', 3);
    }
  }

  void useSpecial(Team t) {
    final s = sideOf(t);
    if (isOver || s.specialCd > 0) return;

    // Kara Tümen'in tek özel gücü ok yağmurudur (sadece Zor seviyede kullanır).
    if (t == Team.enemy) {
      s.specialCd = kEnemyVolleyCd;
      world.add(ArrowRain(team: t, damage: kEnemyVolleyDamage[s.era]));
      showToast('$kEnemyName ok yağdırıyor!', 2);
      return;
    }

    final sp = eras[s.era].special;
    final foes = units.where((u) => u.team != t && u.alive).toList()..shuffle();
    if (sp.kind != SpecialKind.mehter && foes.isEmpty) {
      showToast('Sahada hedef yok.', 1.5);
      return;
    }
    final targets = foes.take((2 * foes.length + 2) ~/ 3).toList();
    s.specialCd = sp.cooldown;
    switch (sp.kind) {
      case SpecialKind.raid:
        world.add(SteppeRaid(team: t, targets: targets));
        showToast('Bozkır akını! Atlı okçular yola çıktı.', 2);
      case SpecialKind.arrowRain:
        for (var i = 0; i < targets.length; i++) {
          final target = targets[i];
          world.add(Projectile(
            from: Vector2(target.position.x - 40, -30.0 - (i % 3) * 110),
            target: target,
            damage: target.hp + 1,
            bySpecial: true,
          ));
        }
        showToast('Ok yağmuru!', 2);
      case SpecialKind.mehter:
        s.buffT = sp.power;
        for (final target in targets) {
          world.add(Projectile(
              from: baseOf(t).hitPoint,
              target: target,
              kind: ProjKind.ball,
              damage: target.hp + 1,
              bySpecial: true));
        }
        showToast('Mehter çalıyor! Askerlerin güçlendi.', 3);
    }
  }

  // HUD butonlarının çağırdığı kısayollar
  void buyUnit(int index) =>
      enqueue(Team.player, eras[player.era].units[index]);
  void buyPlayerWeapon(TowerWeaponDef w) => buyWeapon(Team.player, w);
  void buyPlayerSlot() => buySlot(Team.player);
  void sellPlayerWeapon(int slot) => sellWeapon(Team.player, slot);

  void toggleTowerPanel() {
    if (overlays.isActive('tower')) {
      overlays.remove('tower');
    } else {
      overlays.add('tower');
    }
  }

  void usePlayerSpecial() => useSpecial(Team.player);
  void playerEraUp() => eraUp(Team.player);

  // ---------------------------------------------------------------------------
  // Olaylar

  void onUnitKilled(Unit u) {
    units.remove(u);
    final killer = sideOf(u.team.opponent);
    final rate = u.killedBySpecial ? kSpecialKillRate : 1.0;
    final goldRate =
        killer.team == Team.player ? kPlayerKillGoldRate : kEnemyKillGoldRate;
    final reward = (u.def.cost * goldRate * rate).roundToDouble();
    killer.gold += reward;
    killer.xp += u.def.cost * rate;
    if (killer.team == Team.player && reward > 0) {
      world.add(FloatingText(
          '+${reward.toInt()}',
          Vector2(u.position.x, u.position.y - u.size.y - 6),
          const Color(0xFFFFD166)));
    }
  }

  /// Bir olaya orantılı geri bildirim: sarsıntı ve (büyük olaylarda) kısa donma.
  /// Sarsıntı sadece kamerayı oynatır; askerlerin konumuna dokunmaz.
  void feedback(FeedbackTier tier) {
    switch (tier) {
      case FeedbackTier.small:
        _trauma = min(1.0, _trauma + 0.12);
      case FeedbackTier.medium:
        _trauma = min(1.0, _trauma + 0.35);
        _hitStop = max(_hitStop, 0.05);
      case FeedbackTier.large:
        _trauma = min(1.0, _trauma + 0.8);
        _hitStop = max(_hitStop, 0.12);
    }
  }

  void onBaseDestroyed(Team loser) {
    if (isOver) return;
    isOver = true;
    hud.win.value = loser == Team.enemy;
    _syncHud();
    feedback(FeedbackTier.large);
    // Yıkılışı görmek için ekran kısa bir süre daha akar, sonra oyun sonu açılır.
    _endDelay = hud.win.value ? 1.5 : 1.0;
  }

  void _showGameOver() {
    _trauma = 0;
    camera.viewfinder.position = Vector2.zero();
    ads.gameplayStop();
    pauseEngine();
    overlays.add('gameOver');
  }

  void _updateFeel(double realDt) {
    if (_trauma <= 0) return;
    _trauma = max(0, _trauma - 1.2 * realDt);
    _shakeT += realDt * 30;
    final s = hud.shakeOn.value ? _trauma * _trauma : 0.0;
    // Rastgele titreme yerine farklı hızlarda sinüsler: yumuşak sarsıntı.
    camera.viewfinder.position = _trauma == 0
        ? Vector2.zero()
        : Vector2(12 * s * sin(_shakeT * 1.7), 8 * s * sin(_shakeT * 2.3));
  }

  void showToast(String text, double seconds) {
    hud.toast.value = text;
    _toastT = seconds;
  }

  // ---------------------------------------------------------------------------
  // Döngü

  @override
  void update(double dt) {
    // Sekme değiştirince oluşan dev adımları sınırla.
    final realDt = min(dt, 1 / 20);
    _updateFeel(realDt);
    dt = realDt;
    if (_hitStop > 0) {
      _hitStop = max(0, _hitStop - realDt);
      dt *= 0.05;
    }
    super.update(dt);
    if (isOver) {
      if (_endDelay > 0) {
        _endDelay -= realDt;
        if (_endDelay <= 0) _showGameOver();
      }
      return;
    }

    for (final s in [player, enemy]) {
      final mult = s.team == Team.enemy
          ? 2 * ai.incomeMult * difficulty.incomeAdjustment
          : 1.0;
      final base = s.team == Team.player ? kPlayerIncomeBase : kEnemyIncomeBase;
      s.gold += (base + s.era * kIncomePerEra) * mult * dt;
      if (s.specialCd > 0) s.specialCd = max(0, s.specialCd - dt);
      if (s.buffT > 0) s.buffT = max(0, s.buffT - dt);
      _train(s, dt);
    }
    if (adGoldCd > 0) adGoldCd = max(0, adGoldCd - dt);
    ai.update(dt);

    if (_toastT > 0) {
      _toastT -= realDt;
      if (_toastT <= 0) hud.toast.value = null;
    }
    _syncHud();
  }

  void _train(SideState s, double dt) {
    if (s.queue.isEmpty) return;
    final def = s.queue.first;
    s.trainT = min(s.trainT + dt, def.trainTime);
    if (s.trainT >= def.trainTime && spawnClear(s.team, def)) {
      final u = Unit(def: def, team: s.team, x: _spawnX(s.team));
      units.add(u);
      world.add(u);
      s.queue.removeAt(0);
      s.trainT = 0;
    }
  }

  void _syncHud() {
    hud.gold.value = player.gold.floor();
    hud.xp.value = player.xp.floor();
    hud.era.value = player.era;
    hud.queue.value = player.queue.length;
    hud.trainPct.value = player.queue.isEmpty
        ? 0
        : (player.trainT / player.queue.first.trainTime * 100).round();
    hud.specialCd.value = player.specialCd.ceil();
    hud.adGoldCd.value = adGoldCd.ceil();
    hud.difficulty.value = difficulty;
  }

  // ---------------------------------------------------------------------------
  // Duraklatma, zorluk, reklam, yeniden başlatma

  void pauseGame() {
    if (isOver || paused) return;
    ads.gameplayStop();
    pauseEngine();
    overlays.add('pause');
  }

  void resumeGame() {
    overlays.remove('pause');
    resumeEngine();
    ads.gameplayStart();
  }

  /// Zorluğu değiştirir ve oyunu yeniden başlatır.
  Future<void> setDifficulty(Difficulty d) async {
    difficulty = d;
    hud.difficulty.value = d;
    await restart();
  }

  Future<void> rewardedGold() async {
    if (isOver || adGoldCd > 0) return;
    ads.gameplayStop();
    pauseEngine();
    final ok = await ads.rewardedBreak();
    resumeEngine();
    ads.gameplayStart();
    if (ok) {
      final amount = 100 * (player.era + 1);
      player.gold += amount;
      adGoldCd = _adGoldCooldown;
      showToast('+$amount altın kazandın!', 2);
    }
  }

  Future<void> continueWithAd() async {
    if (!isOver || hud.win.value || hud.continueUsed.value) return;
    final ok = await ads.rewardedBreak();
    if (!ok) return;
    for (final u in units.where((u) => u.team == Team.enemy).toList()) {
      units.remove(u);
      u.removeFromParent();
    }
    playerBase.hp = playerBase.maxHp * 0.5;
    hud.continueUsed.value = true;
    isOver = false;
    overlays.remove('gameOver');
    resumeEngine();
    ads.gameplayStart();
    showToast('Ordun yeniden toparlandı!', 3);
  }

  Future<void> restart() async {
    overlays.remove('gameOver');
    overlays.remove('pause');
    overlays.remove('tower');
    await ads.commercialBreak();
    _resetState();
    resumeEngine();
    ads.gameplayStart();
  }

  void _resetState() {
    for (final c in world.children.whereType<Transient>().toList()) {
      c.removeFromParent();
    }
    units.clear();
    player.reset(startGold: difficulty.playerStartGold);
    enemy.reset(startGold: 175);
    playerBase.reset();
    enemyBase.reset();
    ai.reset();
    adGoldCd = 0;
    isOver = false;
    _trauma = 0;
    _hitStop = 0;
    _endDelay = 0;
    camera.viewfinder.position = Vector2.zero();
    hud.towerRev.value++;
    hud.win.value = false;
    hud.continueUsed.value = false;
    showToast(
        'Asker yetiştir, $kEnemyName\'in kalesini yık! (${difficulty.label})',
        5);
    _syncHud();
  }
}
