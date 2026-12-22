import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../engine/brush.dart';
import '../engine/paint_surface.dart';

/// Parmağı sürükleyince ne çizilir?
enum DrawShape { free, line, rect, ellipse }

/// Bir boya yüzeyini gösterir ve dokunuşları fırça vuruşuna çevirir.
/// [zoomable] ise iki parmakla yakınlaştırma/kaydırma yapılabilir.
class SurfaceView extends StatefulWidget {
  const SurfaceView({
    super.key,
    required this.surface,
    required this.brush,
    this.zoomable = false,
    this.onStrokeStart,
    this.onStrokeEnd,
    this.onPick,
    this.steady = 0,
    this.shape = DrawShape.free,
  });

  /// Serbest değilse: sürüklerken taslak görünür, kaldırınca fırça izler.
  final DrawShape shape;

  /// Çizgi sabitleyici (0 = kapalı): fırça parmağı yumuşatarak izler.
  final double steady;

  final PaintSurface surface;
  final Brush brush;
  final bool zoomable;
  final VoidCallback? onStrokeStart;
  final VoidCallback? onStrokeEnd;

  /// Basılı tutunca o noktadaki renk fırçaya alındı.
  final VoidCallback? onPick;

  @override
  State<SurfaceView> createState() => _SurfaceViewState();
}

class _SurfaceViewState extends State<SurfaceView>
    with SingleTickerProviderStateMixin {
  Stroke? _stroke;
  int? _strokePointer;
  bool _moved = false;
  double _x = 0, _y = 0; // sabitleyicinin fırça konumu
  DateTime _strokeStartTime = DateTime.now();
  Timer? _hold;
  Offset _downPos = Offset.zero;
  (Offset, Offset)? _draft; // şeklin iki ucu, yüzey pikseli
  Offset? _pickAt; // damlalık halkasının yeri
  Color _pickColor = Colors.white;

  final Map<int, Offset> _pts = {};
  double _scale = 1;
  Offset _offset = Offset.zero;
  // iki parmak hareketinin başlangıç durumu
  double _s0 = 1, _d0 = 1;
  Offset _o0 = Offset.zero, _f0 = Offset.zero;
  bool _pinching = false;
  bool _pinchMoved = false;

  late final AnimationController _resetAnim =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 260),
      )..addListener(() {
        final t = Curves.easeOutCubic.transform(_resetAnim.value);
        setState(() {
          _scale = _animFromScale + (1 - _animFromScale) * t;
          _offset = Offset.lerp(_animFromOffset, Offset.zero, t)!;
        });
      });
  double _animFromScale = 1;
  Offset _animFromOffset = Offset.zero;

  /// Basılı tutma: vuruşu geri al ve renk damlalığı gibi rengi fırçaya al.
  void _pick(Offset local, Size size) {
    final s = widget.surface;
    if (widget.onStrokeStart != null) s.revertLast();
    _stroke = null;
    _strokePointer = null;
    _draft = null;
    final p = (local - _offset) / _scale;
    final col = Float32List(3);
    s.sample(p.dx * s.w / size.width, p.dy * s.h / size.height, col);
    widget.brush.loadPaint(col);
    widget.brush.load = 0.85;
    setState(() {
      _pickAt = local;
      _pickColor = Color.fromARGB(
        255,
        (math.exp(-col[0]) * 255).round(),
        (math.exp(-col[1]) * 255).round(),
        (math.exp(-col[2]) * 255).round(),
      );
    });
    widget.onPick?.call();
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _pickAt = null);
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    _resetAnim.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _animFromScale = _scale;
    _animFromOffset = _offset;
    _resetAnim.forward(from: 0);
  }

  (double, double, double) _map(PointerEvent e, Size size) {
    final s = widget.surface;
    final p = (e.localPosition - _offset) / _scale;
    final sx = s.w / size.width, sy = s.h / size.height;
    var r = widget.brush.size * sx;
    if (e.kind == PointerDeviceKind.stylus && e.pressureMax > e.pressureMin) {
      final pr = (e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin);
      r *= 0.35 + pr * 0.9;
    }
    return (p.dx * sx, p.dy * sy, r);
  }

  bool get _shaping =>
      widget.shape != DrawShape.free && widget.brush.tool != Tool.fill;

  /// Şeklin fırçanın izleyeceği noktaları.
  List<Offset> _outline(Offset a, Offset b) {
    switch (widget.shape) {
      case DrawShape.free:
        return const [];
      case DrawShape.line:
        return [a, b];
      case DrawShape.rect:
        return [a, Offset(b.dx, a.dy), b, Offset(a.dx, b.dy), a];
      case DrawShape.ellipse:
        final c = (a + b) / 2, r = (b - a) / 2;
        final n = math.max(24, (r.distance / 3).ceil());
        return [
          for (var i = 0; i <= n; i++)
            c +
                Offset(
                  math.cos(2 * math.pi * i / n) * r.dx,
                  math.sin(2 * math.pi * i / n) * r.dy,
                ),
        ];
    }
  }

  /// Düze ya da kareye çok yakınsa tam oturt.
  Offset _snap(Offset a, Offset b) {
    final d = b - a;
    if (widget.shape == DrawShape.line) {
      const q = math.pi / 4;
      final t = (d.direction / q).round() * q;
      return (d.direction - t).abs() < 0.06
          ? a + Offset.fromDirection(t, d.distance)
          : b;
    }
    final m = math.max(d.dx.abs(), d.dy.abs());
    return (d.dx.abs() - d.dy.abs()).abs() < m * 0.07
        ? a + Offset(m * d.dx.sign, m * d.dy.sign)
        : b;
  }

  void _endStroke() {
    if (_draft != null) setState(() => _draft = null);
    if (_stroke == null) return;
    _stroke = null;
    _strokePointer = null;
    widget.onStrokeEnd?.call();
  }

  void _clampOffset(Size size) {
    final minX = size.width * (1 - _scale), minY = size.height * (1 - _scale);
    _offset = Offset(_offset.dx.clamp(minX, 0), _offset.dy.clamp(minY, 0));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            _pts[e.pointer] = e.localPosition;
            if (_pts.length >= 2) _hold?.cancel();
            if (widget.zoomable && _pts.length == 2) {
              // ikinci parmak: kısa süre önce başlayan vuruşu iptal et, yakınlaştırmaya geç
              if (_stroke != null) {
                final young =
                    DateTime.now().difference(_strokeStartTime).inMilliseconds <
                    250;
                if (young) {
                  widget.surface.revertLast();
                  _draft = null;
                  _stroke = null;
                  _strokePointer = null;
                } else {
                  _endStroke();
                }
              }
              final p = _pts.values.toList();
              _pinching = true;
              _pinchMoved = false;
              _s0 = _scale;
              _o0 = _offset;
              _f0 = (p[0] + p[1]) / 2;
              _d0 = math.max(1, (p[0] - p[1]).distance);
              return;
            }
            if (_pts.length > 1 || _pinching) return;
            _strokePointer = e.pointer;
            _moved = false;
            _downPos = e.localPosition;
            _hold?.cancel();
            _hold = Timer(const Duration(milliseconds: 450), () {
              if (widget.onPick != null &&
                  _stroke != null &&
                  _pts.length == 1) {
                _pick(_downPos, size);
              }
            });
            _strokeStartTime = DateTime.now();
            widget.onStrokeStart?.call();
            final (x, y, r) = _map(e, size);
            _x = x;
            _y = y;
            _stroke = Stroke(widget.surface, widget.brush, x, y, r);
          },
          onPointerMove: (e) {
            _pts[e.pointer] = e.localPosition;
            if (_pinching && _pts.length >= 2) {
              final p = _pts.values.take(2).toList();
              final f = (p[0] + p[1]) / 2;
              final d = math.max(1.0, (p[0] - p[1]).distance);
              if ((f - _f0).distance > 6 || (d - _d0).abs() > 6) {
                _pinchMoved = true;
              }
              setState(() {
                _scale = (_s0 * d / _d0).clamp(1.0, 6.0);
                _offset = f - (_f0 - _o0) * (_scale / _s0);
                _clampOffset(size);
              });
              return;
            }
            if (e.pointer != _strokePointer || _stroke == null) return;
            if ((e.localPosition - _downPos).distance > 10) _hold?.cancel();
            // titreyen parmak da dokunuş sayılsın (palette pay daha geniş)
            final slop = widget.surface.kind == SurfaceKind.wood ? 7 : 3;
            if (!_moved && (e.localPosition - _downPos).distance < slop) return;
            final (x, y, r) = _map(e, size);
            if (_shaping) {
              if (!_moved && (e.localPosition - _downPos).distance < 6) return;
              _moved = true;
              final a = Offset(_x, _y);
              setState(() => _draft = (a, _snap(a, Offset(x, y))));
              return;
            }
            _stroke!.r = r;
            final k = 1 - widget.steady;
            _x += (x - _x) * k;
            _y += (y - _y) * k;
            _stroke!.moveTo(_x, _y);
            _moved = true;
          },
          onPointerUp: (e) {
            _hold?.cancel();
            _pts.remove(e.pointer);
            if (_pinching) {
              if (_pts.isEmpty) {
                _pinching = false;
                // iki parmakla dokunup kaldırmak: yakınlaştırmayı sıfırla
                if (!_pinchMoved && _scale > 1) _resetZoom();
              }
              return;
            }
            if (e.pointer != _strokePointer) return;
            if (_draft case (final a, final b)?) {
              final pts = _outline(a, b);
              final r = widget.brush.size * widget.surface.w / size.width;
              final s = Stroke(
                widget.surface,
                widget.brush,
                pts.first.dx,
                pts.first.dy,
                r,
              );
              for (final p in pts.skip(1)) {
                s.moveTo(p.dx, p.dy);
              }
            } else if (!_moved ||
                widget.surface.toolFor(widget.brush.tool) == Tool.fill) {
              _stroke?.tap();
            } else if (widget.steady > 0) {
              // geride kalan fırça parmağın kalktığı yere ulaşsın
              final (x, y, _) = _map(e, size);
              _stroke?.moveTo((_x + x) / 2, (_y + y) / 2);
              _stroke?.moveTo(x, y);
            }
            _endStroke();
          },
          onPointerCancel: (e) {
            _hold?.cancel();
            _pts.remove(e.pointer);
            if (_pts.isEmpty) _pinching = false;
            if (e.pointer == _strokePointer) _endStroke();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRect(
                child: CustomPaint(
                  size: size,
                  painter: _SurfacePainter(widget.surface, _scale, _offset),
                ),
              ),
              for (final o in [?widget.surface.guide, ?widget.surface.overlay])
                IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        size: size,
                        painter: _OverlayPainter(
                          widget.surface,
                          o,
                          _scale,
                          _offset,
                        ),
                      ),
                    ),
                  ),
                ),
              if (_draft case (final a, final b)?)
                IgnorePointer(
                  child: ClipRect(
                    child: CustomPaint(
                      painter: _DraftPainter(
                        _outline(a, b),
                        size.width / widget.surface.w,
                        _scale,
                        _offset,
                      ),
                    ),
                  ),
                ),
              if (_pickAt != null)
                Positioned(
                  left: _pickAt!.dx - 28,
                  top: _pickAt!.dy - 70,
                  child: IgnorePointer(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _pickColor,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: const [
                          BoxShadow(color: Colors.black54, blurRadius: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              if (widget.zoomable && _scale > 1.01)
                Positioned(
                  right: 8,
                  top: 8,
                  child: _ZoomBadge(scale: _scale, onTap: _resetZoom),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Şeklin taslağı: açık ve koyu zeminde de görünen ince çift çizgi.
class _DraftPainter extends CustomPainter {
  _DraftPainter(this.pts, this.unit, this.scale, this.offset);
  final List<Offset> pts;
  final double unit, scale;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addPolygon([for (final p in pts) p * unit * scale + offset], false);
    for (final (w, c) in const [(4.0, Colors.black54), (2.0, Colors.white)]) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = c,
      );
    }
  }

  @override
  bool shouldRepaint(_DraftPainter old) => true;
}

class _ZoomBadge extends StatelessWidget {
  const _ZoomBadge({required this.scale, required this.onTap});
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.zoom_out_map_rounded,
                size: 14,
                color: Colors.white,
              ),
              const SizedBox(width: 4),
              Text(
                '${(scale * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurfacePainter extends CustomPainter {
  _SurfacePainter(this.surface, this.scale, this.offset)
    : super(repaint: surface);
  final PaintSurface surface;
  final double scale;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale);
    final sx = size.width / surface.w, sy = size.height / surface.h;
    final paint = Paint()
      ..filterQuality = scale > 2 ? FilterQuality.low : FilterQuality.medium
      ..isAntiAlias = false;
    for (var t = 0; t < surface.tiles.length; t++) {
      final img = surface.tiles[t];
      if (img == null) continue;
      final r = surface.tileRect(t);
      // karolar arasında ince çizgi kalmasın diye hedefi yarım piksel taşır
      final dst = Rect.fromLTRB(
        r.left * sx,
        r.top * sy,
        r.right * sx + 0.5,
        r.bottom * sy + 0.5,
      );
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        dst,
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SurfacePainter old) =>
      old.surface != surface || old.scale != scale || old.offset != offset;
}

/// Boyanın üstündeki çizgiler; boya değişince değil, yalnız kendisi ya da
/// yakınlaştırma değişince yeniden çizilir.
class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.surface, this.overlay, this.scale, this.offset)
    : super(repaint: overlay);
  final PaintSurface surface;
  final SurfaceOverlay overlay;
  final double scale;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(
      scale * size.width / surface.w,
      scale * size.height / surface.h,
    );
    overlay.paint(
      canvas,
      Size(surface.w.toDouble(), surface.h.toDouble()),
      export: false,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.overlay != overlay || old.scale != scale || old.offset != offset;
}
