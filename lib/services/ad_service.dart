/// Reklam ve portal olaylarının tek bir arayüzü.
///
/// Oyun kodu sadece bu sınıfı bilir. Her yayın kanalı için ayrı bir
/// uygulama yazılır:
///  - Poki: poki-sdk (gameplayStart/Stop, commercialBreak, rewardedBreak)
///  - CrazyGames: CrazyGames SDK (gameplayStart/Stop, midgame/rewarded ad)
///  - Google Play: AdMob (geçiş ve ödüllü reklam)
/// Böylece aynı oyun kodu her platforma çıkar.
abstract class AdService {
  /// Oyun yüklenip oynanabilir hâle geldiğinde.
  void loadingFinished() {}

  /// Oyuncu aktif olarak oynamaya başladığında / devam ettiğinde.
  void gameplayStart() {}

  /// Oyun durduğunda (duraklatma, oyun sonu, reklam öncesi).
  void gameplayStop() {}

  /// Doğal molalarda gösterilen geçiş reklamı (ör. yeniden başlatmadan önce).
  Future<void> commercialBreak() async {}

  /// Ödüllü reklam. Oyuncu reklamı sonuna kadar izlediyse true döner.
  Future<bool> rewardedBreak();
}

/// Geliştirme sırasında kullanılan sahte reklam servisi.
/// Reklam yerine kısa bir bekleme yapar ve her zaman ödül verir.
class DebugAdService extends AdService {
  @override
  Future<bool> rewardedBreak() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return true;
  }
}
