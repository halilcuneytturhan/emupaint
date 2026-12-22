import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../data/line_art.dart';
import 'paint_surface.dart';
import 'region_map.dart';

/// Boyama kitabı çizgileri.
class LineArtOverlay extends SurfaceOverlay {
  LineArtOverlay(this.art);
  final LineArt art;

  @override
  void paint(Canvas canvas, Size size, {required bool export}) {
    canvas.save();
    canvas.scale(size.width / LineArt.width, size.height / LineArt.height);
    art.paintLines(canvas);
    canvas.restore();
  }
}

/// Adım adım çizim kılavuzu; kaydedilen resimde yer almaz.
class StepsOverlay extends SurfaceOverlay {
  StepsOverlay(this.art, this._step);
  final LineArt art;
  int _step;

  /// Son adımdan sonrası: kılavuz gizli.
  int get step => _step;
  set step(int v) {
    _step = v;
    notifyListeners();
  }

  @override
  void paint(Canvas canvas, Size size, {required bool export}) {
    if (export || _step >= art.stepCount) return;
    canvas.save();
    canvas.scale(size.width / LineArt.width, size.height / LineArt.height);
    art.paintStep(canvas, _step);
    canvas.restore();
  }
}

enum GuideKind { none, thirds, grid, perspective }

/// Oranları tutturmak için ızgara ya da tek kaçışlı perspektif çizgileri.
class GuideOverlay extends SurfaceOverlay {
  GuideOverlay(this.kind);
  final GuideKind kind;

  @override
  void paint(Canvas canvas, Size size, {required bool export}) {
    if (export || kind == GuideKind.none) return;
    // açık ve koyu zeminde de seçilsin: koyu çizginin yanında açık çizgi
    final w = size.shortestSide / 800;
    for (final (d, color) in [
      (w, const Color(0x55FFFFFF)),
      (0.0, const Color(0x66203A5C)),
    ]) {
      final p = Paint()
        ..strokeWidth = w
        ..color = color;
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      canvas.translate(d, d);
      switch (kind) {
        case GuideKind.none:
          break;
        case GuideKind.thirds:
          _cells(canvas, size, p, size.width / 3, size.height / 3);
        case GuideKind.grid:
          final c = size.shortestSide / 8;
          _cells(canvas, size, p, c, c);
        case GuideKind.perspective:
          final v = Offset(size.width / 2, size.height * 0.42);
          canvas.drawLine(Offset(0, v.dy), Offset(size.width, v.dy), p);
          final len = size.longestSide * 1.5;
          for (var i = 0; i < 24; i++) {
            final a = i * math.pi / 12;
            canvas.drawLine(v, v + Offset(math.cos(a), math.sin(a)) * len, p);
          }
      }
      canvas.restore();
    }
  }

  void _cells(Canvas c, Size s, Paint p, double dx, double dy) {
    for (var x = dx; x < s.width - 1; x += dx) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    }
    for (var y = dy; y < s.height - 1; y += dy) {
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
  }
}

/// Mandala: dilimleri gösteren silik kılavuz. Kaydedilen resimde görünmez.
class MandalaOverlay extends SurfaceOverlay {
  MandalaOverlay(this.surface);
  final PaintSurface surface;

  void refresh() => notifyListeners();

  @override
  void paint(Canvas canvas, Size size, {required bool export}) {
    if (export) return;
    final c = size.center(Offset.zero);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width / 700
      ..color = const Color(0x553A1D0F);
    final n = surface.folds * (surface.mirror ? 2 : 1);
    final len = size.longestSide;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * i / n - math.pi / 2;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * len, p);
    }
    for (var r = 1; r <= 3; r++) {
      canvas.drawCircle(c, size.shortestSide * r / 6.4, p);
    }
    canvas.restore();
  }
}

/// Sayılarla boyama: seçili sayı, ilerleme ve ipuçları.
class NumbersOverlay extends LineArtOverlay {
  NumbersOverlay(this.surface, this.map)
    : numbers = map.numbers(),
      super(map.art) {
    surface
      ..mask = numbers
      ..maskValue = 1
      ..addListener(_painted);
    refresh();
  }

  /// Bir sayının bitmiş sayılması için boyanması gereken pay.
  static const doneAt = 0.93;
  static const _q = 4; // ilerleme her 4. pikselden hesaplanır

  final PaintSurface surface;
  final RegionMap map;
  final Uint8List numbers;
  late final List<double> coverage = List.filled(art.colors.length + 1, 0);
  double progress = 0;
  ui.Image? _hint;
  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;

  int get selected => surface.maskValue;
  bool isDone(int n) => coverage[n] >= doneAt;
  bool get complete => progress >= 1;

  void select(int n) {
    surface.maskValue = n;
    refresh();
  }

  /// Boya sürüldükçe ilerlemeyi seyrek aralıklarla tazele.
  void _painted() {
    _timer ??= Timer(const Duration(milliseconds: 150), () {
      _timer = null;
      refresh();
    });
  }

  void refresh() {
    if (_disposed) return;
    final w = surface.w, gw = w ~/ _q, gh = surface.h ~/ _q;
    final total = List.filled(coverage.length, 0);
    final filled = List.filled(coverage.length, 0);
    final px = Uint8List(gw * gh * 4);
    for (var y = 0; y < gh; y++) {
      for (var x = 0; x < gw; x++) {
        final i = (y * _q + 2) * w + x * _q + 2;
        final n = numbers[i];
        total[n]++;
        if (surface.height[i] > 0.03) {
          filled[n]++;
        } else if (n == selected) {
          // seçili sayının boş yerleri: çapraz tarama (saydam altın)
          final a = (x + y) % 8 < 4 ? 120 : 45;
          final k = (y * gw + x) * 4;
          px[k] = 243 * a ~/ 255;
          px[k + 1] = 188 * a ~/ 255;
          px[k + 2] = 86 * a ~/ 255;
          px[k + 3] = a;
        }
      }
    }
    var sum = 0.0, used = 0;
    for (var n = 1; n < coverage.length; n++) {
      coverage[n] = total[n] == 0 ? 1 : filled[n] / total[n];
      if (total[n] == 0) continue;
      used++;
      sum += math.min(1, coverage[n] / doneAt);
    }
    progress = used == 0 ? 0 : (sum >= used - 1e-9 ? 1 : sum / used);
    final g = ++_generation;
    ui.decodeImageFromPixels(px, gw, gh, ui.PixelFormat.rgba8888, (img) {
      if (_disposed || g != _generation) {
        img.dispose();
        return;
      }
      _hint?.dispose();
      _hint = img;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void paint(Canvas canvas, Size size, {required bool export}) {
    final hint = _hint;
    if (!export && !complete && hint != null) {
      canvas.drawImageRect(
        hint,
        Offset.zero & Size(hint.width.toDouble(), hint.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.low,
      );
    }
    super.paint(canvas, size, export: export);
    if (export || complete) return;
    for (final (shape, at, room) in map.labels) {
      final n = art.shapes[shape].number;
      if (isDone(n)) continue;
      final i = at.dy.toInt() * surface.w + at.dx.toInt();
      if (surface.height[i] > 0.03) continue; // orası boyanmış
      final on = n == selected;
      final fs = (room * 1.1).clamp(16.0, 46.0);
      final tp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            fontFamily: 'Roboto', // iOS'ta yoksa sistem yazısı kullanılır
            fontSize: fs,
            height: 1,
            fontWeight: on ? FontWeight.w800 : FontWeight.w600,
            color: on ? const Color(0xFF3A1D0F) : const Color(0xFF7D7468),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    surface.removeListener(_painted);
    _hint?.dispose();
    super.dispose();
  }
}
