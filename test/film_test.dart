import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/film.dart';
import 'package:emupaint/data/line_art.dart';
import 'package:emupaint/data/palettes.dart';
import 'package:emupaint/engine/brush.dart';
import 'package:emupaint/engine/framed.dart';
import 'package:emupaint/engine/overlays.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/screens/replay_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class TempStore extends ArtworkStore {
  final d = Directory.systemTemp.createTempSync('emupaint_film');
  @override
  Future<Directory> get dir async => d;
}

void line(PaintSurface s, double y, [int color = 0xFF1A4FC9]) {
  final b = Brush()..loadPaint(absorbanceOf(Color(color)));
  final st = Stroke(s, b, 20, y, 12);
  for (var x = 22.0; x < s.w - 20; x += 4) {
    st.moveTo(x, y);
  }
}

void main() {
  test('kayıt sürerken çizilen vuruş kaybolmaz', () async {
    final store = TempStore();
    final s = PaintSurface(300, 400, kind: SurfaceKind.linen);
    line(s, 50);
    s.dirty = true;
    final saving = store.save('1', s);
    await Future<void>.delayed(Duration.zero);
    s.pushUndo(); // kayıt bitmeden yeni vuruş
    line(s, 300);
    await saving;
    expect(s.dirty, isTrue, reason: 'yeniden kaydedilmesi gerekir');
    await store.save('1', s);
    expect(s.dirty, isFalse);
    final t = PaintSurface(300, 400, kind: SurfaceKind.linen);
    expect(await store.load('1', t), isTrue);
    expect(t.height[300 * 300 + 150], greaterThan(0.1));
    expect(store.d.listSync().where((f) => f.path.endsWith('.tmp')), isEmpty);
  });

  test('yazılamayan kayıt temiz sayılmaz', () async {
    final store = TempStore();
    final s = PaintSurface(60, 80, kind: SurfaceKind.linen)..dirty = true;
    store.d.deleteSync(recursive: true);
    await expectLater(store.save('1', s), throwsA(isA<FileSystemException>()));
    expect(s.dirty, isTrue);
  });

  test('film: uzun resimde seyrekleşir, dosyadan aynen döner', () async {
    final f = Film();
    for (var i = 0; i < 400; i++) {
      f.add(Uint8List.fromList([i & 255, i >> 8]));
    }
    expect(f.frames.length, lessThanOrEqualTo(Film.maxFrames));
    expect(f.frames.first, [0, 0]);
    final g = Film()..decode(f.encode());
    expect(g.frames, f.frames);
    // yarım dosya: okunan kareler kalır, hata vermez
    final cut = f.encode();
    final h = Film()..decode(Uint8List.sublistView(cut, 0, cut.length ~/ 2));
    expect(h.frames.length, inExclusiveRange(10, f.frames.length));
    Film().decode(Uint8List(3));
  });

  test('film resimle birlikte saklanır, kopyalanır, silinir', () async {
    final store = TempStore();
    final s = PaintSurface(300, 400, kind: SurfaceKind.linen);
    final f = Film();
    for (final y in [50.0, 150.0, 250.0]) {
      line(s, y);
      f.capture(s);
    }
    await store.save('1', s);
    await store.saveFilm('1', f);
    final copy = await store.duplicate('1');
    final g = Film();
    await store.loadFilm(copy, g);
    expect(g.frames.length, 3);
    await store.delete('1');
    expect(File('${store.d.path}/1.film').existsSync(), isFalse);
  });

  testWidgets('hareketli resim: bütün kareler, bitmiş hali en sonda', (
    t,
  ) async {
    await t.runAsync(() async {
      final s = PaintSurface(1200, 1600, kind: SurfaceKind.linen);
      final f = Film();
      final w = Stopwatch()..start();
      for (var i = 0; i < 60; i++) {
        line(s, 60 + i * 25.0, 0xFF000000 | (i * 4000037));
        f.capture(s);
      }
      await f.settle();
      debugPrint(
        'film: ${f.frames.length} kare, ${f.encode().length ~/ 1024} KB',
      );
      s.overlay = LineArtOverlay(LineArt.byId('kedi'));
      w.reset();
      final gif = await Film.gif(f.frames, s, last: await s.toPng());
      debugPrint('gif: ${gif.length ~/ 1024} KB, ${w.elapsedMilliseconds} ms');
      final codec = await ui.instantiateImageCodec(gif);
      expect(codec.frameCount, 49);
      expect((await codec.getNextFrame()).image.width, 360);
      File('${Directory.systemTemp.path}/emupaint_film.gif')
          .writeAsBytesSync(gif);
    });
  });

  testWidgets('çerçeve resmi büyütür, resmin kendisi bozulmaz', (t) async {
    await t.runAsync(() async {
      final s = PaintSurface(600, 800, kind: SurfaceKind.linen);
      line(s, 400, 0xFFD02020);
      final art = await s.toImage();
      final png = await framedPng(art);
      final img = (await (await ui.instantiateImageCodec(
        png,
      )).getNextFrame()).image;
      expect(img.width, greaterThan(600));
      final a = (await art.toByteData())!, b = (await img.toByteData())!;
      final pad = (img.width - 600) ~/ 2;
      expect(
        b.getUint32(((400 + pad) * img.width + 300 + pad) * 4),
        a.getUint32((400 * 600 + 300) * 4),
      );
      File('${Directory.systemTemp.path}/emupaint_frame.png')
          .writeAsBytesSync(png);
    });
  });

  testWidgets('izleme ekranı oynar, durur, başa sarar', (t) async {
    late Uint8List png;
    final s = PaintSurface(60, 80, kind: SurfaceKind.linen);
    await t.runAsync(() async => png = await s.toPng());
    for (final size in const [Size(320, 568), Size(667, 375)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: ReplayScreen(
            key: UniqueKey(),
            frames: [png, png, png],
            last: png,
            surface: s,
          ),
        ),
      );
      expect(find.byTooltip('Duraklat'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 360));
      }
      expect(t.widget<Slider>(find.byType(Slider)).value, 3);
      await t.tap(find.byTooltip('Oynat'));
      await t.pump();
      expect(t.widget<Slider>(find.byType(Slider)).value, 0);
      await t.tap(find.byTooltip('Duraklat'));
      await t.pump();
    }
    await t.pumpWidget(const SizedBox());
  });
}
