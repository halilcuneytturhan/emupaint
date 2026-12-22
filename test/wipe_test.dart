import 'dart:typed_data';

import 'package:emupaint/engine/brush.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Float32List red() {
  const c = Color(0xFFD02020);
  return Float32List.fromList([
    toAbsorbance(c.r),
    toAbsorbance(c.g),
    toAbsorbance(c.b),
  ]);
}

void main() {
  test('bezle silinen fırça ıslak boyadan geçince yeniden boyamaz', () {
    final s = PaintSurface(400, 200, kind: SurfaceKind.linen);
    final b = Brush()..loadPaint(red());
    // sol yarıya kalın kırmızı boya
    for (var y = 20.0; y < 180; y += 10) {
      final st = Stroke(s, b, 10, y, 14);
      for (var x = 10.0; x <= 180; x += 4) {
        st.moveTo(x, y);
      }
      b.loadPaint(red());
    }
    final before = Float32List.fromList(s.a);

    b.wipe();
    expect(b.load, 0);
    // kuru fırçayla kırmızının içinden boş tarafa doğru uzun vuruşlar
    for (var y = 40.0; y < 160; y += 20) {
      final st = Stroke(s, b, 60, y, 14);
      for (var x = 60.0; x <= 390; x += 3) {
        st.moveTo(x, y);
      }
    }
    expect(b.load, lessThan(0.03), reason: 'silinmiş fırça dolmamalı');

    // boş taraf (x > 260) kırmızılaşmamalı
    var changed = 0.0;
    for (var y = 30; y < 170; y++) {
      for (var x = 260; x < 400; x++) {
        final i3 = (y * 400 + x) * 3;
        changed += (s.a[i3 + 1] - before[i3 + 1]).abs();
      }
    }
    expect(changed, lessThan(1.0));
  });

  test('boyalı fırça yine tuvalden boya toplayıp karıştırır', () {
    final s = PaintSurface(200, 100, kind: SurfaceKind.linen);
    final b = Brush()..loadPaint(red());
    final st = Stroke(s, b, 10, 50, 12);
    for (var x = 10.0; x <= 190; x += 3) {
      st.moveTo(x, 50);
    }
    expect(b.load, greaterThan(0.03));
  });

  test('bezden sonra palete dokununca ya da sürünce fırça renk alır', () {
    for (final t in [Tool.round, Tool.flat, Tool.liner, Tool.spray]) {
      final p = PaintSurface(300, 300, kind: SurfaceKind.wood);
      p.blob(150, 150, 40, red());
      final b = Brush()
        ..tool = t
        ..wipe();
      Stroke(p, b, 150, 150, 14).tap();
      expect(b.load, 1, reason: '$t dokunma');
      expect(b.color[1], closeTo(red()[1], 0.01));

      b.wipe();
      final st = Stroke(p, b, 125, 150, 14);
      for (var x = 127.0; x < 180; x += 3) {
        st.moveTo(x, 150);
      }
      expect(b.load, greaterThan(0.6), reason: '$t sürme');
    }
    // boş ahşaptan renk gelmez
    final p = PaintSurface(300, 300, kind: SurfaceKind.wood);
    final b = Brush()..wipe();
    Stroke(p, b, 150, 150, 14).tap();
    expect(b.load, 0);
  });

  group('su', () {
    // tuvalin ortasında görünen yeşil kanal: kırmızı boyada düşük = örtücü
    int green(PaintSurface s, int y) {
      s.commit();
      var sum = 0;
      for (var x = 140; x < 160; x++) {
        sum += s.rgba[(y * 300 + x) * 4 + 1];
      }
      return sum ~/ 20;
    }

    void line(PaintSurface s, Brush b, double y) {
      final st = Stroke(s, b, 20, y, 16);
      for (var x = 22.0; x < 280; x += 3) {
        st.moveTo(x, y);
      }
    }

    for (final t in [Tool.round, Tool.flat, Tool.liner, Tool.fill]) {
      test('$t: boya saydamlaşır, bezden sonra yine örtücü', () {
        int paint(void Function(Brush) prep) {
          final s = PaintSurface(300, 100, kind: SurfaceKind.linen);
          final b = Brush()
            ..tool = t
            ..loadPaint(red());
          prep(b);
          t == Tool.fill ? Stroke(s, b, 150, 50, 16).tap() : line(s, b, 50);
          return green(s, 50);
        }

        final dry = paint((_) {});
        final wet = paint((b) => b.dip());
        final wiped = paint(
          (b) => b
            ..dip()
            ..wipe()
            ..loadPaint(red()),
        );
        expect(wet, greaterThan(dry + 40));
        expect(wet, lessThan(215)); // yine de boya görünür
        // kıllar her vuruşta rastgele: iki susuz iz de biraz oynar
        expect((wiped - dry).abs(), lessThan(30));
      });
    }

    test('üst üste sürünce koyulaşır; altındaki rengi silmez', () {
      final s = PaintSurface(300, 100, kind: SurfaceKind.linen);
      final b = Brush()
        ..loadPaint(red())
        ..dip();
      line(s, b, 50);
      final one = green(s, 50);
      for (var i = 0; i < 2; i++) {
        b
          ..loadPaint(red())
          ..dip();
        line(s, b, 50);
      }
      expect(green(s, 50), lessThan(one - 10));

      // kalın kırmızının üstünden sulu sarı: ikisinin karışımı kalır
      final u = PaintSurface(300, 100, kind: SurfaceKind.linen);
      line(u, Brush()..loadPaint(red()), 50);
      final yellow = Float32List.fromList([
        toAbsorbance(0.96),
        toAbsorbance(0.82),
        toAbsorbance(0.12),
      ]);
      line(
        u,
        Brush()
          ..loadPaint(yellow)
          ..dip(),
        50,
      );
      final g = u.a[(50 * 300 + 150) * 3 + 1];
      expect(g, lessThan(red()[1] - 0.2));
      expect(g, greaterThan(yellow[1] + 0.2));
    });

    test('kullandıkça kurur', () {
      final s = PaintSurface(300, 100, kind: SurfaceKind.linen);
      final b = Brush()
        ..loadPaint(red())
        ..dip();
      for (var i = 0; i < 12; i++) {
        line(s, b, 50);
      }
      expect(b.water, 0);
    });
  });
}
