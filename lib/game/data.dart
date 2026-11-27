import 'dart:ui';

/// Oyun dünyası ölçüleri (sabit çözünürlük, 16:9).
const double kW = 1280;
const double kH = 720;
const double kGroundY = 563;
const double kBaseW = 140;
const double kBaseH = 230;

/// Oyunun adı.
const String kGameTitle = 'Bozkırdan Cihana';

/// Uluslararası alt başlık (portallar ve mağaza için).
const String kGameTitleIntl = 'From Steppe to Empire';

/// Düşman ordusunun adı. Tümen: eski Türk ordusunda 10.000 kişilik birlik.
/// Gerçek bir millete, dine ya da tarihî kişiye karşılık gelmez.
const String kEnemyName = 'Kara Tümen';

/// Askerlerin çizim ölçeği (mobilde okunabilirlik için).
const double kUnitScale = 1.25;

/// 2.5D derinlik sıraları: 0 arka, 1 orta, 2 ön. Arka sıra ekranda daha
/// yukarıda ve daha küçük çizilir. Savaş mantığı sadece x eksenini kullanır;
/// sıralar görsel derinlik ve yan yana dizilme sağlar.
/// Bozkır akını sahadaki düşmanların en az bu kadarını öldürür (yukarı yuvarlanır).
const double kRaidKillFraction = 2 / 3;

const int kRows = 3;
const List<double> kRowY = [kGroundY - 4, kGroundY + 14, kGroundY + 32];
const List<double> kRowScale = [0.88, 0.96, 1.04];

/// Asker sahaya çıkarken önce bu sırayı dener (orta, ön, arka).
const List<int> kRowOrder = [1, 2, 0];

/// Geri bildirim (game feel) seviyeleri.
enum FeedbackTier { small, medium, large }

/// Overshoot'lu yumuşatma: 0→1 giderken 1'i biraz aşıp geri oturur.
double easeOutBack(double x) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  final t = x - 1;
  return 1 + c3 * t * t * t + c1 * t * t;
}

// Denge ayarları -------------------------------------------------------------

/// Öldürülen askerin maliyetinin kaçta kaçı altın olarak kazanılır.
/// Oyuncu daha cömert ödül alır; düşman yapay zekâsı zaten gelir çarpanıyla ayarlanır.
const double kPlayerKillGoldRate = 0.85;
const double kEnemyKillGoldRate = 0.6;

/// Saniyede pasif altın: taban + çağ başına artış.
const double kPlayerIncomeBase = 3;
const double kEnemyIncomeBase = 2;
const double kIncomePerEra = 2.5;

/// Özel güçle öldürülen askerden gelen altın ve tecrübe çarpanı
/// (özel güçlerin oyunu tek başına kazandırmaması için).
const double kSpecialKillRate = 0.5;

/// Oyun başında özel gücün dolma süresi.
const double kFirstSpecialCd = 30;

/// Düşmanın (Kara Tümen) çağa göre ok yağmuru hasarı (sadece Zor seviyede).
const List<double> kEnemyVolleyDamage = [25, 55, 110];
const double kEnemyVolleyCd = 70;

/// Zorluk seviyeleri. Tüm farklar düşman yapay zekâsında ve başlangıç
/// altınında; birlik değerleri her seviyede aynı.
enum Difficulty {
  easy(
    label: 'Kolay',
    aiIncome: 0.55,
    aiRampSeconds: 2400,
    warmupSeconds: 75,
    aiMaxQueue: 1,
    playerStartGold: 300,
    aiUsesVolley: false,
  ),
  normal(
    label: 'Normal',
    aiIncome: 0.75,
    aiRampSeconds: 1400,
    warmupSeconds: 50,
    aiMaxQueue: 2,
    playerStartGold: 250,
    aiUsesVolley: false,
  ),
  hard(
    label: 'Zor',
    aiIncome: 0.95,
    aiRampSeconds: 800,
    warmupSeconds: 25,
    aiMaxQueue: 3,
    playerStartGold: 200,
    aiUsesVolley: true,
  );

  const Difficulty({
    required this.label,
    required this.aiIncome,
    required this.aiRampSeconds,
    required this.warmupSeconds,
    required this.aiMaxQueue,
    required this.playerStartGold,
    required this.aiUsesVolley,
  });

  final String label;

  /// Düşman gelir çarpanı (oyuncu = 1.0).
  final double aiIncome;
  double get incomeAdjustment => switch (this) {
        Difficulty.easy => 1.0,
        Difficulty.normal => 1.08,
        Difficulty.hard => 1.12,
      };

  /// Gelir çarpanının +1 artması için geçen süre (saniye). Küçük = hızlı tırmanış.
  final double aiRampSeconds;

  /// Oyunun başındaki "ısınma" süresi: düşman yavaş ve sadece hafif birlik yollar.
  final double warmupSeconds;
  final int aiMaxQueue;
  final double playerStartGold;
  final bool aiUsesVolley;
}

enum Team {
  player,
  enemy;

  /// Yürüme yönü: oyuncu sağa (+1), düşman sola (-1).
  double get dir => this == Team.player ? 1 : -1;
  Team get opponent => this == Team.player ? Team.enemy : Team.player;
}

enum UnitRole { melee, ranged, cavalry }

enum Hat { bork, kalpak, migfer, akBork, kask }

enum Weapon { sword, spear, mace, bow, musket }

class UnitDef {
  const UnitDef({
    required this.name,
    required this.role,
    required this.cost,
    required this.hp,
    required this.damage,
    required this.attackCooldown,
    required this.range,
    required this.speed,
    required this.trainTime,
    required this.coat,
    required this.trim,
    required this.hat,
    required this.weapon,
    this.mounted = false,
  });

  final String name;
  final UnitRole role;
  final int cost;
  final double hp;
  final double damage;
  final double attackCooldown;
  final double range;
  final double speed;
  final double trainTime;
  final Color coat;
  final Color trim;
  final Hat hat;
  final Weapon weapon;
  final bool mounted;

  bool get isRanged => role == UnitRole.ranged;
}

/// Kule silahlarının görünümü ve mermisi.
enum WeaponLook { archer, fireArcher, crossbow, catapult, cannon, mortar }

/// Kulenin bir katına yerleştirilen savunma silahı.
class TowerWeaponDef {
  const TowerWeaponDef({
    required this.name,
    required this.look,
    required this.cost,
    required this.damage,
    required this.cooldown,
    required this.range,
    this.splash = 0,
  });

  final String name;
  final WeaponLook look;
  final int cost;
  final double damage;
  final double cooldown;
  final double range;

  /// Alan hasarı yarıçapı (0: tek hedef).
  final double splash;

  /// Satınca geri alınan altın.
  int get sellValue => cost ~/ 2;
}

/// Kule katları. 1. kat baştan hazır, diğerleri satın alınır.
const int kMaxTowerSlots = 3;
const List<int> kTowerSlotCosts = [0, 200, 500];

enum SpecialKind { raid, arrowRain, mehter }

class SpecialDef {
  const SpecialDef({
    required this.name,
    required this.kind,
    required this.cooldown,
    required this.power,
    this.maxTargets = 0,
  });

  final String name;
  final SpecialKind kind;
  final double cooldown;

  /// Hasar (kurtlar, ok yağmuru) ya da süre saniyesi (mehter).
  final double power;

  /// En fazla kaç düşmana hasar verir (0: sınırsız).
  final int maxTargets;
}

class EraDef {
  const EraDef({
    required this.name,
    required this.nextXp,
    required this.units,
    required this.weapons,
    required this.special,
  });

  final String name;

  /// Bir sonraki çağa geçmek için gereken tecrübe. Son çağda null.
  final int? nextXp;
  final List<UnitDef> units;

  /// Bu çağda açılan kule silahları (önceki çağlarınkiler de kullanılabilir).
  final List<TowerWeaponDef> weapons;
  final SpecialDef special;
}

const _gold = Color(0xFFD9A441);

/// Bozkır akınında yola çıkan atlı okçu (sadece görünüm için kullanılır).
const UnitDef kRaiderDef = UnitDef(
  name: 'Akın atlısı',
  role: UnitRole.ranged,
  cost: 0,
  hp: 1,
  damage: 0,
  attackCooldown: 1,
  range: 0,
  speed: 0,
  trainTime: 0,
  coat: Color(0xFFB33A2E),
  trim: _gold,
  hat: Hat.bork,
  weapon: Weapon.bow,
  mounted: true,
);

const List<EraDef> eras = [
  EraDef(
    name: 'Bozkır',
    nextXp: 600,
    units: [
      UnitDef(
        name: 'Bozkır yayası',
        role: UnitRole.melee,
        cost: 15,
        hp: 60,
        damage: 9,
        attackCooldown: 0.9,
        range: 6,
        speed: 46,
        trainTime: 1.0,
        coat: Color(0xFFB33A2E),
        trim: _gold,
        hat: Hat.bork,
        weapon: Weapon.sword,
      ),
      UnitDef(
        name: 'Bozkır okçusu',
        role: UnitRole.ranged,
        cost: 25,
        hp: 40,
        damage: 8,
        attackCooldown: 1.3,
        range: 200,
        speed: 42,
        trainTime: 1.5,
        coat: Color(0xFF7A4A26),
        trim: _gold,
        hat: Hat.bork,
        weapon: Weapon.bow,
      ),
      UnitDef(
        name: 'Bozkır atlısı',
        role: UnitRole.cavalry,
        cost: 60,
        hp: 150,
        damage: 18,
        attackCooldown: 1.1,
        range: 8,
        speed: 70,
        trainTime: 2.5,
        coat: Color(0xFFB33A2E),
        trim: _gold,
        hat: Hat.kalpak,
        weapon: Weapon.spear,
        mounted: true,
      ),
    ],
    weapons: [
      TowerWeaponDef(
        name: 'Okçu',
        look: WeaponLook.archer,
        cost: 100,
        damage: 10,
        cooldown: 1.3,
        range: 260,
      ),
      TowerWeaponDef(
        name: 'Ateşli ok',
        look: WeaponLook.fireArcher,
        cost: 180,
        damage: 12,
        cooldown: 2.0,
        range: 260,
        splash: 45,
      ),
    ],
    special: SpecialDef(
      name: 'Bozkır akını',
      kind: SpecialKind.raid,
      cooldown: 55,
      power:
          0, // Akın hasar değil, öldürme oranıyla çalışır (kRaidKillFraction).
    ),
  ),
  EraDef(
    name: 'Selçuklu',
    nextXp: 2000,
    units: [
      UnitDef(
        name: 'Gulam',
        role: UnitRole.melee,
        cost: 40,
        hp: 160,
        damage: 22,
        attackCooldown: 0.9,
        range: 6,
        speed: 46,
        trainTime: 1.2,
        coat: Color(0xFF1F6F8B),
        trim: _gold,
        hat: Hat.migfer,
        weapon: Weapon.mace,
      ),
      UnitDef(
        name: 'Atlı okçu',
        role: UnitRole.ranged,
        cost: 75,
        hp: 120,
        damage: 20,
        attackCooldown: 1.2,
        range: 230,
        speed: 60,
        trainTime: 2.0,
        coat: Color(0xFF1F6F8B),
        trim: _gold,
        hat: Hat.migfer,
        weapon: Weapon.bow,
        mounted: true,
      ),
      UnitDef(
        name: 'Ağır süvari',
        role: UnitRole.cavalry,
        cost: 160,
        hp: 420,
        damage: 45,
        attackCooldown: 1.1,
        range: 8,
        speed: 70,
        trainTime: 3.0,
        coat: Color(0xFF16485A),
        trim: _gold,
        hat: Hat.migfer,
        weapon: Weapon.spear,
        mounted: true,
      ),
    ],
    weapons: [
      TowerWeaponDef(
        name: 'Arbalet',
        look: WeaponLook.crossbow,
        cost: 300,
        damage: 32,
        cooldown: 1.4,
        range: 280,
      ),
      TowerWeaponDef(
        name: 'Mancınık',
        look: WeaponLook.catapult,
        cost: 450,
        damage: 40,
        cooldown: 3.0,
        range: 320,
        splash: 70,
      ),
    ],
    special: SpecialDef(
      name: 'Ok yağmuru',
      kind: SpecialKind.arrowRain,
      cooldown: 55,
      power: 80,
    ),
  ),
  EraDef(
    name: 'Osmanlı',
    nextXp: null,
    units: [
      UnitDef(
        name: 'Azap',
        role: UnitRole.melee,
        cost: 100,
        hp: 420,
        damage: 55,
        attackCooldown: 0.9,
        range: 6,
        speed: 46,
        trainTime: 1.2,
        coat: Color(0xFF3F6B3A),
        trim: _gold,
        hat: Hat.kalpak,
        weapon: Weapon.sword,
      ),
      UnitDef(
        name: 'Yeniçeri',
        role: UnitRole.ranged,
        cost: 180,
        hp: 300,
        damage: 70,
        attackCooldown: 1.6,
        range: 240,
        speed: 42,
        trainTime: 2.0,
        coat: Color(0xFF2E4A8B),
        trim: _gold,
        hat: Hat.akBork,
        weapon: Weapon.musket,
      ),
      UnitDef(
        name: 'Sipahi',
        role: UnitRole.cavalry,
        cost: 380,
        hp: 1000,
        damage: 110,
        attackCooldown: 1.1,
        range: 8,
        speed: 70,
        trainTime: 3.0,
        coat: Color(0xFFB33A2E),
        trim: _gold,
        hat: Hat.migfer,
        weapon: Weapon.spear,
        mounted: true,
      ),
    ],
    weapons: [
      TowerWeaponDef(
        name: 'Balyemez topu',
        look: WeaponLook.cannon,
        cost: 700,
        damage: 95,
        cooldown: 1.9,
        range: 300,
      ),
      TowerWeaponDef(
        name: 'Humbara',
        look: WeaponLook.mortar,
        cost: 900,
        damage: 80,
        cooldown: 3.2,
        range: 330,
        splash: 90,
      ),
    ],
    special: SpecialDef(
      name: 'Mehter',
      kind: SpecialKind.mehter,
      cooldown: 60,
      power: 8,
    ),
  ),
];

/// [era] çağına kadar açılmış bütün kule silahları.
List<TowerWeaponDef> weaponsUpTo(int era) =>
    [for (var i = 0; i <= era; i++) ...eras[i].weapons];

/// Silahın ait olduğu çağ.
int eraOfWeapon(TowerWeaponDef w) =>
    eras.indexWhere((e) => e.weapons.contains(w));
