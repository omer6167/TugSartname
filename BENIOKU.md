# Bozkırdan Cihana — v1

2D tek şerit savaş oyunu. Flutter + Flame. Web (Poki / CrazyGames) ve Android (Google Play) için tek kod.

## İlk çalıştırma

Bu klasörde bir terminal açın (Flutter kurulu olmalı, `flutter --version` ile kontrol edin):

```
flutter create --project-name tug --platforms=web,android .
flutter pub get
flutter run -d chrome
```

`flutter create` sadece eksik platform klasörlerini (web/, android/) oluşturur, mevcut `lib/` dosyalarına dokunmaz.

Android telefonda denemek için telefonu USB ile bağlayıp `flutter run` yazın.

## Web derlemesi ve boyut ölçümü

```
flutter build web --release --wasm --no-web-resources-cdn
```

Çıktı `build/web` klasörüne gelir. `--no-web-resources-cdn` sayesinde Flutter'ın motor dosyaları Google'ın CDN'inden değil, oyunla birlikte sunulur (Poki dış servis istemiyor).

## Nasıl oynanır

- Alttaki butonlarla asker yetiştir. Askerler sırayla eğitilip sahaya çıkar (en fazla 5 sırada).
- Öldürdüğün her düşman altın ve tecrübe kazandırır. Ayrıca zamanla pasif altın gelir.
- Tecrübe dolunca "Çağ atla": Bozkır → Selçuklu → Osmanlı. Her çağda yeni birlikler, kule ve özel güç açılır.
- Kule: Üssün önünde katlı bir kule var (en fazla 3 kat). "Kule" butonuyla paneli aç, silah seç; silah ilk boş kata yerleşir. Dolu kata dokununca silah yarı fiyatına satılır. Her çağ iki silah açar: Okçu ve Ateşli ok (Bozkır), Arbalet ve Mancınık (Selçuklu), Balyemez topu ve Humbara (Osmanlı). Ateşli ok, mancınık ve humbara alana hasar verir.
- Özel güç (Bozkır akını, Ok yağmuru, Mehter) belli aralıklarla kullanılır.
- Kara Tümen'in kalesini yık.

## Zorluk seviyeleri

Duraklatma ve oyun sonu ekranından seçilir (Kolay / Normal / Zor). Fark sadece düşman yapay zekâsında ve başlangıç altınında:
düşmanın geliri, ne kadar hızlı güçlendiği, oyun başındaki "ısınma" süresi ve aynı anda kaç asker yetiştirebildiği.
Zor seviyede Kara Tümen de ok yağmuru kullanır. Tüm değerler `lib/game/data.dart` içindeki `Difficulty` bölümünde.

## Klasör yapısı

```
lib/
  main.dart              uygulama girişi, arayüz katmanları
  game/
    data.dart            çağlar, birlikler, kuleler, özel güçler (denge ayarı burada)
    tug_game.dart        oyun döngüsü, ekonomi, kurallar
    components.dart      asker, üs, kule, mermi, özel güç efektleri
    painter.dart         tüm çizimler (görsel dosyası yok)
    enemy_ai.dart        düşman yapay zekâsı
  services/
    ad_service.dart      reklam arayüzü (şimdilik sahte; Poki/CrazyGames/AdMob eklenecek)
  ui/
    hud.dart             oyun içi arayüz
    panels.dart          oyun sonu ve duraklatma ekranları
    tower_panel.dart     kule paneli (katlar ve silahlar)
```

## Bilinen eksikler (v1 sonrası)

- Ses ve müzik yok.
- Gerçek reklam SDK'ları bağlı değil (`DebugAdService` her ödüllü reklamı 0,6 sn sonra "izlendi" sayar).
- Denge değerleri ilk tahmin; oynayarak ayarlanacak (`data.dart`).
- Web için Türkçe karakterleri garanti etmek adına font paketlenecek.
