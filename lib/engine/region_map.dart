import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../data/line_art.dart';

/// Bir çizimin bölgelerini piksellere döker: her piksel hangi şekle ait?
/// Ekran kartına değil işlemciye çizilir; sonuç her cihazda aynıdır.
class RegionMap {
  RegionMap(this.art, this.w, this.h) : ids = Uint8List(w * h) {
    for (var i = 0; i < art.shapes.length; i++) {
      _fill(art.shapes[i].path, i);
    }
    _placeLabels();
  }

  final LineArt art;
  final int w, h;
  final Uint8List ids; // şeklin sırası

  /// Sayıların yeri: (şekil sırası, merkez, sığan en büyük dairenin yarıçapı).
  final List<(int, Offset, double)> labels = [];

  /// Piksel başına renk numarası (sayılarla boyama).
  Uint8List numbers() {
    final lut = [for (final s in art.shapes) s.number];
    final out = Uint8List(ids.length);
    for (var i = 0; i < ids.length; i++) {
      out[i] = lut[ids[i]];
    }
    return out;
  }

  /// Tarama çizgisiyle doldurma; her kontur ayrı doldurulur.
  void _fill(Path path, int id) {
    final sx = w / LineArt.width, sy = h / LineArt.height;
    for (final m in path.computeMetrics()) {
      final n = math.max(8, (m.length * sx / 2.5).ceil());
      final pts = [
        for (var i = 0; i < n; i++)
          m.getTangentForOffset(m.length * i / n)!.position.scale(sx, sy),
      ];
      final rows = <int, List<double>>{};
      for (var i = 0; i < n; i++) {
        var a = pts[i], b = pts[(i + 1) % n];
        if (a.dy > b.dy) (a, b) = (b, a);
        final y0 = math.max(0, (a.dy - 0.5).ceil());
        final y1 = math.min(h - 1, (b.dy - 0.5).ceil() - 1);
        for (var y = y0; y <= y1; y++) {
          final t = (y + 0.5 - a.dy) / (b.dy - a.dy);
          (rows[y] ??= []).add(a.dx + (b.dx - a.dx) * t);
        }
      }
      rows.forEach((y, xs) {
        xs.sort();
        for (var k = 0; k + 1 < xs.length; k += 2) {
          final x0 = math.max(0, (xs[k] - 0.5).ceil());
          final x1 = math.min(w, (xs[k + 1] - 0.5).ceil());
          if (x1 > x0) ids.fillRange(y * w + x0, y * w + x1, id);
        }
      });
    }
  }

  /// Her parçanın kenarlardan en uzak noktasını bulur (sayı oraya yazılır).
  void _placeLabels() {
    const q = 4;
    final gw = w ~/ q, gh = h ~/ q;
    int id(int x, int y) => ids[(y * q + 2) * w + x * q + 2];
    // kenara uzaklık (iki geçişli yaklaşık)
    final d = Float32List(gw * gh);
    double at(int x, int y, int me) =>
        x < 0 || y < 0 || x >= gw || y >= gh || id(x, y) != me
        ? 0
        : d[y * gw + x];
    void relax(int x, int y, int s) {
      final me = id(x, y), k = y * gw + x;
      var v = d[k];
      v = math.min(v, at(x - s, y, me) + 1);
      v = math.min(v, at(x, y - s, me) + 1);
      v = math.min(v, at(x - s, y - s, me) + 1.41);
      v = math.min(v, at(x + s, y - s, me) + 1.41);
      d[k] = v;
    }

    d.fillRange(0, d.length, 1e6);
    for (var y = 0; y < gh; y++) {
      for (var x = 0; x < gw; x++) {
        relax(x, y, 1);
      }
    }
    for (var y = gh - 1; y >= 0; y--) {
      for (var x = gw - 1; x >= 0; x--) {
        relax(x, y, -1);
      }
    }
    // bağlı parçalar
    final seen = Uint8List(gw * gh);
    final stack = <int>[];
    for (var s = 0; s < seen.length; s++) {
      if (seen[s] == 1) continue;
      final me = id(s % gw, s ~/ gw);
      var best = s;
      seen[s] = 1;
      stack.add(s);
      while (stack.isNotEmpty) {
        final k = stack.removeLast(), x = k % gw, y = k ~/ gw;
        if (d[k] > d[best]) best = k;
        for (final (nx, ny) in [
          (x - 1, y),
          (x + 1, y),
          (x, y - 1),
          (x, y + 1),
        ]) {
          if (nx < 0 || ny < 0 || nx >= gw || ny >= gh) continue;
          final j = ny * gw + nx;
          if (seen[j] == 0 && id(nx, ny) == me) {
            seen[j] = 1;
            stack.add(j);
          }
        }
      }
      if (d[best] >= 3) {
        labels.add((
          me,
          Offset((best % gw) * q + 2.0, (best ~/ gw) * q + 2.0),
          d[best] * q,
        ));
      }
    }
  }
}
