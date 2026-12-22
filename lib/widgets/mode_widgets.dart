import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/art_mode.dart';
import '../data/line_art.dart';
import '../data/palettes.dart';
import 'studio_widgets.dart';
import '../data/lang.dart';

/// Galerinin üstündeki mod kartı.
class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.kind,
    required this.title,
    required this.text,
    required this.onTap,
  });
  final ModeKind kind;
  final String title, text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $text',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: const Color(0xFF3A1D0F),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Wood.accent.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: CustomPaint(painter: _ModeArtPainter(kind)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBFA98C),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mod kartının küçük resmi.
class _ModeArtPainter extends CustomPainter {
  const _ModeArtPainter(this.kind);
  final ModeKind kind;

  @override
  void paint(Canvas canvas, Size s) {
    final page = Offset.zero & s;
    canvas.save();
    canvas.clipRect(page);
    canvas.drawRect(page, Paint()..color = const Color(0xFFF4EDDF));
    switch (kind) {
      case ModeKind.free:
        _strokes(canvas, s);
      case ModeKind.coloring:
        _picture(canvas, s, 'kelebek', colored: false);
        // yarısı boyanmış
        canvas.clipRect(Rect.fromLTWH(0, 0, s.width / 2, s.height));
        _picture(canvas, s, 'kelebek', colored: true);
      case ModeKind.numbers:
        _picture(canvas, s, 'balon', colored: true);
        _badges(canvas, s);
      case ModeKind.steps:
        _steps(canvas, s);
      case ModeKind.scratch:
        _scratch(canvas, s);
      case ModeKind.mandala:
        _mandala(canvas, s);
    }
    canvas.restore();
  }

  /// Çizimin üst bölümü, kartı dolduracak kadar büyük.
  void _picture(Canvas c, Size s, String id, {required bool colored}) {
    final h = s.width * LineArt.height / LineArt.width;
    c.save();
    c.translate(0, -math.min(h * .07, math.max(0.0, h - s.height)));
    LineArt.byId(id).paintPreview(c, Size(s.width, h), colored: colored);
    c.restore();
  }

  /// Üç aşamada aynı penguen: biçim, ayrıntı, bitmiş hali.
  void _steps(Canvas c, Size s) {
    final art = LineArt.byId('penguen');
    final w = s.width / 3, h = w * LineArt.height / LineArt.width;
    for (var i = 0; i < 3; i++) {
      c.save();
      c.translate(w * i, (s.height - h) / 2);
      if (i == 2) {
        art.paintPreview(c, Size(w, h), colored: true);
      } else {
        c.scale(w / LineArt.width);
        art.paintStep(c, i == 0 ? 1 : 3, weight: 3.5);
      }
      c.restore();
    }
  }

  void _scratch(Canvas c, Size s) {
    final page = Offset.zero & s;
    c.drawRect(page, Paint()..color = const Color(0xFF161418));
    final o = s.center(Offset.zero);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s.height * .035
      ..shader = LinearGradient(colors: ScratchTheme.all.first.colors)
          .createShader(page);
    // havai fişek
    for (final (dx, dy, r, n) in const [
      (-.2, -.02, .4, 14), (.24, -.12, .28, 12), (.3, .3, .16, 9), //
    ]) {
      final m = o + Offset(dx * s.width, dy * s.height);
      for (var i = 0; i < n; i++) {
        final d = Offset.fromDirection(2 * math.pi * i / n) * s.height * r;
        c.drawLine(m + d * .35, m + d * (i.isEven ? 1 : .75), p);
      }
    }
  }

  void _strokes(Canvas c, Size s) {
    const cols = [Color(0xFF1A8FC9), Color(0xFFF5C22F), Color(0xFFD7403A)];
    for (var i = 0; i < 3; i++) {
      final y = s.height * (.27 + i * .24);
      final p = Path()
        ..moveTo(s.width * .14, y)
        ..cubicTo(
          s.width * .38,
          y - s.height * .2,
          s.width * .6,
          y + s.height * .2,
          s.width * (.86 - i * .07),
          y - s.height * .03,
        );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final w = s.height * .15;
      c.drawPath(
        p.shift(const Offset(1.5, 2)),
        paint
          ..strokeWidth = w
          ..color = Colors.black26,
      );
      c.drawPath(p, paint..color = cols[i]);
      for (final d in const [-.28, .05, .3]) {
        c.drawPath(
          p.shift(Offset(0, w * d)),
          paint
            ..strokeWidth = w * .07
            ..color = Colors.white.withValues(alpha: .35),
        );
      }
    }
  }

  void _badges(Canvas c, Size s) {
    for (final (n, x, y) in const [
      (1, .14, .62),
      (4, .30, .34),
      (3, .85, .22),
    ]) {
      final o = Offset(s.width * x, s.height * y);
      c.drawCircle(o, 10, Paint()..color = const Color(0xFFFDF8EC));
      final tp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: const TextStyle(
            fontFamily: 'Roboto', // iOS'ta yoksa sistem yazısı kullanılır
            color: Color(0xFF3A1D0F),
            fontSize: 12,
            height: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    }
  }

  void _mandala(Canvas c, Size s) {
    c.translate(s.width / 2, s.height / 2);
    final r = s.shortestSide * .47;
    void petals(
      int n,
      double at,
      double rx,
      double ry,
      Color col, [
      double o = 0,
    ]) {
      for (var i = 0; i < n; i++) {
        c.save();
        c.rotate(2 * math.pi * i / n + o);
        c.drawOval(
          Rect.fromCenter(
            center: Offset(r * at, 0),
            width: r * rx,
            height: r * ry,
          ),
          Paint()..color = col,
        );
        c.restore();
      }
    }

    petals(12, .82, .32, .2, const Color(0xFF1E3F9E));
    petals(12, .62, .5, .2, const Color(0xFF1FA3B8), math.pi / 12);
    petals(8, .42, .56, .26, const Color(0xFFD7403A));
    petals(8, .3, .3, .13, const Color(0xFFF5C22F));
    c.drawCircle(
      Offset.zero,
      r * .16,
      Paint()..color = const Color(0xFF6A3AA0),
    );
    petals(12, .96, .06, .06, const Color(0xFFF08A2C), math.pi / 12);
  }

  @override
  bool shouldRepaint(_ModeArtPainter o) => o.kind != kind;
}

/// Sayılarla boyamada renk düğmesi: numara, ilerleme halkası, bitince tik.
class NumberSwatch extends StatelessWidget {
  const NumberSwatch({
    super.key,
    required this.number,
    required this.color,
    required this.progress,
    required this.done,
    required this.selected,
    required this.onTap,
  });
  final int number;
  final Color color;
  final double progress; // 0..1
  final bool done, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = color.computeLuminance() > 0.4
        ? const Color(0xFF2A1A12)
        : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${'{} numaralı renk'.trWith(number)}, '
          '${done ? 'tamamlandı'.tr : 'yüzde {}'.trWith((progress * 100).round())}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.square(
                dimension: 42,
                child: CircularProgressIndicator(
                  value: done ? 1 : progress,
                  strokeWidth: 3,
                  color: selected ? Wood.accent : Wood.cream,
                  backgroundColor: selected
                      ? Wood.accent.withValues(alpha: 0.35)
                      : Colors.white12,
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: selected ? 34 : 30,
                height: selected ? 34 : 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                child: done
                    ? Icon(Icons.check_rounded, size: 20, color: ink)
                    : Text(
                        '$number',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
