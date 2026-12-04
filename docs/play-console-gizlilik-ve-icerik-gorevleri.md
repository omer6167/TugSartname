# Google Play Console — Gizlilik ve içerik görevleri

Bu çalışma listesi `Bozkırdan Cihana` uygulamasının mevcut koduna göre hazırlandı. Play Console'daki yanıtları, yükleyeceğin AAB'nin gerçek içeriğiyle aynı tut.

## 1. Gizlilik politikasını yayınla

- [ ] `docs/gizlilik-politikasi.md` içindeki geliştirici görünen adını ve iletişim e-postasını doldur.
- [ ] Taslağı kamuya açık, giriş istemeyen, dünya genelinden erişilebilir HTTPS web sayfasında yayınla. Play Console için PDF veya yalnızca bu depo içinde duran Markdown dosyası uygun bir politika URL'si değildir.
- [ ] Web sayfası bağlantısını Play Console'da **Mağaza girişi > Uygulama gizliliği > Gizlilik politikası** alanına ekle.
- [ ] Aynı politika bağlantısını uygulamanın içinde erişilebilir hâle getir. Şu an uygulama arayüzünde böyle bir bağlantı yok.

## 2. Veri güvenliği formu — mevcut kod için taslak yanıtlar

Bu yanıtlar yalnızca mevcut Android yapısında gerçek reklam, analiz, hata raporlama veya çevrimiçi servis bulunmadığı sürece geçerlidir.

- [ ] **Uygulama gerekli kullanıcı verisi türlerinden herhangi birini topluyor veya paylaşıyor mu?** Hayır.
- [ ] **Uygulama kullanıcı hesabı oluşturulmasına izin veriyor mu?** Hayır.
- [ ] **Uygulama içinden veri silme talebi süreci var mı?** Hesap ve sunucuda tutulan kullanıcı verisi bulunmadığından uygulanamaz; formun mevcut seçeneklerine göre yanıtla.
- [ ] Yanıtları son AAB'deki tüm SDK'ları ve uygulama sürümünü inceleyerek doğrula.

## 3. Reklam beyanı ve ödül düğmeleri — yayın engeli

- [ ] Oyundaki “Reklam izle” ve reklam simgeli düğmeleri gerçek reklam SDK'sı ekleyerek çalışır hâle getir **veya** gerçek reklam eklenmeyecekse metinlerini/işlevlerini reklam izlenimi vermeyecek şekilde değiştir.
- [ ] Bu düzeltmeden sonra “Uygulamanız reklam içeriyor mu?” Play Console sorusunu gerçek sürüme göre yanıtla.
- [ ] AdMob veya başka reklam/analiz SDK'sı eklenirse gizlilik politikasını ve Veri Güvenliği yanıtlarını SDK'nın aktardığı verileri kapsayacak şekilde yeniden düzenle.

## 4. Uygulama içeriği beyanları

- [ ] **Hedef kitle ve içerik:** hedef yaş gruplarını bilinçli seç. Çocukları hedef kitleye dahil edersen Aileler politikası ve ilişkili gereklilikleri ayrıca tamamla.
- [ ] **İçerik derecelendirmesi:** IARC anketini oyunun kurgusal savaş/savaşçı içeriğini doğru anlatarak tamamla.
- [ ] **Reklamlar:** yukarıdaki reklam düzeltmesinden sonra beyanı yap.
- [ ] **Uygulamaya erişim:** giriş veya kısıtlı bölüm yoksa inceleme ekibi için erişim bilgisi gerekmediğini belirt.
- [ ] **Hassas izinler:** mevcut ana Android manifestinde hassas izin görünmüyor; yükleyeceğin son paketin izinlerini yeniden kontrol et.
- [ ] **Uygulama kategorisi ve mağaza bilgileri:** oyunu Oyun kategorisinde listele; açıklama, simge, ekran görüntüleri ve destek/geliştirici iletişim bilgilerini ekle.

## Açık bilgiler

- Play Store'da görünecek geliştirici adı: **belirlenecek**
- Gizlilik iletişim e-postası: **belirlenecek**
- Gizlilik politikası HTTPS URL'si: **yayınlanacak**
- Hedef yaş grubu: **Ömer tarafından seçilecek**
- Gerçek reklam kararı: **yayın öncesi netleştirilecek**
