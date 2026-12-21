import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../engine/paint_surface.dart';

class TubeColor {
  const TubeColor(this.name, this.color);
  final String name;
  final Color color;

  Float32List get absorbance => absorbanceOf(color);
}

Float32List absorbanceOf(Color c) => Float32List.fromList([
  toAbsorbance(c.r),
  toAbsorbance(c.g),
  toAbsorbance(c.b),
]);

/// Birlikte iyi duran 8 tüplük boya takımı. Her takımda bir açık ve bir
/// koyu renk bulunur; aradakiler palette karıştırılır.
class TubeSet {
  const TubeSet(this.id, this.name, this.tubes);
  final String id, name;
  final List<TubeColor> tubes;

  static TubeSet byId(String? id) =>
      all.firstWhere((s) => s.id == id, orElse: () => all.first);

  static const all = [
    // 6 temel renk + siyah + beyaz
    TubeSet('klasik', 'Klasik', [
      TubeColor('Titan beyazı', Color(0xFFF7F5EE)),
      TubeColor('Limon sarısı', Color(0xFFF5D21F)),
      TubeColor('Ateş kırmızısı', Color(0xFFD7261E)),
      TubeColor('Gül pembesi', Color(0xFFB0185A)),
      TubeColor('Gök mavisi', Color(0xFF1A8FC9)),
      TubeColor('Deniz mavisi', Color(0xFF1E3F9E)),
      TubeColor('Toprak', Color(0xFF7A4A26)),
      TubeColor('Kömür siyahı', Color(0xFF1E1E24)),
    ]),
    TubeSet('pastel', 'Pastel', [
      TubeColor('Süt beyazı', Color(0xFFFBF8F1)),
      TubeColor('Vanilya', Color(0xFFFBE7A1)),
      TubeColor('Şeftali', Color(0xFFF9C3A0)),
      TubeColor('Pudra pembe', Color(0xFFF4AEC0)),
      TubeColor('Lavanta', Color(0xFFC5B1E6)),
      TubeColor('Bebek mavisi', Color(0xFFA6CFEE)),
      TubeColor('Nane', Color(0xFFA9DDC0)),
      TubeColor('Duman grisi', Color(0xFF5E5A6B)),
    ]),
    TubeSet('doga', 'Doğa', [
      TubeColor('Kemik beyazı', Color(0xFFF3ECD9)),
      TubeColor('Hardal', Color(0xFFD9A521)),
      TubeColor('Kiremit', Color(0xFFB5502B)),
      TubeColor('Yosun', Color(0xFF7C8B3A)),
      TubeColor('Çam yeşili', Color(0xFF2F5D3E)),
      TubeColor('Nehir mavisi', Color(0xFF4F8CA0)),
      TubeColor('Ceviz', Color(0xFF6A4327)),
      TubeColor('Toprak siyahı', Color(0xFF29221D)),
    ]),
    TubeSet('gunbatimi', 'Gün Batımı', [
      TubeColor('Işık', Color(0xFFFFF3D0)),
      TubeColor('Altın sarısı', Color(0xFFFBC23A)),
      TubeColor('Mandalina', Color(0xFFF58A2B)),
      TubeColor('Mercan', Color(0xFFEC5A4B)),
      TubeColor('Fuşya', Color(0xFFC72C6B)),
      TubeColor('Erik', Color(0xFF7B2C78)),
      TubeColor('Çivit', Color(0xFF35306F)),
      TubeColor('Gece', Color(0xFF17162B)),
    ]),
    TubeSet('okyanus', 'Okyanus', [
      TubeColor('Köpük', Color(0xFFF1FAF7)),
      TubeColor('Kum', Color(0xFFE9D2A0)),
      TubeColor('Mercan pembesi', Color(0xFFF27D72)),
      TubeColor('Turkuaz', Color(0xFF2FC1BE)),
      TubeColor('Lagün', Color(0xFF1690B4)),
      TubeColor('Kobalt', Color(0xFF1C55A8)),
      TubeColor('Yosun yeşili', Color(0xFF2E7A5B)),
      TubeColor('Derin deniz', Color(0xFF0E2238)),
    ]),
    TubeSet('portre', 'Portre', [
      TubeColor('Fildişi', Color(0xFFFBEBDD)),
      TubeColor('Açık ten', Color(0xFFF2C9A8)),
      TubeColor('Buğday ten', Color(0xFFD99F73)),
      TubeColor('Esmer ten', Color(0xFFA2683F)),
      TubeColor('Koyu ten', Color(0xFF5F3826)),
      TubeColor('Yanak allığı', Color(0xFFD9685F)),
      TubeColor('Gölge moru', Color(0xFF6C5370)),
      TubeColor('Saç siyahı', Color(0xFF211A1C)),
    ]),
    TubeSet('neon', 'Neon', [
      TubeColor('Parlak beyaz', Color(0xFFFFFFFF)),
      TubeColor('Neon sarı', Color(0xFFF4FF2B)),
      TubeColor('Neon turuncu', Color(0xFFFF8A1F)),
      TubeColor('Neon pembe', Color(0xFFFF2E93)),
      TubeColor('Neon mor', Color(0xFFA63CFF)),
      TubeColor('Neon mavi', Color(0xFF22B8FF)),
      TubeColor('Neon yeşil', Color(0xFF3DFF6E)),
      TubeColor('Zifiri', Color(0xFF101014)),
    ]),
    TubeSet('retro', 'Retro', [
      TubeColor('Eski kâğıt', Color(0xFFF2E3C2)),
      TubeColor('Bal', Color(0xFFE3A93C)),
      TubeColor('Pas', Color(0xFFC4572F)),
      TubeColor('Vişne', Color(0xFF8E2A33)),
      TubeColor('Zeytin', Color(0xFF737337)),
      TubeColor('Petrol', Color(0xFF1F6A6B)),
      TubeColor('Lacivert', Color(0xFF26415E)),
      TubeColor('Kahve', Color(0xFF33241E)),
    ]),
  ];
}

/// Boyanmamış tuvalin rengi.
class Ground {
  const Ground(this.id, this.name, this.color);
  final String id, name;
  final Color color;

  static Ground byId(String? id) =>
      all.firstWhere((g) => g.id == id, orElse: () => all.first);

  static const all = [
    Ground(
      'keten',
      'Keten',
      Color.from(alpha: 1, red: .945, green: .925, blue: .875),
    ),
    Ground('beyaz', 'Beyaz', Color(0xFFFDFDFB)),
    Ground('pembe', 'Pudra', Color(0xFFF3D9D3)),
    Ground('mavi', 'Buz mavisi', Color(0xFFCFE0EA)),
    Ground('gri', 'Gri', Color(0xFFA5A3A0)),
    Ground('kraft', 'Kraft', Color(0xFFC39A6B)),
    Ground('gece', 'Gece mavisi', Color(0xFF1C2744)),
    Ground('siyah', 'Siyah', Color(0xFF1B1A1D)),
  ];
}

/// Kazıma modunda siyah boyanın altında saklanan renkler.
class ScratchTheme {
  const ScratchTheme(this.id, this.name, this.colors);
  final String id, name;
  final List<Color> colors;

  static ScratchTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);

  static const all = [
    ScratchTheme('gokkusagi', 'Gökkuşağı', [
      Color(0xFFFF4B4B), Color(0xFFFF9A2E), Color(0xFFFFE14A), //
      Color(0xFF4FD66B), Color(0xFF2FB6F0), Color(0xFF7A5CF0),
      Color(0xFFF05CC0),
    ]),
    ScratchTheme('alev', 'Alev', [
      Color(0xFFFFF0A0), Color(0xFFFFC02E), Color(0xFFFF7A22), //
      Color(0xFFE8342E), Color(0xFFFF9A2E),
    ]),
    ScratchTheme('kutup', 'Kutup Işığı', [
      Color(0xFF5BF0B0), Color(0xFF2FD0D8), Color(0xFF4C8DFF), //
      Color(0xFFA06BFF), Color(0xFF49E6A0),
    ]),
    ScratchTheme('altin', 'Altın', [
      Color(0xFFF7DE8B), Color(0xFFD9A63A), Color(0xFFFFF0B8), //
      Color(0xFFC88F2A), Color(0xFFF5D675),
    ]),
  ];

  /// Yüzeyin tamamı için renkler (absorbans): hafif dalgalı çapraz geçiş.
  Float32List fill(int w, int h) {
    const n = 1024;
    final lut = Float32List((n + 1) * 3);
    for (var i = 0; i <= n; i++) {
      final t = i / n * (colors.length - 1);
      final k = math.min(t.floor(), colors.length - 2);
      lut.setAll(
        i * 3,
        absorbanceOf(Color.lerp(colors[k], colors[k + 1], t - k)!),
      );
    }
    final out = Float32List(w * h * 3);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final u = x / w, v = y / h;
        final t = 0.08 + 0.42 * u + 0.42 * v + 0.07 * math.sin(u * 7 - v * 5);
        final i = (t.clamp(0.0, 1.0) * n).toInt() * 3, o = (y * w + x) * 3;
        out[o] = lut[i];
        out[o + 1] = lut[i + 1];
        out[o + 2] = lut[i + 2];
      }
    }
    return out;
  }
}
