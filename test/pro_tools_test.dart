import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/line_art.dart';
import 'package:emupaint/data/palettes.dart';
import 'package:emupaint/engine/brush.dart';
import 'package:emupaint/engine/overlays.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/widgets/surface_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final blue = absorbanceOf(const Color(0xFF1A4FC9));

void drag(PaintSurface s, Tool t, {double r = 10, double y = 50}) {
  final b = Brush()..tool = t;
  if (t != Tool.eraser) b.loadPaint(blue);
  final st = Stroke(s, b, 10, y, r);
  for (var x = 12.0; x <= 190; x += 4) {
    st.moveTo(x, y);
  }
}

class TempStore extends ArtworkStore {
  final _d = Directory.systemTemp.createTempSync('emupaint_opts');
  @override
  Future<Directory> get dir async => _d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('boya takımları: 8 tüp, kimlikler ve adlar benzersiz', () {
    expect(TubeSet.all.map((s) => s.id).toSet().length, TubeSet.all.length);
    for (final s in TubeSet.all) {
      expect(s.tubes.length, 8, reason: s.name);
      expect(s.tubes.map((t) => t.name).toSet().length, 8, reason: s.name);
    }
    expect(TubeSet.byId('yok').id, 'klasik');
  });

  test('her boya aleti iz bırakır, silgi izi tamamen kaldırır', () {
    for (final t in [Tool.liner, Tool.dry, Tool.spray, Tool.round]) {
      final s = PaintSurface(200, 100, kind: SurfaceKind.linen);
      drag(s, t);
      expect(s.height.where((h) => h > 0.02).length, greaterThan(200));
      drag(s, Tool.eraser, r: 30);
      drag(s, Tool.eraser, r: 30);
      for (var x = 20; x < 180; x++) {
        final i = 50 * 200 + x;
        expect(s.height[i], 0, reason: '$t x=$x');
        expect(s.a[i * 3], s.base[0]);
      }
    }
  });

  test('mürekkep ucu rengini korur ve ince çizer', () {
    final s = PaintSurface(200, 100, kind: SurfaceKind.linen);
    s.blob(100, 50, 30, absorbanceOf(const Color(0xFFF5D21F)));
    final b = Brush()
      ..tool = Tool.liner
      ..loadPaint(blue);
    final st = Stroke(s, b, 10, 50, 10);
    for (var x = 12.0; x < 190; x += 4) {
      st.moveTo(x, 50);
    }
    expect(b.color, blue);
    expect(s.height[60 * 200 + 20], 0);
  });

  test('kazıma: kaplı başlar, kazınca renk çıkar, temizle yeniden kaplar', () {
    final s = PaintSurface(200, 100, kind: SurfaceKind.linen);
    final colors = ScratchTheme.all.first.fill(200, 100);
    s.setScratch(colors, cover: true);
    expect(s.height.every((h) => h > 0.2), isTrue);
    s.pushUndo();
    drag(s, Tool.round);
    const i = 50 * 200 + 100;
    expect(s.height[i], 0);
    expect(s.a[i * 3], closeTo(colors[i * 3], 1e-6));
    s.clear();
    expect(s.height[i], greaterThan(0.2));
    s.undo();
    expect(s.height[i], 0);
  });

  test('tuval rengi boyalı yeri değiştirmez', () {
    final s = PaintSurface(200, 100, kind: SurfaceKind.linen);
    drag(s, Tool.round);
    final painted = s.a[(50 * 200 + 100) * 3];
    final g = absorbanceOf(Ground.byId('siyah').color);
    s.setGround(g);
    expect(s.a[(50 * 200 + 100) * 3], painted);
    expect(s.a[0], g[0]);
  });

  test('adımlar bütün şekilleri sırayla kapsar', () {
    for (final a in LineArt.all) {
      expect(a.stepOf.first, -1);
      final steps = a.stepOf.skip(1).toSet();
      final last = a.stepCount - (a.lines.isEmpty ? 1 : 2);
      expect(steps, {for (var i = 0; i <= last; i++) i}, reason: a.name);
      expect(a.stepCount, inInclusiveRange(4, 10), reason: a.name);
    }
    expect(ArtMode.parse('steps:kedi:3').step, 3);
    expect(ArtMode.parse('scratch:alev').encode(), 'scratch:alev');
  });

  testWidgets('kılavuzlar kaydedilen resme girmez', (t) async {
    await t.runAsync(() async {
      final s = PaintSurface(120, 160, kind: SurfaceKind.linen);
      final plain = await s.toPng();
      s
        ..overlay = StepsOverlay(LineArt.byId('kedi'), 2)
        ..guide = GuideOverlay(GuideKind.grid);
      final a = await s.toImage();
      final px = (await a.toByteData())!.buffer.asUint8List();
      s
        ..overlay = null
        ..guide = null;
      final b = await s.toImage();
      expect(px, (await b.toByteData())!.buffer.asUint8List());
      expect(plain, isNotEmpty);
    });
  });

  testWidgets('seçimler saklanır; bozuk dosya varsayılanla açılır', (t) async {
    await t.runAsync(() async {
      final store = TempStore();
      await store.saveOptions('7', {'tubes': 'neon', 'ground': 'siyah'});
      expect((await store.loadOptions('7'))['tubes'], 'neon');
      File('${(await store.dir).path}/7.opts').writeAsStringSync('{"tub');
      expect(await store.loadOptions('7'), isEmpty);
      expect(await store.loadOptions('yok'), isEmpty);
    });
  });

  testWidgets('sabitleyici: çizgi parmağın kalktığı yere ulaşır', (t) async {
    final s = PaintSurface(300, 300, kind: SurfaceKind.linen);
    await t.pumpWidget(
      Center(
        child: SizedBox.square(
          dimension: 300,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SurfaceView(
              surface: s,
              brush: Brush()
                ..size = 6
                ..loadPaint(Float32List.fromList(blue)),
              steady: 0.85,
            ),
          ),
        ),
      ),
    );
    final o = t.getTopLeft(find.byType(SurfaceView));
    final g = await t.startGesture(o + const Offset(30, 150));
    for (var x = 40.0; x <= 250; x += 15) {
      await g.moveTo(o + Offset(x, 150));
    }
    expect(s.height[150 * 300 + 240], 0); // fırça geriden gelir
    await g.up();
    expect(s.height[150 * 300 + 240], greaterThan(0));
    await t.pump(const Duration(seconds: 1));
  });
}
