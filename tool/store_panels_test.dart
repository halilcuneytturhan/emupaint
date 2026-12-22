// App Store görsellerinin ham ekranlarını üretir (uygulamanın kendi motoruyla
// boyanmış örnek resimlerle):
//   flutter test tool/store_panels_test.dart && python3 tool/store_panels.py
// Ham ekranlar: build/store_raw/  Sonuç: store_assets/appstore_1.1/
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/film.dart';
import 'package:emupaint/data/lang.dart';
import 'package:emupaint/data/line_art.dart';
import 'package:emupaint/data/palettes.dart';
import 'package:emupaint/engine/brush.dart';
import 'package:emupaint/engine/overlays.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/engine/region_map.dart';
import 'package:emupaint/main.dart';
import 'package:emupaint/screens/gallery_screen.dart';
import 'package:emupaint/screens/replay_screen.dart';
import 'package:emupaint/screens/studio_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'store_screenshots_test.dart' show loadFonts, paintPaletteMixes;

const raw = 'build/store_raw';
const only = String.fromEnvironment('dev'); // yalnız iphone ya da ipad
const lang = String.fromEnvironment('lang', defaultValue: 'tr');

class PanelStore extends ArtworkStore {
  PanelStore([this.painter, this.items = const []]);
  final void Function(PaintSurface s)? painter;
  final List<Artwork> items;
  @override
  Future<bool> tourSeen() async => true;
  @override
  Future<List<Artwork>> list() async => items;
  @override
  Future<bool> load(String id, PaintSurface s) async {
    painter?.call(s);
    s.commit();
    s.dirty = false;
    return true;
  }

  @override
  Future<bool> loadPalette(String id, PaintSurface p) async {
    paintPaletteMixes(p);
    p.commit();
    p.dirty = false;
    return true;
  }

  @override
  Future<Map<String, String>> loadOptions(String id) async => {};
  @override
  Future<void> saveOptions(String id, Map<String, String> o) async {}
  @override
  Future<void> loadFilm(String id, Film film) async {}
  @override
  Future<void> saveFilm(String id, Film film) async {}
  @override
  Future<void> saveMode(String id, ArtMode mode) async {}
  @override
  Future<void> save(String id, PaintSurface s) async {}
  @override
  Future<void> savePalette(String id, PaintSurface p) async {}
}

/// Göl kenarında gün batımı: fırçanın bakarak boyayacağı taslak (600×800).
void lake(Canvas c) {
  final rnd = math.Random(11);
  Paint grad(Rect r, List<int> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [for (final x in colors) Color(0xFF000000 | x)],
    ).createShader(r);
  const sky = Rect.fromLTWH(0, 0, 600, 440);
  c.drawRect(
    sky,
    grad(sky, [0x3C5C9E, 0x7C7FB8, 0xD98FA0, 0xF7A968, 0xFCD98A]),
  );
  // güneş ve ışığı
  for (final (r, a) in const [(120.0, 40), (80.0, 70), (52.0, 110)]) {
    c.drawCircle(
      const Offset(385, 335),
      r,
      Paint()..color = Color.fromARGB(a, 255, 236, 170),
    );
  }
  c.drawCircle(
    const Offset(385, 335),
    32,
    Paint()..color = const Color(0xFFFFF6CF),
  );
  // bulutlar
  for (final (x, y, w) in const [
    (120.0, 110.0, 190.0), (430.0, 70.0, 220.0), (300.0, 190.0, 160.0),
    (60.0, 235.0, 150.0), (530.0, 215.0, 170.0), //
  ]) {
    for (var i = 0; i < 9; i++) {
      final cx = x + (rnd.nextDouble() - .5) * w;
      final cy = y + (rnd.nextDouble() - .5) * 26;
      final o = Rect.fromCenter(
        center: Offset(cx, cy),
        width: w * .45,
        height: 26,
      );
      c.drawOval(o.translate(0, 9), Paint()..color = const Color(0xFFB9748E));
      c.drawOval(o, Paint()..color = const Color(0xFFFBC9A6));
    }
  }
  Path ridge(double base, double amp, List<double> peaks) {
    final p = Path()..moveTo(-20, 460);
    for (var i = 0; i < peaks.length; i++) {
      p.lineTo(-20 + 640 * i / (peaks.length - 1), base - peaks[i] * amp);
    }
    return p
      ..lineTo(620, 460)
      ..close();
  }

  c.drawPath(
    ridge(400, 150, [.2, .55, .4, .95, .5, .7, .3, .6, .85, .45, .6]),
    Paint()..color = const Color(0xFF8C83B4),
  );
  // karlı tepe
  c.drawPath(
    Path()
      ..moveTo(172, 258)
      ..lineTo(145, 300)
      ..lineTo(162, 292)
      ..lineTo(174, 312)
      ..lineTo(188, 290)
      ..lineTo(203, 300)
      ..close(),
    Paint()..color = const Color(0xFFFBE3D4),
  );
  c.drawPath(
    ridge(420, 100, [.9, .6, .75, .3, .45, .2, .15, .3, .4, .8, 1.0]),
    Paint()..color = const Color(0xFF55608F),
  );
  c.drawPath(
    ridge(436, 50, [1.0, .9, .6, .45, .2, .1, .1, .2, .5, .8, 1.1]),
    Paint()..color = const Color(0xFF2F4A5E),
  );
  // göl
  const water = Rect.fromLTWH(0, 440, 600, 270);
  c.drawRect(water, grad(water, [0xF9C27C, 0xD98C93, 0x7277AE, 0x34528C]));
  for (var i = 0; i < 90; i++) {
    final y = 446 + rnd.nextDouble() * 215;
    final near = (y - 440) / 230;
    final x = 385 + (rnd.nextDouble() - .5) * (60 + near * 150);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: 26 + 40 * near, height: 5),
        const Radius.circular(3),
      ),
      Paint()..color = Color(i.isEven ? 0xFFFFE9AE : 0xFFF9B871),
    );
  }
  for (var i = 0; i < 60; i++) {
    final y = 470 + rnd.nextDouble() * 190, x = rnd.nextDouble() * 600;
    c.drawRect(
      Rect.fromCenter(center: Offset(x, y), width: 60, height: 4),
      Paint()..color = Color(i.isEven ? 0xFF4C639C : 0xFFA884A8),
    );
  }
  // çayır
  final bank = Path()
    ..moveTo(0, 610)
    ..quadraticBezierTo(170, 640, 300, 690)
    ..quadraticBezierTo(450, 690, 600, 640)
    ..lineTo(600, 800)
    ..lineTo(0, 800)
    ..close();
  c.drawPath(
    bank,
    grad(const Rect.fromLTWH(0, 610, 600, 190), [
      0x7F9A48, 0x4F7A3C, 0x2C5232, //
    ]),
  );
  // çamlar
  void pine(double x, double y, double h, int color, int light) {
    c.drawRect(
      Rect.fromLTWH(x - h * .02, y - h * .12, h * .04, h * .14),
      Paint()..color = const Color(0xFF4A3024),
    );
    for (var i = 0; i < 6; i++) {
      final t = i / 6, ty = y - h * (.1 + .15 * i), w = h * .23 * (1 - t * .85);
      for (final (dx, col) in [(0.0, color), (w * .35, light)]) {
        c.drawPath(
          Path()
            ..moveTo(x + dx * .5, ty - h * .22)
            ..lineTo(x + w - dx * .3, ty)
            ..lineTo(x - w + dx * 2.4, ty)
            ..close(),
          Paint()..color = Color(0xFF000000 | col),
        );
      }
    }
  }

  pine(140, 655, 230, 0x23463F, 0x3F6B4A);
  pine(28, 660, 360, 0x1B3A36, 0x35604A);
  pine(88, 690, 300, 0x1F403A, 0x44704A);
  pine(572, 690, 270, 0x1F403A, 0x55784A);
  pine(520, 680, 170, 0x2A4C44, 0x5C7E4C);
  // çiçekler
  for (var i = 0; i < 130; i++) {
    final y = 690 + rnd.nextDouble() * 105, x = rnd.nextDouble() * 600;
    final r = 3 + (y - 680) / 22;
    c.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..color = Color(
          const [
            0xFFF26B5B, 0xFFFFD35A, 0xFFF7F0E4, 0xFFE77FA8, 0xFFB08BE0, //
          ][i % 5],
        ),
    );
  }
}

Future<(Uint8List, int, int)> sketch(void Function(Canvas) draw) async {
  final rec = ui.PictureRecorder();
  draw(Canvas(rec));
  final im = await rec.endRecording().toImage(600, 800);
  return ((await im.toByteData())!.buffer.asUint8List(), 600, 800);
}

/// Taslağa bakarak kalından inceye fırça vuruşlarıyla boyar.
void paintFrom(
  PaintSurface s,
  (Uint8List, int, int) ref, {
  void Function()? every,
}) {
  final (px, rw, rh) = ref;
  final rnd = math.Random(5);
  final k = s.w / rw;
  double at(double x, double y, int c) =>
      px[(y.round().clamp(0, rh - 1) * rw + x.round().clamp(0, rw - 1)) * 4 +
          c] /
      255;
  double lum(double x, double y) =>
      .3 * at(x, y, 0) + .6 * at(x, y, 1) + .1 * at(x, y, 2);
  final b = Brush();
  var n = 0;
  for (final (r, gap, len, limit) in const [
    (22.0, 17.0, 5, 0.0), (10.0, 8.5, 5, .05), (4.6, 5.0, 4, .09), //
    (2.4, 3.4, 3, .15),
  ]) {
    s.commit();
    final spots = [
      for (var y = 0.0; y < rh; y += gap)
        for (var x = 0.0; x < rw; x += gap)
          Offset(
            x + (rnd.nextDouble() - .5) * gap,
            y + (rnd.nextDouble() - .5) * gap,
          ),
    ]..shuffle(rnd);
    for (final p in spots) {
      if (limit > 0) {
        final i =
            ((p.dy * k).round().clamp(0, s.h - 1) * s.w +
                (p.dx * k).round().clamp(0, s.w - 1)) *
            4;
        var e = 0.0;
        for (var c = 0; c < 3; c++) {
          e += (s.rgba[i + c] / 255 - at(p.dx, p.dy, c)).abs();
        }
        if (e / 3 < limit) continue;
      }
      final v = .97 + rnd.nextDouble() * .06; // elde karışmış boya gibi
      final col = [for (var c = 0; c < 3; c++) at(p.dx, p.dy, c)];
      b.tool = r > 9 ? Tool.flat : Tool.round;
      b.loadPaint(
        Float32List.fromList([
          for (final c in col) toAbsorbance((c * v).clamp(0, 1)),
        ]),
      );
      var x = p.dx, y = p.dy;
      final st = Stroke(s, b, x * k, y * k, r * k);
      final d = r * .8;
      for (var i = 0; i < len; i++) {
        final gx = lum(x + d, y) - lum(x - d, y);
        final gy = lum(x, y + d) - lum(x, y - d);
        final g = math.sqrt(gx * gx + gy * gy);
        // kenar boyunca, düz yerde yatay
        var dx = g > .03 ? -gy / g : 1.0, dy = g > .03 ? gx / g : .08;
        if (dx < 0) (dx, dy) = (-dx, -dy);
        x += dx * r * .7;
        y += dy * r * .7;
        var off = 0.0;
        for (var c = 0; c < 3; c++) {
          off += (at(x, y, c) - col[c]).abs();
        }
        if (i > 0 && off > .3) break;
        st.moveTo(x * k, y * k);
      }
      if (++n % 220 == 0) every?.call();
    }
  }
}

/// Çizimin [count] kadar bölgesini, çizgide kalarak fırçayla boyar.
void colorArt(PaintSurface s, String id, bool Function(int shape) want) {
  final art = LineArt.byId(id);
  final map = RegionMap(art, s.w, s.h);
  final b = Brush()..tool = Tool.flat;
  s.mask = map.ids;
  final k = s.w / LineArt.width;
  for (var i = 0; i < art.shapes.length; i++) {
    if (!want(i)) continue;
    s.maskValue = i;
    final r = art.shapes[i].path.getBounds();
    for (var y = r.top; y < r.bottom + 8; y += 9) {
      b.loadPaint(absorbanceOf(art.colors[art.shapes[i].number - 1]));
      final st = Stroke(s, b, (r.left - 12) * k, y * k, 9 * k);
      for (var x = r.left; x < r.right + 12; x += 12) {
        st.moveTo(x * k, (y + math.sin(x / 34) * 2) * k);
      }
    }
  }
  s
    ..mask = null
    ..maskValue = -1;
}

void paintMandala(PaintSurface s) {
  s
    ..folds = 12
    ..mirror = true;
  final b = Brush();
  final c = s.w / 2;
  void petal(int color, double r0, double r1, double wide, double r) {
    b.loadPaint(absorbanceOf(Color(0xFF000000 | color)));
    final st = Stroke(s, b, c, c - r0, r);
    for (var i = 1; i <= 16; i++) {
      final t = i / 16;
      final a = math.sin(t * math.pi) * wide, d = r0 + (r1 - r0) * t;
      st.moveTo(c + math.sin(a) * d, c - math.cos(a) * d);
    }
  }

  petal(0x2F5FB3, 330, 470, .20, 13);
  petal(0x29A3A8, 300, 420, .13, 10);
  petal(0xE8792B, 210, 330, .24, 12);
  petal(0xF7CF4D, 215, 300, .12, 9);
  petal(0xC2334D, 110, 225, .25, 11);
  petal(0xF2A3B8, 120, 200, .12, 7);
  petal(0x5B3A8C, 30, 115, .24, 9);
  for (final (d, a, r, color) in const [
    (445.0, .262, 11.0, 0xC2334D), (350.0, .262, 9.0, 0xF7CF4D), //
    (245.0, .262, 8.0, 0x2F5FB3), (150.0, .262, 6.0, 0x29A3A8),
    (478.0, 0.0, 7.0, 0xE8792B),
  ]) {
    b.loadPaint(absorbanceOf(Color(color | 0xFF000000)));
    Stroke(s, b, c + math.sin(a) * d, c - math.cos(a) * d, r).tap();
  }
  s
    ..folds = 1
    ..mirror = false;
}

/// Kazıma: gece şehrinin üstünde havai fişekler.
void scratchArt(PaintSurface s) {
  s.setScratch(ScratchTheme.all.first.fill(s.w, s.h), cover: true);
  final rnd = math.Random(4);
  final b = Brush()..tool = Tool.round;
  final k = s.w / 600;
  void line(double x0, double y0, double x1, double y1, double r) {
    final st = Stroke(s, b, x0 * k, y0 * k, r * k);
    st.moveTo(x1 * k, y1 * k);
  }

  for (final (x, y, r, n) in const [
    (200.0, 190.0, 150.0, 28), (440.0, 130.0, 105.0, 22), //
    (430.0, 350.0, 120.0, 24), (120.0, 420.0, 80.0, 18),
  ]) {
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * i / n, o = Offset.fromDirection(a);
      final e = r * (i.isEven ? 1 : .72);
      line(
        x + o.dx * r * .22,
        y + o.dy * r * .22,
        x + o.dx * e,
        y + o.dy * e,
        2.2,
      );
      Stroke(
        s,
        b,
        (x + o.dx * (e + 9)) * k,
        (y + o.dy * (e + 9)) * k,
        3.4 * k,
      ).tap();
    }
  }
  var x = 10.0;
  while (x < 580) {
    final w = 48 + rnd.nextDouble() * 34, top = 560 + rnd.nextDouble() * 110;
    line(x, 790, x, top, 2);
    line(x, top, x + w, top, 2);
    line(x + w, top, x + w, 790, 2);
    for (var wy = top + 18; wy < 780; wy += 24) {
      for (var wx = x + 12; wx < x + w - 6; wx += 15) {
        if (rnd.nextDouble() < .6) line(wx, wy, wx + 5, wy, 3.4);
      }
    }
    x += w + 8;
  }
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> shot(WidgetTester t, String name, double pr) async {
  await settle(t);
  final ro = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('root')),
  );
  await t.runAsync(() async {
    final im = await ro.toImage(pixelRatio: pr);
    final d = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$raw/${lang}_$name.png').writeAsBytesSync(d!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

void main() {
  late PaintSurface hero, vase;
  final film = Film();
  late List<Artwork> items;

  setUpAll(() async {
    Lang.forceTurkish = lang == 'tr';
    await loadFonts();
    Directory(raw).createSync(recursive: true);
    hero = PaintSurface(1200, 1600, kind: SurfaceKind.linen);
    paintFrom(hero, await sketch(lake), every: () => film.capture(hero));
    hero.commit();
    vase = PaintSurface(900, 1200, kind: SurfaceKind.linen);
    paintFrom(
      vase,
      await sketch(
        (c) =>
            LineArt.byId('cicekler')
                .paintPreview(c, const Size(600, 800), colored: true),
      ),
    );
    final owl = PaintSurface(900, 1200, kind: SurfaceKind.linen);
    colorArt(owl, 'baykus', (_) => true);
    owl.overlay = LineArtOverlay(LineArt.byId('baykus'));
    final man = PaintSurface(1000, 1000, kind: SurfaceKind.linen);
    paintMandala(man);
    final scr = PaintSurface(900, 1200, kind: SurfaceKind.linen);
    scratchArt(scr);
    final boat = PaintSurface(900, 1200, kind: SurfaceKind.linen);
    paintFrom(
      boat,
      await sketch(
        (c) =>
            LineArt.byId('yelkenli')
                .paintPreview(c, const Size(600, 800), colored: true),
      ),
    );
    items = [];
    var day = 21;
    for (final (s, n) in [
      (hero, 'gol'), (vase, 'vazo'), (man, 'mandala'), (owl, 'baykus'), //
      (boat, 'yelkenli'), (scr, 'kazima'),
    ]) {
      s.commit();
      final f = File('$raw/thumb_${lang}_${only}_$n.png')
        ..writeAsBytesSync(await s.toPng());
      items.add(
        Artwork(n, f, DateTime(2026, 12, day--), CanvasFormat('', s.w, s.h)),
      );
    }
  });

  for (final (dev, size, pr) in const [
    ('iphone', Size(393, 852), 3.0),
    ('ipad', Size(1032, 1376), 2.0),
  ]) {
    if (only != '' && only != dev) continue;

    Future<void> open(WidgetTester t, ArtworkStore store, Widget home) async {
      t.view.physicalSize = size * pr;
      t.view.devicePixelRatio = pr;
      // çentik ve alt çizgi payı
      t.view.padding = FakeViewPadding(top: 44 * pr, bottom: 20 * pr);
      debugDisableShadows = false; // gölgeler gerçekteki gibi yumuşak
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('root'),
          child: EmuPaintApp(store: store, home: home),
        ),
      );
      await t.runAsync(() async {
        final ctx = t.element(find.byType(Scaffold).first);
        for (final a in ['wordmark', 'mark']) {
          await precacheImage(AssetImage('assets/brand/$a.png'), ctx);
        }
        for (final a in items) {
          await precacheImage(FileImage(a.thumb), ctx);
        }
      });
      await settle(t);
    }

    Future<void> studio(
      WidgetTester t,
      ArtMode mode,
      void Function(PaintSurface) paint, {
      CanvasFormat format = CanvasFormat.portrait,
    }) async {
      final store = PanelStore(paint);
      await open(
        t,
        store,
        StudioScreen(store: store, artworkId: 'x', mode: mode, format: format),
      );
    }

    testWidgets('$dev yağlı boya', (t) async {
      await studio(t, ArtMode.free, (s) {
        s.restore(
          Float32List.fromList(hero.a),
          Float32List.fromList(hero.height),
        );
      });
      await shot(t, '${dev}_1', pr);
    });

    testWidgets('$dev galeri', (t) async {
      final store = PanelStore(null, items);
      await open(t, store, GalleryScreen(store: store));
      await shot(t, '${dev}_2', pr);
    });

    testWidgets('$dev film', (t) async {
      late Uint8List last;
      await t.runAsync(() async {
        await film.settle();
        last = await hero.toPng();
      });
      await open(
        t,
        PanelStore(),
        ReplayScreen(frames: film.frames, last: last, surface: hero),
      );
      await t.tap(find.byTooltip('Duraklat'.tr).hitTestable());
      await t.pump();
      t.widget<Slider>(find.byType(Slider)).onChanged!(
        film.frames.length * .22,
      );
      await t.pump();
      await shot(t, '${dev}_3', pr);
    });

    testWidgets('$dev boyama', (t) async {
      final n = LineArt.byId('kelebek').shapes.length;
      await studio(
        t,
        const ArtMode.coloring('kelebek'),
        (s) => colorArt(s, 'kelebek', (i) => i < n * .7),
      );
      await shot(t, '${dev}_4', pr);
    });

    testWidgets('$dev sayılar', (t) async {
      final art = LineArt.byId('fener');
      await studio(
        t,
        const ArtMode.numbers('fener'),
        (s) => colorArt(
          s,
          'fener',
          (i) => art.shapes[i].number <= 3 || art.shapes[i].number == 6,
        ),
      );
      await shot(t, '${dev}_5', pr);
    });

    testWidgets('$dev adımlar', (t) async {
      await studio(t, const ArtMode.steps('kedi', step: 3), (s) {
        final art = LineArt.byId('kedi');
        final b = Brush()
          ..tool = Tool.liner
          ..loadPaint(absorbanceOf(const Color(0xFF2A2320)));
        final k = s.w / LineArt.width;
        for (var i = 0; i < art.shapes.length; i++) {
          if (art.stepOf[i] < 0 || art.stepOf[i] > 2) continue;
          for (final m in art.shapes[i].path.computeMetrics()) {
            Offset p(double d) => m.getTangentForOffset(d)!.position * k;
            final st = Stroke(s, b, p(0).dx, p(0).dy, 8 * k);
            for (var d = 4.0; d < m.length; d += 4) {
              st.moveTo(p(d).dx, p(d).dy);
            }
          }
        }
      });
      await shot(t, '${dev}_6', pr);
    });

    testWidgets('$dev mandala', (t) async {
      await studio(
        t,
        const ArtMode.mandala(folds: 12, mirror: true),
        paintMandala,
        format: CanvasFormat.mandala,
      );
      await shot(t, '${dev}_7', pr);
    });

    testWidgets('$dev kazıma', (t) async {
      await studio(t, const ArtMode.scratch(), scratchArt);
      await shot(t, '${dev}_8', pr);
    });
  }
}
