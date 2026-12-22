# EmuPaint

iOS ve Android için Flutter ile yazılmış, ahşap atölye temalı resim uygulaması.

## Özellikler
- Açılış animasyonu (EMU ailesiyle aynı dil): EMU harfleri → boyalı yay → PAINT, arkada renk çemberi
- Altı mod: Serbest Resim, Boyama Kitabı ("Çizgide kal"), Sayılarla Boya, Adım Adım Çiz (kılavuzla çizmeyi öğretir), Mandala (4/6/8/12 dilim, ayna), Kazıma (siyahın altından renk çıkar)
- 16 hazır çizim; üç modda da kullanılır
- 8 boya takımı (Klasik, Pastel, Doğa, Gün Batımı, Okyanus, Portre, Neon, Retro) ve özel renk seçici
- Çizim yardımcıları: şekiller (düz çizgi, dikdörtgen, daire), çizgi sabitleyici, üçler kuralı / ızgara / perspektif kılavuzu, ayna, tuval rengi
- Şövale üstünde keten tuval, ışıkla kabaran kalın boya dokusu
- 8 tüp (6 temel renk + siyah + beyaz); tüpe dokununca palete boya sıkılır
- Ahşap palette gerçekçi renk karıştırma (mavi + sarı = yeşil)
- Araçlar: yuvarlak fırça, yassı fırça, boya bıçağı, mürekkep ucu, kuru fırça, sprey, boya kovası, parmak, silgi
- Su kavanozu: fırçayı batırınca boya incelir, saydamlaşır ve daha kolay karışır
- Yapılışını izle: resmin baştan sona oynar, hareketli resim olarak paylaşılır; kaydederken ahşap çerçeve
- Türkçe ve İngilizce
- Fırça boyutu (seçerken tuvalde önizleme), bezle fırça temizleme, kalem basıncı desteği
- İlk girişte 5 adımlık tanıtım (menüdeki "Nasıl kullanılır?" ile tekrar açılır)
- Renk damlalığı: tuvalde ya da palette basılı tutunca o renk fırçaya alınır
- Galeri: resimler (paletle birlikte) cihazda saklanır, otomatik kaydedilir, açılıp devam edilir, kopyalanır, silinir
- Geri al / ileri al, iki parmakla yakınlaştırma ve kaydırma (iki parmakla dokununca sıfırlanır)
- Fotoğraflar'a kaydetme ve paylaşma
- Tablette yatay düzen

## Çalıştırma
```
flutter pub get
flutter run            # bağlı telefon ya da emülatör
```
iOS derlemesi için macOS ve Xcode gerekir.

## Uygulama simgesi
Simge koddan üretilir: `flutter test tool/make_icon_test.dart` ve ardından
`dart run flutter_launcher_icons`.

## Yapı
- `lib/engine/paint_surface.dart` – ıslak boya yüzeyi, karıştırma, kabartma ışığı
- `lib/engine/brush.dart` – fırça, araçlar, vuruş
- `lib/data/artwork_store.dart` – resimleri cihazda saklama
- `lib/data/line_art.dart` – boyama kitabı çizimleri (hepsi kodla çizilir; yeni çizim `LineArt.all` listesine eklenir)
- `lib/data/palettes.dart` – boya takımları, tuval renkleri, kazıma renkleri
- `lib/engine/region_map.dart`, `overlays.dart` – bölge haritası, çizgi/sayı/kılavuz katmanları
- `lib/screens/intro_screen.dart` – açılış animasyonu
- `lib/screens/gallery_screen.dart` – ana ekran (galeri)
- `lib/screens/studio_screen.dart` – çizim ekranı
- `lib/widgets/` – tuval görünümü, tüpler, bez, simgeler

## Mağaza ekran görüntüleri
Başlıklı 1.1 görselleri: `tool/store_panels_test.dart` + `tool/store_panels.py` → `store_assets/appstore_1.1/`  
`flutter test tool/store_screenshots_test.dart` → `store_assets/screenshots/`

## Yazı tipi
Sistem yazı tipi: iPhone/iPad'de San Francisco, Android'de Roboto.

## Tuval ve düzen
- Yeni resimde tuval biçimi: Dikey (1200×1600), Yatay (1600×1200), Kare (1400×1400).
- Odak modu: tuvalin köşesindeki düğme ya da paneli aşağı kaydırma; palet ince şeride iner.
- Telefon ve tablet her yönde çalışır; geniş ekranda tuval ve palet yan yana durur.

## Devam notu
Yeni bir oturuma başlarken önce `docs/DEVAM_NOTU.md` dosyasını okuyun (durum, kurallar, App Store bilgileri).
