# EmuPaint — Devam Notu

Son güncelleme: 23 Aralık 2026. Yeni bir Claude oturumu bu dosyayı **ilk iş olarak** okumalı.

## 0. Kısaca durum

- **EmuPaint 1.0 App Store'da yayında.**
- **1.1.0 (build 1) 23 Aralık 2026'da App Store incelemesine gönderildi** ("Waiting for Review"). Metinleri `docs/APP_STORE_BASVURU.md` bölüm 7'de. Build 2 de yüklendi; uygulama kodu aynı, kullanılmadı.
- 1.1.0 gönderildiğinde **gerçek iPhone'da henüz denenmemişti**. TestFlight'ta "emugroup" iç test grubuna açık.
- 1.0'ın build'i: Codemagic'te `main`'den alınan en yeni build. Bez düzeltmesi, Fotoğraflar izni düzeltmesi ve palet bildirimi düzeltmesi bu build'de var (commit `0dcf344`).
- Yayın şekli **Manual release**: onay gelse de kendiliğinden yayınlanmaz. Kullanıcı "yayınla" demeden **Release This Version**'a basılmaz.
- **Google Play'e şimdilik başvurulmayacak** (kullanıcı kararı).

- **21 Aralık: `main`'e yeni modlar ve açılış animasyonu eklendi (1.1 içeriği).** 1.0 build'inde bunlar **yok**. `pubspec` sürümü 1.1.0 yapıldı. Yeni mağaza görselleri `store_assets/appstore_1.1/` içinde (tr ve en).

## 1. Sıradaki adım

| Apple'dan gelen | Yapılacak |
|---|---|
| **Onay** ("Pending Developer Release") | Kullanıcıya sor, "yayınla" derse App Store Connect → 1.1.0 → **Release This Version**. Sonra App Store'da sürümü ve fiyatı kontrol et. |
| **Ret / "Information Needed"** | Kullanıcıdan mesajın **tamamını** iste, madde madde oku. Gerekirse kodu düzelt, Codemagic'ten yeni build al, İngilizce cevabı yaz. Cevap **Resolution Center → Reply** ile yeni build'le birlikte gönderilir. Bunu kullanıcıya en başta söyle. |

**Kullanıcıdan beklenen:** 1.1.0'ı TestFlight'tan iPhone'da denemek.

## 2. Kullanıcı hakkında (önemli)

- Türkçe, samimi konuşur ("kral"). Kısa, adım adım, kopyala-yapıştır hazır talimat ister.
- Mac'i yok: iOS derlemesi **Codemagic** ile. Windows + Flutter 3.50.3 kurulu, testler yerelde çalışıyor. Klasör yolu çok uzunsa testler `ShaderCompilerException` verir: projeyi kısa yollu bir klasöre kopyalayıp orada çalıştır.
- Windows'ta `git config core.longpaths true` gerekli, yoksa bazı iOS dosyaları açılmıyor.
- Aynı repoda bazen başka oturumlar da çalışıyor: push etmeden önce **her zaman `git pull --rebase`**.

## 3. Kurallar (bütün EMU uygulamaları için)

1. **Bundle ID / paket adı `.app` ile biter.** EmuPaint: `com.emupaint.app`.
2. **Apple ret dersleri** (EmuEzan, EmuFit, EmuAstro, EmuMini, EmuMakroFiş'te yaşandı). Her gönderimden önce kontrol et:
   - **2.1(b):** Uygulama içi satın alma yoksa uygulamada, yasal metinlerde, sitede ve mağaza metninde *premium / abone / ücret / satın / reklam / deneme / pro / plus* gibi ifade **olmaz**. Kök ile ara (Türkçe ekler değişir): `abone|subscri|premium|ücret|satın|purchas|deneme|trial|reklam`. Onay pencerelerine de bak.
   - **2.5.4:** `UIBackgroundModes` içindeki her mod gerçekten çalışmalı. Kullanılmayanı sil. (EmuPaint'te hiç yok.)
   - **2.1 Information Needed:** İlk gönderimde inceleme notuna 6 madde yazılır (ekran kaydı, amaç ve kitle, nasıl incelenir, dış servisler, bölge farkı, lisans/UGC). **Gerçek cihazda ekran kaydı** eklenir ve göndermeden önce kare kare izlenir.
   - **4.3 Spam:** Kalabalık kategoride ad ve açıklama benzersiz özellikle başlar. Göndermeden önce kullanıcıyı uyar.
   - **iPad:** İnceleme genelde iPad Air'de yapılır; iPad düzenini kontrol et.
   - **Ekran görüntüsü:** iPhone **1179×2556**, iPad **2064×2752** (yatay 2752×2064), **RGB, alfa yok**. 1290×2796 ve 1320×2868 kabul edilmedi.
   - Gizlilik URL'sini vermeden önce `curl` ile 200 döndüğünü kontrol et.
   - AB ülkeleri (DSA) ve Çin kapatılır.
   - Video yüklenmezse: H.264 MP4'e çevir ve küçült (`ffmpeg`, 720p).
3. **Fiyat kararı:** EmuPaint **39,90 TL peşin ücretli, reklamsız, uygulama içi satın alma yok.** (İlk plan 29,99 TL idi; kullanıcı 23 Aralık 2026'da mağazadaki 39,90 TL'de kalmaya karar verdi.) Kullanıcı reklamı sordu, sonra reklamsızda karar kıldı. AdMob ekleme.

## 4. Uygulama bilgileri

| Konu | Değer |
|---|---|
| Repo | `github.com/halilcuneytturhan/emupaint`, dal `main` |
| Teknoloji | Flutter (Dart ^3.14.2, Flutter 3.50.2), iOS 15+, iPhone + iPad |
| Bundle ID | `com.emupaint.app` (iOS + Android `applicationId`). Android `namespace` / Kotlin paketi `com.emupaint.emupaint` kaldı, mağazayı etkilemez. |
| Sürüm | 1.1.0, build numarası Codemagic `$BUILD_NUMBER` |
| Codemagic | `codemagic.yaml` → workflow `ios-app-store`, ASC entegrasyonu **"EmuFit ASC"** (bütün EMU uygulamalarında ortak). Build'i App Store Connect'e yükler; `submit_to_testflight: false`, yani dış testçi incelemesine göndermez. İmza profili: `emupaint_app_store_2` ("EmuPaint App Store 2"); `emupaint_app_store` eski, kullanılmıyor. |
| GitHub Actions | `.github/workflows/build.yml`: test, imzasız iOS, Android |
| Ağ / reklam / analitik / IAP | Yok. Resimler yalnız cihazda. |
| İzinler | Yalnız `NSPhotoLibraryAddUsageDescription` kullanılıyor (Fotoğraflar'a ekleme). `gal` ile `toAlbum` **kullanılmaz** (tam erişim istemesin). |
| Gizlilik | `ios/Runner/PrivacyInfo.xcprivacy` (veri toplama yok), `ITSAppUsesNonExemptEncryption = false` |

## 5. Web sitesi (gizlilik / destek)

- Repo: `github.com/halilcuneytturhan/halilcuneytturhan.github.io` (GitHub Pages).
- Gizlilik (Sürüm 1.1, "Uygulamanın satın alınması" bölümü var): https://halilcuneytturhan.github.io/emupaint/privacy.html
- Destek: https://halilcuneytturhan.github.io/emupaint/
- Veri sorumlusu ve iletişim (diğer EMU uygulamalarıyla aynı): Emrullah Memduhoğlu, m.oglu34@icloud.com.

## 6. App Store Connect'te girilenler

- Ad: **EmuPaint: Yağlı Boya Atölyesi**, alt başlık: *Renkler gerçek boya gibi karışır*
- Kategori: Graphics & Design (ikincil Entertainment), yaş 4+ (bütün cevaplar None/No)
- Fiyat: 39,90 TL (temel ülke Türkiye), Family Sharing açık, AB + Çin kapalı
- App Privacy: **Data Not Collected**
- Copyright: 2026 Emrullah Memduhoğlu
- İnceleme notu (6 madde, İngilizce) ve açıklama metinleri: `docs/APP_STORE_BASVURU.md`. Gönderilen nota ek olarak tanıtım ekranı, tuval biçimi ve odak modu anlatıldı.
- **1.1.0:** Türkçe metinler yenilendi, English (U.S.) sayfası eklendi (ad `EmuPaint`), iki dilde 8 iPhone + 8 iPad görseli yüklendi.
- Ekran kaydı (1.0): `Desktop\emupaintvideo_kucuk.mp4` (H.264 720p, 3 MB). 1.1.0 **kayıtsız** gönderildi, inceleme notunun 1. maddesi buna göre değişti. Apple isterse kullanıcı gerçek iPhone'da çeker.
- Ekran görüntüleri: `flutter test tool/store_screenshots_test.dart` ile üretilir (1320×2868 RGBA çıkar), sonra iPhone'lar 1179×2556'ya küçültülüp RGB'ye çevrilerek yüklenir.

## 7. Bu dönemde yapılan düzeltmeler

- `3ea9394` Bundle ID `com.emupaint.app`
- `505044d` Codemagic iOS App Store derlemesi
- `88ceb67` **Bez:** silinen kuru fırça ıslak boyadan yeniden dolup boyamaya devam ediyordu. Artık yalnız boyalı ya da ıslak fırça tuvalden boya toplar (`lib/engine/paint_surface.dart`, test: `test/wipe_test.dart`).
- `d312f29` **Fotoğraflar'a kaydet:** yalnız ekleme izni, izin reddinde ve hatalarda Türkçe mesaj.
- `0dcf344` "Palet temizlendi" bildirimi 4 sn sonra kapanıyor (araç çubuğunu kapatıyordu, inceleme videosunda yakalandı).

- **21 Aralık, modlar:** Boyama Kitabı, Sayılarla Boya, Mandala. Mod, resmin yanındaki `.mode` dosyasında saklanır; dosyası olmayan eski resimler serbest sayılır. Testler: `test/modes_test.dart`, `test/screens_test.dart`.
- **21 Aralık, 2. tur:** Adım Adım Çiz ve Kazıma modları, 8 yeni çizim (toplam 16), 8 boya takımı + özel renk, 4 yeni alet (mürekkep ucu, kuru fırça, sprey, silgi), çizim yardımcıları (`lib/widgets/studio_sheets.dart`). Boya takımı ve tuval rengi resmin yanındaki `.opts` dosyasında saklanır. Testler: `test/pro_tools_test.dart`.
- **21 Aralık, 3. tur:** Boya kovası (`PaintSurface.fill`; boyama kitabında bölgeyi, diğer modlarda aynı renkteki bitişik alanı doldurur; sayılarla boyamada bilerek yok) ve şekil aracı (`DrawShape`, çizim yardımcılarında). Palette ince uç / kuru / sprey / kova yuvarlak fırça gibi karıştırır (`toolFor`).
- **22 Aralık, bez ve su:** Bezle silinen fırça paletten renk alamıyordu (1.0'da da var), düzeltildi. Su boyayı artık gerçekten saydamlaştırır (`_wash`, `_thin`); üst üste sürünce koyulaşır, kullandıkça kurur. Palette renge dokunmak onu fırçaya alır. Odak modunda bez ve su düğmesi var. Testler: `test/wipe_test.dart`.
- **22 Aralık, kayıt güvenliği:** Kayıt sürerken çizilen vuruş "kaydedildi" sayılıp kaybolabiliyordu, düzeltildi. Dosyalar önce `.tmp`'ye yazılıp yerine taşınır, yarım dosya kalmaz (`lib/data/artwork_store.dart`).
- **22 Aralık, yapılışını izle:** Her vuruştan sonra küçük bir kare saklanır (`lib/data/film.dart`, resmin yanında `.film`, en çok 120 kare). `lib/screens/replay_screen.dart` oynatır ve GIF olarak paylaşır. Ahşap çerçeve: `lib/engine/framed.dart`. Eski resimlerde film, bir sonraki vuruştan başlar. Testler: `test/film_test.dart`.
- **22 Aralık, İngilizce:** Telefon Türkçeyse Türkçe, değilse İngilizce. Metinler kodda Türkçe yazılır, sonuna `.tr` eklenir, İngilizcesi `lib/data/lang.dart` tablosuna girer. Eksik kalırsa `test/lang_test.dart` yakalar. İzin metinleri: `ios/Runner/{tr,en}.lproj`.
- **21 Aralık, splash:** `lib/screens/intro_screen.dart`, EmuAstro `intro.dart` ile aynı akış (1,5 sn). Native açılış ekranı artık düz `#22100A` (logo iki kez görünmesin diye).
- **23 Aralık, ekran okuyucu:** VoiceOver/TalkBack açıkken mod kartları, çizim seçimi, numara ve boya takımı düğmeleri çift dokunuşa tepki vermiyordu, düzeltildi. `excludeSemantics` kullanılan yerde `Semantics`'e `onTap` da verilmeli. Test: `test/semantics_test.dart`.
- **Cihazda denenmedi:** mandalada (özellikle 12 dilim + ayna) çizim akıcılığına TestFlight'ta bakılmalı.

## 8. Bilinen küçük konular (engel değil)

- Apple bir build'i işlerken bir saatten fazla bekletebilir (1.1.0 build 1'de oldu). Codemagic bu sırada beklemeyi bırakıp hata gösterebilir; yükleme başarılıysa yeni build alma, bekle.
- iPad galerisinde kartlar ve resimler 22 Aralık'ta büyütüldü (dikeyde 3'lü iki sıra kart).
- 1.1 için fikir: kullanıcı yorumlarına göre yeni özellikler, Google Play sürümü.
