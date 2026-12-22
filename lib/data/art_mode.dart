import 'lang.dart';

/// Resim yapma biçimi.
enum ModeKind { free, coloring, numbers, steps, mandala, scratch }

class ArtMode {
  const ArtMode._(
    this.kind, {
    this.picture,
    this.step = 0,
    this.folds = 1,
    this.mirror = false,
    this.theme,
  });

  static const free = ArtMode._(ModeKind.free);
  const ArtMode.coloring(String picture)
    : this._(ModeKind.coloring, picture: picture);
  const ArtMode.numbers(String picture)
    : this._(ModeKind.numbers, picture: picture);
  const ArtMode.steps(String picture, {int step = 0})
    : this._(ModeKind.steps, picture: picture, step: step);
  const ArtMode.mandala({int folds = 8, bool mirror = true})
    : this._(ModeKind.mandala, folds: folds, mirror: mirror);
  const ArtMode.scratch({String theme = 'gokkusagi'})
    : this._(ModeKind.scratch, theme: theme);

  final ModeKind kind;
  final String? picture; // çizimin kimliği (LineArt)
  final int step; // adım adım çizimde kalınan adım
  final int folds; // mandala dilim sayısı
  final bool mirror;
  final String? theme; // kazımada alttaki renkler

  static const foldChoices = [4, 6, 8, 12];

  String get title => switch (kind) {
    ModeKind.free => 'Serbest Resim'.tr,
    ModeKind.coloring => 'Boyama Kitabı'.tr,
    ModeKind.numbers => 'Sayılarla Boya'.tr,
    ModeKind.steps => 'Adım Adım Çiz'.tr,
    ModeKind.mandala => 'Mandala'.tr,
    ModeKind.scratch => 'Kazıma'.tr,
  };

  String encode() => switch (kind) {
    ModeKind.free => 'free',
    ModeKind.coloring || ModeKind.numbers => '${kind.name}:$picture',
    ModeKind.steps => 'steps:$picture:$step',
    ModeKind.mandala => 'mandala:$folds:${mirror ? 1 : 0}',
    ModeKind.scratch => 'scratch:$theme',
  };

  static ArtMode parse(String s) {
    final p = s.trim().split(':');
    if (p.length >= 2) {
      switch (p[0]) {
        case 'coloring':
          return ArtMode.coloring(p[1]);
        case 'numbers':
          return ArtMode.numbers(p[1]);
        case 'steps':
          final n = p.length > 2 ? int.tryParse(p[2]) ?? 0 : 0;
          return ArtMode.steps(p[1], step: n < 0 ? 0 : n);
        case 'scratch':
          return ArtMode.scratch(theme: p[1]);
        case 'mandala' when p.length >= 3:
          final n = int.tryParse(p[1]) ?? 8;
          return ArtMode.mandala(
            folds: foldChoices.contains(n) ? n : 8,
            mirror: p[2] == '1',
          );
      }
    }
    return free;
  }
}
