import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/line_art.dart';
import 'package:emupaint/engine/brush.dart';
import 'package:emupaint/engine/overlays.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/engine/region_map.dart';
import 'package:flutter_test/flutter_test.dart';

final red = Float32List.fromList([0.2, 2, 2]);

class TempStore extends ArtworkStore {
  final _d = Directory.systemTemp.createTempSync('emupaint_modes');
  @override
  Future<Directory> get dir async => _d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mod yazılıp geri okunur, bozuk kayıt serbest sayılır', () {
    for (final m in const [
      ArtMode.free,
      ArtMode.coloring('kedi'),
      ArtMode.numbers('balon'),
      ArtMode.mandala(folds: 12, mirror: false),
    ]) {
      expect(ArtMode.parse(m.encode()).encode(), m.encode());
    }
    expect(ArtMode.parse('???').kind, ModeKind.free);
    expect(ArtMode.parse('mandala:999:1').folds, 8);
  });

  test(
    'çizimler: renk numaraları geçerli, her bölgenin sayısı kendi içinde',
    () {
      for (final art in LineArt.all) {
        final used = art.shapes.map((s) => s.number).toSet();
        expect(used, {for (var i = 1; i <= art.colors.length; i++) i});
        final m = RegionMap(art, 600, 800);
        expect(m.labels, isNotEmpty);
        for (final (id, at, _) in m.labels) {
          expect(m.ids[at.dy.toInt() * 600 + at.dx.toInt()], id);
        }
      }
    },
  );

  test('çizgide kal: boya başladığı bölgenin dışına çıkmaz', () {
    final s = PaintSurface(100, 100, kind: SurfaceKind.linen);
    s.mask = Uint8List.fromList([
      for (var i = 0; i < 10000; i++) i % 100 < 50 ? 0 : 1,
    ]);
    double right() {
      var sum = 0.0;
      for (var i = 0; i < 10000; i++) {
        if (i % 100 >= 50) sum += s.height[i];
      }
      return sum;
    }

    s.lockToRegion = true;
    Stroke(s, Brush()..loadPaint(red), 20, 50, 10).moveTo(90, 50);
    expect(right(), 0);
    expect(s.height[50 * 100 + 30], greaterThan(0));
    s
      ..lockToRegion = false
      ..maskValue = -1;
    Stroke(s, Brush()..loadPaint(red), 20, 50, 10).moveTo(90, 50);
    expect(right(), greaterThan(0));
  });

  test('mandala: iz bütün dilimlerde ve aynada tekrarlanır', () {
    final s = PaintSurface(401, 401, kind: SurfaceKind.linen)
      ..folds = 6
      ..mirror = true;
    final b = Brush()..loadPaint(red);
    s.pushUndo();
    Stroke(s, b, 300, 180, 8).moveTo(350, 170);
    const x = 325 - 200.5, y = 175 - 200.5;
    for (var k = 0; k < 6; k++) {
      final a = k * math.pi / 3;
      for (final f in [1, -1]) {
        final px = 200.5 + x * f * math.cos(a) - y * math.sin(a);
        final py = 200.5 + x * f * math.sin(a) + y * math.cos(a);
        expect(
          s.height[py.round() * 401 + px.round()],
          greaterThan(0.1),
          reason: 'dilim $k ayna $f',
        );
      }
    }
    s.undo();
    expect(s.height.every((v) => v == 0), isTrue);
  });

  test('sayılarla boya: yalnız seçili sayı boyanır, hepsi bitince tamam', () {
    final s = PaintSurface(300, 400, kind: SurfaceKind.linen);
    final o = NumbersOverlay(s, RegionMap(LineArt.byId('yelkenli'), 300, 400));
    expect(o.progress, 0);
    final b = Brush();
    for (var n = 1; n <= o.art.colors.length; n++) {
      o.select(n);
      for (var y = 0.0; y <= 400; y += 8) {
        b.loadPaint(red);
        Stroke(s, b, -5, y, 14).moveTo(305, y);
      }
      o.refresh();
      expect(o.isDone(n), isTrue, reason: '$n: ${o.coverage[n]}');
      if (n < o.art.colors.length) {
        expect(o.coverage[n + 1], 0);
        expect(o.complete, isFalse);
      }
    }
    expect(o.complete, isTrue);
    s.clear();
    o.refresh();
    expect(o.progress, 0);
    o.dispose();
  });

  testWidgets('mod resimle birlikte saklanır, kopyalanır, silinir', (t) async {
    await t.runAsync(() async {
      final store = TempStore();
      final s = PaintSurface(1000, 1000, kind: SurfaceKind.linen);
      await store.saveMode('1', const ArtMode.mandala(folds: 6));
      await store.save('1', s);
      final a = (await store.list()).single;
      expect(a.mode.folds, 6);
      expect(a.format, CanvasFormat.mandala);
      final copy = await store.duplicate('1');
      expect((await store.list()).map((e) => e.mode.kind).toSet(), {
        ModeKind.mandala,
      });
      await store.delete('1');
      await store.delete(copy);
      expect((await store.dir).listSync(), isEmpty);
    });
  });
}
