import 'dart:ui';

/// Uygulama dili: telefon Türkçeyse Türkçe, değilse İngilizce.
/// Metinler kodda Türkçe durur; İngilizcesi [english] tablosundadır.
abstract final class Lang {
  /// Testler ve mağaza görselleri için sabit dil.
  static bool? forceTurkish;

  static bool get turkish =>
      forceTurkish ?? PlatformDispatcher.instance.locale.languageCode == 'tr';
}

extension Translated on String {
  /// Metnin seçili dildeki hali.
  String get tr => Lang.turkish ? this : english[this] ?? this;

  /// İçinde `{}` olan metni çevirip değeri yerine koyar.
  String trWith(Object value) => tr.replaceFirst('{}', '$value');
}

const english = <String, String>{
  // modlar
  'Serbest Resim': 'Free Painting',
  'Boş tuval, palet, fırça': 'Canvas, palette, brush',
  'Boyama Kitabı': 'Coloring Book',
  'Hazır çizimleri boya': 'Color ready drawings',
  'Sayılarla Boya': 'Paint by Numbers',
  'Numarayı takip et': 'Follow the numbers',
  'Adım Adım Çiz': 'Step by Step',
  'Çizmeyi öğren': 'Learn to draw',
  'Mandala': 'Mandala',
  'Simetrik desenler çiz': 'Draw symmetric art',
  'Kazıma': 'Scratch Art',
  'Siyahı kazı, renk çıksın': 'Scratch to reveal color',
  // galeri
  'Ne yapmak istersin?': 'What would you like to do?',
  'Resimlerim': 'My paintings',
  'Tuvalin seni bekliyor': 'Your canvas is waiting',
  'Yukarıdan bir mod seç; resimlerin burada birikecek.':
      'Pick a mode above; your paintings will appear here.',
  'Yeni resim': 'New painting',
  'Tuval seç': 'Choose a canvas',
  'Yatay': 'Landscape',
  'Dikey': 'Portrait',
  'Kare': 'Square',
  'Özel': 'Custom',
  'Kopyasını oluştur': 'Duplicate',
  'Sil': 'Delete',
  'Resmi sil': 'Delete painting',
  'Bu resim kalıcı olarak silinecek.':
      'This painting will be permanently deleted.',
  'Vazgeç': 'Cancel',
  // çizim seçme
  'Bir çizim seç, her bölgeyi kendi numarasının rengiyle doldur.':
      'Pick a drawing and fill each area with the color of its number.',
  'Bir resim seç, kılavuzu izleyerek kendin çiz.':
      'Pick a picture and draw it yourself by following the guide.',
  'Bir çizim seç, istediğin renklerle boya.':
      'Pick a drawing and paint it in any colors you like.',
  '{} renk': '{} colors',
  '{} adım': '{} steps',
  '{} bölge': '{} areas',
  'Kelebek': 'Butterfly',
  'Balık': 'Fish',
  'Uçan Balon': 'Hot Air Balloon',
  'Kedi': 'Cat',
  'Vazoda Çiçekler': 'Flowers in a Vase',
  'Köy Evi': 'Country House',
  'Baykuş': 'Owl',
  'Yelkenli': 'Sailboat',
  'Roket': 'Rocket',
  'Kaplumbağa': 'Turtle',
  'Penguen': 'Penguin',
  'Dondurma': 'Ice Cream',
  'Mantarlar': 'Mushrooms',
  'Araba': 'Car',
  'Deniz Feneri': 'Lighthouse',
  'Dinozor': 'Dinosaur',
  // yapılış filmi
  'Yapılışını izle': 'Watch it being painted',
  'Duraklat': 'Pause',
  'Oynat': 'Play',
  'Kare {}': 'Frame {}',
  'Hazırlanıyor…': 'Preparing…',
  'Hareketli resim olarak paylaş': 'Share as animated image',
  'Hazırlanamadı, lütfen tekrar dene.':
      'Could not prepare it, please try again.',
  'Biraz daha boya: birkaç vuruştan sonra izleyebilirsin.':
      'Paint a little more: you can watch it after a few strokes.',
  // aletler
  'Yuvarlak fırça': 'Round brush',
  'Yuvarlak': 'Round',
  'Yassı fırça': 'Flat brush',
  'Yassı': 'Flat',
  'Boya bıçağı': 'Palette knife',
  'Bıçak': 'Knife',
  'Mürekkep ucu': 'Ink liner',
  'İnce uç': 'Liner',
  'Kuru fırça': 'Dry brush',
  'Kuru': 'Dry',
  'Sprey boya': 'Spray paint',
  'Sprey': 'Spray',
  'Boya kovası': 'Paint bucket',
  'Kova': 'Bucket',
  'Parmak': 'Finger',
  'Silgi': 'Eraser',
  // stüdyo
  'Tamamladın!': 'You finished it!',
  '{} bitti. Resmin galeride seni bekliyor.':
      '{} is done. Your painting is waiting in the gallery.',
  'Kapat': 'Close',
  'Kaydet / paylaş': 'Save / share',
  'Fırçan temiz. Önce bir renk al.':
      'Your brush is clean. Pick up a color first.',
  'Boya inceldi: saydam sürülür': 'Paint thinned: it goes on see-through',
  'Fırça ıslak. Şimdi renk al ya da boyayı yay.':
      'Brush is wet. Pick a color or spread paint.',
  'Fırça temiz ve kuru': 'Brush is clean and dry',
  'Tuvali temizle': 'Clear canvas',
  'Tüm boya silinsin mi? Geri al ile dönebilirsin.':
      'Remove all paint? You can bring it back with Undo.',
  'Temizle': 'Clear',
  'Palet temizlendi': 'Palette cleaned',
  'Geri al': 'Undo',
  'İleri al': 'Redo',
  'Fotoğraflara kaydet': 'Save to Photos',
  'Paylaş': 'Share',
  'Ahşap çerçeve ekle': 'Add a wooden frame',
  'Kaydederken ve paylaşırken': 'When saving and sharing',
  'Nasıl kullanılır?': 'How to use',
  'Fotoğraflar izni verilmedi. Ayarlar > EmuPaint > Fotoğraflar '
          'bölümünden izin verebilirsin.':
      'Photos access was not allowed. You can allow it in '
      'Settings > EmuPaint > Photos.',
  'Fotoğraflara kaydedildi': 'Saved to Photos',
  'Cihazda yeterli yer yok, kaydedilemedi.':
      'Not enough space on the device, could not save.',
  'Resim kaydedilemedi, lütfen tekrar dene.':
      'Could not save the painting, please try again.',
  'EmuPaint ile yaptım': 'Made with EmuPaint',
  'Rengini tüpten al ya da palette karıştır, bir bölgeye dokunup boya. '
          'Kova, dokunduğun bölgeyi tek seferde doldurur. "Çizgide kal" '
          'açıkken boya, başladığın bölgenin dışına çıkmaz.':
      'Take a color from a tube or mix it on the palette, then paint an '
      'area. The bucket fills the area you tap at once. While "Stay in '
      'lines" is on, paint never leaves the area you started in.',
  'Alttan bir numara seç. O numaranın boş yerleri taralı görünür; boya '
          'yalnız oralara sürülür. Küçük bölgeler için iki parmakla yakınlaş.':
      'Pick a number below. Its empty areas are shown striped, and paint '
      'only goes there. Pinch to zoom in on small areas.',
  'Mavi çizgilerin üstünden geç, sonra ileri okuna dokun. Büyük '
          'biçimlerden ayrıntılara gidersin. Son adımdan sonra kılavuz '
          'gizlenir; resmini istediğin gibi boya. Kılavuz kaydedilen resimde '
          'görünmez.':
      'Trace the blue lines, then tap the next arrow. You go from big shapes '
      'to details. After the last step the guide is hidden; paint your '
      'drawing as you like. The guide is not part of the saved picture.',
  'Siyah boyayı kazı, altından renkler çıksın. İnce uçla çiz, yuvarlak ve '
          'yassı uçla geniş alan aç. Alttaki renkleri şeritten '
          'değiştirebilirsin.':
      'Scratch the black paint to reveal colors. Draw with the liner, open '
      'wide areas with the round and flat tips. You can change the colors '
      'underneath from the strip.',
  'Tuvalin herhangi bir yerine çiz, desen bütün dilimlerde tekrarlanır. '
          'Dilim sayısını ve aynayı üstten değiştir. Kılavuz çizgileri '
          'kaydedilen resimde görünmez.':
      'Draw anywhere on the canvas and the pattern repeats in every slice. '
      'Change the number of slices and the mirror at the top. Guide lines '
      'are not part of the saved picture.',
  'Aletleri göster': 'Show the tools',
  'Tamam': 'OK',
  'Önceki adım': 'Previous step',
  'Sonraki adım': 'Next step',
  'Kılavuz gizli': 'Guide hidden',
  'Adım {}': 'Step {}',
  'Çizgide kal': 'Stay in lines',
  'Ayna': 'Mirror',
  '%{}': '{}%',
  'Renk al': 'Pick a color',
  'Bir tüpe dokun: fırçan o renge batar ve palete taze boya sıkılır.':
      'Tap a tube: your brush is dipped in that color and fresh paint is '
      'squeezed onto the palette.',
  'Palette karıştır': 'Mix on the palette',
  'Renkleri palette üst üste sür, gerçek boya gibi karışsın: mavi + sarı = '
          'yeşil. Bir renge dokununca fırçan onu alır. Su kabına dokunursan '
          'boya saydamlaşır.':
      'Drag colors over each other and they mix like real paint: blue + '
      'yellow = green. Tap a color and your brush picks it up. Tap the water '
      'cup to make the paint see-through.',
  'Tuvale boya': 'Paint on the canvas',
  'Parmağınla ya da kalemle tuvale sür. İki parmakla yakınlaşıp '
          'kaydırabilirsin. Bir yere basılı tutarsan oradaki renk fırçana '
          'alınır.':
      'Paint with your finger or a stylus. Zoom and move with two fingers. '
      'Press and hold to pick up the color at that spot.',
  'Temizle ve boyut seç': 'Clean and set the size',
  'Bez fırçanı siler, sünger paleti temizler. Kaydırıcıyla fırça boyutunu '
          'ayarla; aşağıdaki daire fırçandaki rengi ve boya miktarını '
          'gösterir.':
      'The cloth wipes your brush, the sponge cleans the palette. Set the '
      'brush size with the slider; the circle shows the color and amount of '
      'paint on your brush.',
  'Aletini seç': 'Choose your tool',
  'Fırçalar, bıçak, mürekkep ucu, sprey, kova, silgi: şeridi kaydırınca '
          'hepsi çıkar. Resmin kendiliğinden kaydedilir.':
      'Brushes, knife, liner, spray, bucket, eraser: swipe the strip to see '
      'them all. Your painting is saved automatically.',
  'Galeri': 'Gallery',
  'Boya takımı': 'Paint set',
  'Çizim yardımcıları': 'Drawing aids',
  'Kaydet, paylaş, yardım': 'Save, share, help',
  'Fırçayı sil': 'Wipe the brush',
  'Paleti temizle': 'Clean the palette',
  'Paleti süngerle temizle': 'Clean the palette with the sponge',
  'Son karışımlar': 'Recent mixes',
  'Palette renkleri karıştırınca burada görünür.':
      'Colors you mix on the palette appear here.',
  '{} renkleri': '{} colors',
  'Fırçayı bezle sil': 'Wipe the brush with the cloth',
  'Fırçayı suya batır': 'Dip the brush in water',
  'Paleti göster': 'Show the palette',
  'Paleti gizle': 'Hide the palette',
  'Odak modu': 'Focus mode',
  'Odak modu: tuvali büyüt': 'Focus mode: enlarge the canvas',
  'Atla': 'Skip',
  'İleri': 'Next',
  'Resme başla': 'Start painting',
  '{} numaralı renk': 'Color number {}',
  'tamamlandı': 'done',
  'yüzde {}': '{} percent',
  'Fırça temiz': 'Brush is clean',
  'Fırça boyalı': 'Brush has paint',
  'ıslak': 'wet',
  'Bez': 'Cloth',
  'Su kabı: fırçayı suya batır': 'Water cup: dip the brush',
  // boya takımı, renk seçici, yardımcılar
  '{} boya takımı': '{} paint set',
  'Özel renk seç': 'Pick a custom color',
  'Doygunluk ve parlaklık': 'Saturation and brightness',
  'Ton {}': 'Hue {}',
  'Fırçaya al': 'Load the brush',
  'Şekil çiz': 'Draw a shape',
  'Serbest': 'Freehand',
  'Düz çizgi': 'Straight line',
  'Dikdörtgen': 'Rectangle',
  'Daire': 'Circle',
  'Çizgi sabitleyici': 'Line smoothing',
  'Kapalı': 'Off',
  'Hafif': 'Light',
  'Güçlü': 'Strong',
  'Kılavuz (kaydedilen resimde görünmez)': 'Guide (not in the saved picture)',
  'Üçler kuralı': 'Rule of thirds',
  'Izgara': 'Grid',
  'Perspektif': 'Perspective',
  'Sağ ve sol aynı': 'Same left and right',
  'Tuval rengi: {}': 'Canvas color: {}',
  '{} tuval': '{} canvas',
  'Klasik': 'Classic',
  'Pastel': 'Pastel',
  'Doğa': 'Nature',
  'Gün Batımı': 'Sunset',
  'Okyanus': 'Ocean',
  'Portre': 'Portrait',
  'Neon': 'Neon',
  'Retro': 'Retro',
  'Keten': 'Linen',
  'Beyaz': 'White',
  'Pudra': 'Blush',
  'Buz mavisi': 'Ice blue',
  'Gri': 'Gray',
  'Kraft': 'Kraft',
  'Gece mavisi': 'Night blue',
  'Siyah': 'Black',
  'Gökkuşağı': 'Rainbow',
  'Alev': 'Flame',
  'Kutup Işığı': 'Northern Lights',
  'Altın': 'Gold',
  // tüpler
  'Titan beyazı': 'Titanium white',
  'Limon sarısı': 'Lemon yellow',
  'Ateş kırmızısı': 'Fire red',
  'Gül pembesi': 'Rose pink',
  'Gök mavisi': 'Sky blue',
  'Deniz mavisi': 'Sea blue',
  'Toprak': 'Earth',
  'Kömür siyahı': 'Charcoal black',
  'Süt beyazı': 'Milk white',
  'Vanilya': 'Vanilla',
  'Şeftali': 'Peach',
  'Pudra pembe': 'Powder pink',
  'Lavanta': 'Lavender',
  'Bebek mavisi': 'Baby blue',
  'Nane': 'Mint',
  'Duman grisi': 'Smoke gray',
  'Kemik beyazı': 'Bone white',
  'Hardal': 'Mustard',
  'Kiremit': 'Brick',
  'Yosun': 'Moss',
  'Çam yeşili': 'Pine green',
  'Nehir mavisi': 'River blue',
  'Ceviz': 'Walnut',
  'Toprak siyahı': 'Earth black',
  'Işık': 'Light',
  'Altın sarısı': 'Golden yellow',
  'Mandalina': 'Tangerine',
  'Mercan': 'Coral',
  'Fuşya': 'Fuchsia',
  'Erik': 'Plum',
  'Çivit': 'Indigo',
  'Gece': 'Night',
  'Köpük': 'Foam',
  'Kum': 'Sand',
  'Mercan pembesi': 'Coral pink',
  'Turkuaz': 'Turquoise',
  'Lagün': 'Lagoon',
  'Kobalt': 'Cobalt',
  'Yosun yeşili': 'Moss green',
  'Derin deniz': 'Deep sea',
  'Fildişi': 'Ivory',
  'Açık ten': 'Light skin',
  'Buğday ten': 'Wheat skin',
  'Esmer ten': 'Tan skin',
  'Koyu ten': 'Dark skin',
  'Yanak allığı': 'Blush red',
  'Gölge moru': 'Shadow purple',
  'Saç siyahı': 'Hair black',
  'Parlak beyaz': 'Bright white',
  'Neon sarı': 'Neon yellow',
  'Neon turuncu': 'Neon orange',
  'Neon pembe': 'Neon pink',
  'Neon mor': 'Neon purple',
  'Neon mavi': 'Neon blue',
  'Neon yeşil': 'Neon green',
  'Zifiri': 'Pitch black',
  'Eski kâğıt': 'Old paper',
  'Bal': 'Honey',
  'Pas': 'Rust',
  'Vişne': 'Cherry',
  'Zeytin': 'Olive',
  'Petrol': 'Petrol',
  'Lacivert': 'Navy',
  'Kahve': 'Coffee',
};
