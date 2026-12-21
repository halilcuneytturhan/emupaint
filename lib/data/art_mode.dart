/// Resim yapma biçimi.
enum ModeKind { free, coloring, numbers, mandala }

class ArtMode {
  const ArtMode._(
    this.kind, {
    this.picture,
    this.folds = 1,
    this.mirror = false,
  });

  static const free = ArtMode._(ModeKind.free);
  const ArtMode.coloring(String picture)
    : this._(ModeKind.coloring, picture: picture);
  const ArtMode.numbers(String picture)
    : this._(ModeKind.numbers, picture: picture);
  const ArtMode.mandala({int folds = 8, bool mirror = true})
    : this._(ModeKind.mandala, folds: folds, mirror: mirror);

  final ModeKind kind;
  final String? picture; // boyama kitabındaki çizimin kimliği
  final int folds; // mandala dilim sayısı
  final bool mirror;

  static const foldChoices = [4, 6, 8, 12];

  String get title => switch (kind) {
    ModeKind.free => 'Serbest Resim',
    ModeKind.coloring => 'Boyama Kitabı',
    ModeKind.numbers => 'Sayılarla Boya',
    ModeKind.mandala => 'Mandala',
  };

  String encode() => switch (kind) {
    ModeKind.free => 'free',
    ModeKind.coloring || ModeKind.numbers => '${kind.name}:$picture',
    ModeKind.mandala => 'mandala:$folds:${mirror ? 1 : 0}',
  };

  static ArtMode parse(String s) {
    final p = s.trim().split(':');
    if (p.length >= 2 && p[0] == 'coloring') return ArtMode.coloring(p[1]);
    if (p.length >= 2 && p[0] == 'numbers') return ArtMode.numbers(p[1]);
    if (p.length >= 3 && p[0] == 'mandala') {
      final n = int.tryParse(p[1]) ?? 8;
      return ArtMode.mandala(
        folds: foldChoices.contains(n) ? n : 8,
        mirror: p[2] == '1',
      );
    }
    return free;
  }
}
