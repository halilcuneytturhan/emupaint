# EmuPaint – App Store Başvuru Paketi

## 0. Eski retlere göre kontrol listesi

| # | Ders (nereden) | EmuPaint durumu |
|---|---|---|
| 1 | 2.1(b) Satın alma yokken ücretli ifade (EmuEzan) | ✅ Kod, Info.plist, site, mağaza metni tarandı (`abone/premium/ücret/satın/reklam/deneme/pro/plus`). Sitedeki "reklam/satın alma yok/ücretsiz" cümleleri de kaldırıldı. Mağaza metninde de bu kelimeler yok. |
| 2 | 2.5.4 Çalışmayan arka plan modu (EmuEzan) | ✅ `UIBackgroundModes` yok. |
| 3 | 2.1 Information Needed: 6 maddelik not + ekran kaydı (EmuFit, EmuAstro) | ⏳ Not aşağıda hazır. **Ekran kaydını sen çekeceksin** (bkz. 5). |
| 4 | İnceleme iPad'de yapılıyor (iPad Air M3) | ⚠️ **iPad galeri ekranı boş görünüyor:** küçük 2 resim + kocaman boş alan, minik "Yeni resim" düğmesi. 4.0/4.3 riskine açık; göndermeden önce iPad'de galeri ızgarası büyütülmeli. Alternatif: iPad desteğini kapatmak (`TARGETED_DEVICE_FAMILY = 1`, EmuFit'te yapıldı). |
| 5 | 4.3(a) Spam (EmuFit) | ⚠️ Resim uygulamaları kalabalık kategori. Ad ve açıklama **benzersiz özellikle** başlıyor (gerçek boya karışımı, su kavanozu, kabaran doku). Hiçbir yerde "tamamen özgün" iddiası yok. |
| 6 | Ekran görüntüsü boyutu (MakroFiş) | ✅ iPhone 1179×2556, iPad 2752×2064, RGB (alfa kaldırıldı) → `EmuPaint_AppStore_Ekranlar/`. Repodaki 1320×2868 RGBA olanlar **yüklenmeyecek**. |
| 7 | Gizlilik URL'sini curl ile kontrol et (MakroFiş) | ✅ `privacy.html` 200 dönüyor. ASC'de Turkish için ayrıca gir. |
| 8 | AB/DSA ve Çin (EmuEzan, EmuFit) | ⏳ Pricing and Availability'de AB ülkeleri + Çin işaretini kaldır (DSA tacir bilgisi girilmeyecek). |
| 9 | Bundle ID `.app` ile biter | ✅ `com.emupaint.app` (değişiklik henüz GitHub'a gönderilmedi). |
| 10 | Videoyu kare kare izle | ⏳ Kayıtta hata mesajı varsa göndermeden düzelt. |
| 11 | Reply to App Review | Ret gelirse yeni build ile birlikte Resolution Center'a mutlaka cevap yaz. |

## 1. Teknik özet
- Bundle ID: `com.emupaint.app` · Sürüm 1.0.0 (1) · iOS 15+ · iPhone + iPad
- `ITSAppUsesNonExemptEncryption = false`, privacy manifest var (veri toplama yok)
- Ağ, reklam, analitik, satın alma kodu yok
- Gizlilik: https://halilcuneytturhan.github.io/emupaint/privacy.html
- Destek: https://halilcuneytturhan.github.io/emupaint/

## 2. App Store Connect bilgileri
- **Ad:** EmuPaint: Yağlı Boya Atölyesi
- **Alt başlık (≤30):** Renkler gerçek boya gibi karışır
- **Kategori:** Grafik ve Tasarım · İkincil: Eğlence
- **Yaş:** Bütün sorular "Hayır/None" → 4+
- **Fiyat:** Ücretli uygulama, **29,99 TL** (temel ülke: Türkiye, diğer ülkeler Apple'ın otomatik eşdeğeriyle) · Family Sharing: açık önerilir · **Release:** Manually release this version
- **Content Rights:** Üçüncü taraf içerik yok
- **Telif:** 2026 Emrullah Memduhoğlu

### Anahtar kelimeler (≤100)
```
resim,boya,yağlı boya,tuval,çizim,palet,fırça,sanat,renk karıştırma,eskiz,tablo,ressam,akrilik
```

### Tanıtım metni (≤170)
Mavi ile sarıyı palette karıştır, yeşili kendin bul. Kabaran boya dokusu, su kavanozu ve ahşap bir atölye: dijital değil, gerçek boya hissi.

### Açıklama
```
EmuPaint'te renkler ekranda değil, palette karışır.

Tüpe dokun, boyayı ahşap palete sık. Maviyle sarıyı birleştir, yeşili kendin elde et. Fırçanı su kavanozuna batır, boya incelsin ve saydamlaşsın. Tuvale sürdüğün her vuruş, ışıkla kabaran kalın bir boya dokusu bırakır.

GERÇEK BOYA GİBİ
• Ahşap palette gerçekçi renk karıştırma
• Su kavanozu: boyayı incelt, kolayca karıştır
• Işıkla kabaran kalın boya dokusu, keten tuval
• Bezle fırça temizleme

ARAÇLAR
• 8 boya tüpü: 6 temel renk, siyah ve beyaz
• Yuvarlak fırça, yassı fırça, boya bıçağı ve parmak
• Ayarlanabilir fırça boyutu, kalem basıncı desteği
• Renk damlalığı: tuvalde ya da palette basılı tut
• Geri al / ileri al, iki parmakla yakınlaştırma

GALERİ
• Resimlerin paletinle birlikte otomatik kaydedilir
• Kaldığın yerden devam et, kopyala, sil
• Fotoğraflar'a kaydet ve paylaş

Hesap gerekmez, internet olmadan çalışır. Resimlerin yalnızca senin cihazında saklanır.
```

### Bu sürümdeki yenilikler
İlk sürüm.

## 3. App Privacy
- Data collection: **No, we do not collect data from this app.**

## 4. App Review Information
- Sign-in required: **Hayır**
- Contact: ad, soyad, m.oglu34@icloud.com, telefonu sen yazarsın
- Attachment: ekran kaydı (bkz. 5)

### Notes (İngilizce)
```
1) SCREEN RECORDING
Attached: recorded on a physical iPhone running the latest iOS, starting from app launch. It shows creating a painting, mixing colors, the water jar, saving to the gallery, saving to Photos and sharing.

2) PURPOSE AND AUDIENCE
EmuPaint is an oil-painting app for all ages that simulates real paint. Colors are mixed on a wooden palette the way physical paint mixes (blue + yellow = green), the water jar thins the paint, and strokes leave a raised, lit paint texture. It is for hobby painters and anyone who wants the feel of real paint without the mess.

3) HOW TO REVIEW
No login or account. Launch the app -> tap "Yeni resim" (New painting). Tap a paint tube to squeeze paint onto the palette, tap a color on the palette to load the brush, paint on the canvas. Dip the brush in the water jar to thin the paint, tap "Bez" (cloth) to clean the brush. Tools at the bottom: round brush, flat brush, palette knife, finger. Long-press the canvas or palette to pick a color. The share button (top right) saves to Photos or opens the share sheet. Paintings are saved automatically in the gallery (home screen).

4) EXTERNAL SERVICES
None. The app makes no network requests and has no third-party SDKs, analytics or tracking. All paintings are stored only on the device. Photo Library add permission is requested only when the user saves a painting to Photos.

5) REGIONAL DIFFERENCES
None. The app works the same in every region. The interface is in Turkish.

6) REGULATED CONTENT / LICENSES
None. The app is not in a regulated industry and uses no third-party content; all artwork, icons and code are our own. There is no user-generated content shared with other users, so no reporting or blocking is needed.
```

## 5. Ekran kaydı (senin yapacağın)
1. TestFlight build'ini **gerçek iPhone**'a kur (en güncel iOS). Önce uygulamayı sil, sonra kur.
2. Denetim Merkezi → Ekran Kaydı. İlk açılıştan başla.
3. Yeni resim → tüpler → palette karıştır → su kavanozu → bez → 4 araç → damlalık → geri al → galeriye dön → resmi aç → Fotoğraflar'a kaydet (izin penceresi görünsün) → Paylaş.
4. 2-3 dakika, ses gerekmez. **Kare kare izle**, hata mesajı varsa gönderme.

## 6. Yükleme
1. Mac/Codemagic: `flutter build ipa --release` (Team seçili, bundle `com.emupaint.app`)
2. ASC → yeni uygulama: Bundle ID `com.emupaint.app`, SKU `emupaint`, dil Turkish
3. Pricing and Availability → Base Country: Türkiye, fiyat 29,99 TL → AB ülkeleri + Çin kaldır (Paid Apps Agreement Business bölümünde Active olmalı)
4. Görseller: `EmuPaint_AppStore_Ekranlar/` (iPhone 6.9" kutusu 1179×2556, iPad 13" kutusu)
5. Metinler, gizlilik URL'si (Turkish), App Privacy, yaş, inceleme notu + video → Add for Review → Submit

## 7. 1.1.0 güncellemesi

Bundle ID, fiyat ve gizlilik cevapları değişmedi; yeni izin yok.

### Bu sürümdeki yenilikler
```
Atölye büyüdü!

• Yapılışını izle: resmin ilk fırça darbesinden son haline oynasın, hareketli resim olarak paylaş
• Ahşap çerçeve: kaydederken resmini çerçevele
• İngilizce dil desteği
• Boyama Kitabı: 16 çizim, çizginin dışına taşmadan boya
• Sayılarla Boya: numarayı seç, resim ortaya çıksın
• Adım Adım Çiz: kılavuzu izleyerek çizmeyi öğren
• Mandala: simetrik desenler
• Kazıma: siyahı kazı, altından renkler çıksın
• 8 boya takımı ve özel renk seçici
• Yeni aletler: mürekkep ucu, kuru fırça, sprey, boya kovası, silgi
• Düz çizgi, dikdörtgen ve daire; çizgi sabitleyici, ızgara ve perspektif kılavuzu, ayna, tuval rengi
• Su ve bez yenilendi: sulu boya artık saydam, temiz fırça paletten hemen renk alıyor
• Otomatik kayıt daha güvenli
```

### Açıklamada değişecek "ARAÇLAR" bölümü
```
ALTI MOD
• Serbest Resim, Boyama Kitabı, Sayılarla Boya
• Adım Adım Çiz, Mandala, Kazıma
• 16 hazır çizim
• Yapılışını izle ve hareketli resim olarak paylaş, ahşap çerçeve ekle

ARAÇLAR
• 8 boya takımı ve özel renk seçici
• Yuvarlak, yassı ve kuru fırça, boya bıçağı, mürekkep ucu, sprey, boya kovası, parmak, silgi
• Düz çizgi, dikdörtgen, daire ve çizgi sabitleyici
• Izgara ve perspektif kılavuzu, ayna, tuval rengi
• Ayarlanabilir fırça boyutu, kalem basıncı desteği
• Renk damlalığı: tuvalde ya da palette basılı tut
• Geri al / ileri al, iki parmakla yakınlaştırma
```

### İnceleme notunda 1. maddenin yenisi (İngilizce, 1.1.0 kayıtsız gönderildi)
```
1) SCREEN RECORDING
No recording is attached to this update. The app needs no login or special setup; all features can be tried directly by following section 3.
```

### İnceleme notunda 3. maddenin yenisi (İngilizce)
```
3) HOW TO REVIEW
No login or account. The home screen shows six modes; tap any card to start. "Free Painting" is free painting: tap a paint tube to load the brush, mix on the wooden palette, paint on the canvas. "Coloring Book", "Paint by Numbers" and "Step by Step" first ask you to pick a picture. "Mandala" repeats strokes symmetrically. "Scratch Art": drag to reveal colors. The compass button at the top opens drawing aids (shapes, line smoothing, guides). The "..." button saves to Photos or opens the share sheet. The "..." menu also plays back how the painting was made and can share it as an animated image. The app is in Turkish on Turkish devices and in English on all others. Paintings are saved automatically on the home screen. All drawings in the app are our own.
```

### Mağaza görselleri
`store_assets/appstore_1.1/tr` ve `en` klasörlerinde, sırası dosya adındaki gibi:
`iphone_1..8` (1179×2556) ve `ipad_1..8` (2064×2752). RGB, saydamlık yok.
Yeniden üretmek için `tool/store_panels.py` dosyasının başına bak.

### İngilizce mağaza sayfası (App Store Connect > sağ üst dil menüsü > English (U.S.))
Uygulama artık İngilizce de açıldığı için İngilizce sayfa eklenebilir. Ad: `EmuPaint`

Subtitle (en çok 30 karakter):
```
Oil painting & coloring book
```
Keywords (en çok 100 karakter):
```
draw,paint,oil,canvas,palette,brush,mandala,scratch,numbers,color,mixing,art,sketch,kids,relax
```
What's New:
```
The studio has grown!

• Coloring Book, Paint by Numbers and Step by Step with 16 drawings
• Mandala and Scratch Art
• Watch your painting come alive from the first stroke and share it as an animated image
• Add a wooden frame when saving
• 8 paint sets and a custom color picker
• New tools: ink liner, dry brush, spray, paint bucket, eraser, shapes and drawing guides
• Better water and cloth
• English language support
```
Description:
```
EmuPaint is an oil painting studio in your pocket. Colors mix on the wooden palette the way real paint does: blue and yellow make green, not gray. Thick strokes catch the light, the brush runs out of paint, water makes it thinner.

SIX WAYS TO PAINT
• Free Painting: canvas, palette, brush
• Coloring Book: paint without leaving the lines
• Paint by Numbers: follow the numbers and finish the picture
• Step by Step: learn to draw with a guide
• Mandala: symmetric patterns
• Scratch Art: scratch the black to reveal the color

TOOLS
• Round, flat and dry brushes, palette knife, ink liner, spray, paint bucket, finger, eraser
• 8 paint sets and a custom color picker
• Straight line, rectangle, circle and line smoothing
• Grid and perspective guides, mirror, canvas colors
• Undo and redo, pinch to zoom, stylus pressure

KEEP AND SHARE
• Watch how your painting was made and share it as an animated image
• Add a wooden frame
• Save to Photos
• Your paintings are saved automatically

No account needed. Works offline.
```
