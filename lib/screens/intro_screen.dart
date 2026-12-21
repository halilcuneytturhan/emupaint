import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/studio_widgets.dart';

/// EMU ailesinin açılış dili (EmuAstro ve EmuEzan ile aynı sıra): önce EMU
/// harfleri, ardından boyalı yay soldan sağa çizilir, en son "PAINT" yazısı
/// belirir. Altında ince bir yükleme çubuğu dolar. Arkada ağır ağır dönen
/// renk çemberi ve boya damlaları durur.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onFinished});
  final VoidCallback onFinished;

  /// Native açılış ekranıyla aynı zemin; geçişte renk sıçraması olmaz.
  static const background = Wood.dark;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  static const _mark = AssetImage('assets/brand/mark.png');
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _started = false, _done = false;
  Timer? _safety;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    // logo yüklenemezse bile uygulama açılsın
    _safety = Timer(const Duration(seconds: 3), _finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // hareket azaltılmışsa logo sabit durur, kısa süre sonra geçilir
      _c.value = 0.999;
      _safety?.cancel();
      _safety = Timer(const Duration(milliseconds: 700), _finish);
      return;
    }
    // logo hazır olmadan başlama: ilk karede boşluk olmasın
    precacheImage(_mark, context).whenComplete(() {
      if (mounted) _c.forward();
    });
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    _safety?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _c.dispose();
    super.dispose();
  }

  double _phase(double s, double e, [Curve c = Curves.easeOutCubic]) =>
      c.transform(((_c.value - s) / (e - s)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = (size.shortestSide * 0.50).clamp(140.0, 260.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: IntroScreen.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: _StudioSkyPainter(_c, w)),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final emu = _phase(0, .32);
                  final arc = _phase(.26, .66, Curves.easeInOutCubic);
                  final word = _phase(.6, .84);
                  Widget layer(CustomClipper<Path> clip) => ClipPath(
                    clipper: clip,
                    child: const Image(image: _mark, fit: BoxFit.fill),
                  );
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        label: 'EmuPaint',
                        image: true,
                        child: SizedBox(
                          width: w,
                          height: w * 650 / 781,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Opacity(
                                opacity: emu,
                                child: Transform.scale(
                                  scale: .94 + .06 * emu,
                                  child: layer(const _MarkPart.letters()),
                                ),
                              ),
                              layer(_MarkPart.arc(arc)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: w * .1),
                      Opacity(
                        opacity: word,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1 - word)),
                          child: _PaintWord(w: w, t: word),
                        ),
                      ),
                      SizedBox(height: w * .13),
                      _bar(w * .62),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(double width) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: Container(
      width: width,
      height: 3,
      color: Colors.white.withValues(alpha: .12),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: Curves.easeOutCubic.transform(_c.value).clamp(0, 1),
        heightFactor: 1,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Wood.accent, Color(0xFFEF6A78), Color(0xFF22C7E0)],
            ),
          ),
        ),
      ),
    ),
  );
}

/// mark.png (781×650) içinden yalnız harfleri ya da yalnız yayı gösterir.
class _MarkPart extends CustomClipper<Path> {
  const _MarkPart.letters() : arc = false, t = 1;
  const _MarkPart.arc(this.t) : arc = true;
  final bool arc;
  final double t; // yayın soldan sağa açılan payı

  @override
  Path getClip(Size s) {
    final kx = s.width / 781, ky = s.height / 650;
    // yayın sağ ucu harflerin hizasına iner: orada sınır daha aşağıda
    final p = Path();
    if (arc) {
      final right = s.width * t, x = 690 * kx;
      p.addRect(Rect.fromLTRB(0, 0, math.min(right, x), 348 * ky));
      if (right > x) p.addRect(Rect.fromLTRB(x, 0, right, 422 * ky));
    } else {
      p
        ..addRect(Rect.fromLTRB(0, 348 * ky, 690 * kx, s.height))
        ..addRect(Rect.fromLTRB(690 * kx, 422 * ky, s.width, s.height));
    }
    return p;
  }

  @override
  bool shouldReclip(_MarkPart o) => o.t != t || o.arc != arc;
}

/// Geniş aralıklı "PAINT": iki yanda ince altın çizgiler; belirirken harf
/// aralığı hafifçe açılır.
class _PaintWord extends StatelessWidget {
  const _PaintWord({required this.w, required this.t});
  final double w, t;

  @override
  Widget build(BuildContext context) {
    Widget rule(bool left) => Container(
      width: w * .13 * t,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            for (final a in left ? const [0.0, 1.0] : const [1.0, 0.0])
              Wood.accent.withValues(alpha: a),
          ],
        ),
      ),
    );
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          rule(true),
          SizedBox(width: w * .045),
          for (var i = 0; i < 5; i++) ...[
            if (i > 0) SizedBox(width: w * (.05 + .025 * t)),
            Text(
              'PAINT'[i],
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: w * .1,
                height: 1,
                color: Wood.cream,
                decoration: TextDecoration.none,
              ),
            ),
          ],
          SizedBox(width: w * .045),
          rule(false),
        ],
      ),
    );
  }
}

/// Splash arka planı: parıldayan küçük boya damlaları ve logonun arkasında
/// silik, dönen bir renk çemberi (12 renk).
class _StudioSkyPainter extends CustomPainter {
  _StudioSkyPainter(this.t, this.logo) : super(repaint: t);
  final Animation<double> t;
  final double logo;

  static const _hues = [
    Color(0xFFF5D21F), Color(0xFFF3A62B), Color(0xFFEE7A30), //
    Color(0xFFE0483A), Color(0xFFC92F62), Color(0xFF9C3A9A),
    Color(0xFF6A4BB8), Color(0xFF3F5FC0), Color(0xFF1A8FC9),
    Color(0xFF1FB0A8), Color(0xFF4CAF62), Color(0xFFA5C73A),
  ];

  // sabit tohum: her açılışta aynı düzen
  static final List<(Offset, double, double, Color)> _drops = () {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 44; i++)
        (
          Offset(r.nextDouble(), r.nextDouble()),
          .8 + r.nextDouble() * 2.2,
          r.nextDouble(),
          i % 3 == 0 ? _hues[r.nextInt(12)] : Wood.cream,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    final c = size.center(Offset.zero);
    final glowIn = Curves.easeOut.transform((v / .4).clamp(0.0, 1.0));
    canvas.drawCircle(
      c,
      logo * 1.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF7A3A14).withValues(alpha: .55 * glowIn),
            const Color(0x007A3A14),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: logo * 1.5)),
    );

    final p = Paint();
    for (final (at, r, phase, color) in _drops) {
      final o = Offset(at.dx * size.width, at.dy * size.height);
      final tw =
          .35 + .65 * (.5 + .5 * math.sin((v * 3 + phase) * 2 * math.pi));
      final near = ((o - c).distance / (logo * .9)).clamp(.2, 1.0);
      p.color = color.withValues(alpha: .5 * tw * glowIn * near);
      canvas.drawCircle(o, r, p);
    }

    final wheelIn = Curves.easeOutCubic.transform((v / .5).clamp(0.0, 1.0));
    final outer = logo * .93, inner = outer * .88;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(.92 + .08 * wheelIn);
    canvas.rotate(
      -math.pi / 6 * (1 - Curves.easeOutCubic.transform(v)) + v * math.pi / 40,
    );
    final line = Paint()..style = PaintingStyle.stroke;
    void ring(double r, double w, double a) => canvas.drawCircle(
      Offset.zero,
      r,
      line
        ..strokeWidth = w
        ..color = Wood.accent.withValues(alpha: a * wheelIn),
    );
    ring(outer * 1.05, .6, .16);
    ring(outer, 1, .32);
    ring(inner, .8, .32);
    final mid = Rect.fromCircle(
      center: Offset.zero,
      radius: (inner + outer) / 2,
    );
    for (var i = 0; i < 12; i++) {
      // renkler sırayla belirir: çember boyanıyormuş gibi
      final on = ((wheelIn * 14 - i) / 2).clamp(0.0, 1.0);
      canvas.drawArc(
        mid,
        i * math.pi / 6 + .035,
        math.pi / 6 - .07,
        false,
        line
          ..strokeWidth = (outer - inner) * .5
          ..color = _hues[i].withValues(alpha: .42 * on),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StudioSkyPainter o) => o.logo != logo;
}
