import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Çizimdeki kapalı bir bölge ve sayılarla boyamadaki renk numarası (1'den).
class ArtShape {
  const ArtShape(this.path, this.number);
  final Path path;
  final int number;
}

/// Boyama kitabındaki bir çizim. Şekiller arkadan öne sıralıdır: öndeki
/// şekil arkadakini örter. İlk şekil bütün zemini kaplar.
class LineArt {
  LineArt._(this.id, this.name, this.colors, void Function(_Pen) draw) {
    final p = _Pen();
    draw(p);
    shapes = p.shapes;
    lines = p.lines;
  }

  static const width = 600.0, height = 800.0;

  final String id, name;
  final List<Color> colors;
  late final List<ArtShape> shapes;
  late final List<Path> lines; // yalnız çizgi olan ayrıntılar

  static LineArt byId(String? id) =>
      all.firstWhere((a) => a.id == id, orElse: () => all.first);

  static const _ink = Color(0xFF2A1A12);
  static Paint _stroke(double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = _ink;

  /// Yalnız görünen çizgiler; aradan alttaki boya görünür. Öndeki her şekil,
  /// arkasında kalan çizgileri siler.
  void paintLines(Canvas canvas) {
    const page = Rect.fromLTWH(0, 0, width, height);
    final line = _stroke(3.2), clear = Paint()..blendMode = BlendMode.clear;
    canvas.save();
    canvas.clipRect(page);
    canvas.saveLayer(page, Paint());
    for (final s in shapes.skip(1)) {
      canvas.drawPath(s.path, clear);
      canvas.drawPath(s.path, line);
    }
    for (final l in lines) {
      canvas.drawPath(l, line);
    }
    canvas.restore();
    canvas.restore();
  }

  /// Küçük önizleme: boş (yalnız çizgi) ya da renkli.
  void paintPreview(Canvas canvas, Size size, {required bool colored}) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / width, size.height / height);
    final line = _stroke(4);
    for (final s in shapes) {
      canvas.drawPath(
        s.path,
        Paint()
          ..color = colored ? colors[s.number - 1] : const Color(0xFFF7F2E7),
      );
      canvas.drawPath(s.path, line);
    }
    for (final l in lines) {
      canvas.drawPath(l, line);
    }
    canvas.restore();
  }

  static final List<LineArt> all = [
    LineArt._('kelebek', 'Kelebek', const [
      Color(0xFFBFE0EE),
      Color(0xFFE8792B),
      Color(0xFFF6CB45),
      Color(0xFFB3324A),
      Color(0xFF4A2B20),
      Color(0xFF7FA650),
      Color(0xFFF2A3B8),
    ], _butterfly),
    LineArt._('balik', 'Balık', const [
      Color(0xFF7CC4DB),
      Color(0xFFEBCF97),
      Color(0xFFF08A2C),
      Color(0xFFFAF5E8),
      Color(0xFFD9482F),
      Color(0xFF3F8F62),
      Color(0xFF2A2730),
      Color(0xFFB9E3EC),
    ], _fish),
    LineArt._('balon', 'Uçan Balon', const [
      Color(0xFFA9D6EA),
      Color(0xFFF8F6EE),
      Color(0xFFF7CF4D),
      Color(0xFFD63C34),
      Color(0xFFF08F3C),
      Color(0xFF8DB65C),
      Color(0xFF4F8450),
      Color(0xFF8B5A33),
    ], _balloon),
    LineArt._('kedi', 'Kedi', const [
      Color(0xFFCFE0D2),
      Color(0xFFE9A15A),
      Color(0xFFB96A30),
      Color(0xFFFBEFDC),
      Color(0xFFF1A2A6),
      Color(0xFF7BA84F),
      Color(0xFF2B2228),
      Color(0xFF4D79B4),
      Color(0xFFC9524A),
    ], _cat),
    LineArt._('cicekler', 'Vazoda Çiçekler', const [
      Color(0xFFF3E1BE),
      Color(0xFFA0673B),
      Color(0xFF3E78AE),
      Color(0xFFF7F4EA),
      Color(0xFF5F9750),
      Color(0xFFE2577C),
      Color(0xFFF5C63C),
      Color(0xFF8E6BC0),
    ], _flowers),
    LineArt._('ev', 'Köy Evi', const [
      Color(0xFFB5DCEB),
      Color(0xFFF8D155),
      Color(0xFF93A7BE),
      Color(0xFFF9F6EE),
      Color(0xFF9CC05F),
      Color(0xFF5B8E4A),
      Color(0xFFC94E3B),
      Color(0xFF8A5A36),
      Color(0xFFE9CF9F),
    ], _house),
    LineArt._('baykus', 'Baykuş', const [
      Color(0xFF2F4678),
      Color(0xFFF8E6A0),
      Color(0xFF6E4527),
      Color(0xFFB07A48),
      Color(0xFFF1DDB6),
      Color(0xFFF2A33A),
      Color(0xFF241F2A),
      Color(0xFF64985A),
    ], _owl),
    LineArt._('yelkenli', 'Yelkenli', const [
      Color(0xFFF9D9A6),
      Color(0xFFF0853F),
      Color(0xFF74BBD3),
      Color(0xFF3F8DB8),
      Color(0xFF255F94),
      Color(0xFFFBF7EC),
      Color(0xFFCF3F38),
      Color(0xFF7C4D2C),
    ], _sailboat),
  ];
}

/// Çizim yardımcıları (600×800 sayfa).
class _Pen {
  final shapes = <ArtShape>[];
  final lines = <Path>[];

  void add(int n, Path p) => shapes.add(ArtShape(p, n));

  void page(int n) =>
      add(n, Path()..addRect(const Rect.fromLTWH(0, 0, 600, 800)));

  void oval(
    int n,
    double x,
    double y,
    double rx,
    double ry, [
    double rot = 0,
  ]) => add(n, ovalPath(x, y, rx, ry, rot));

  void dot(int n, double x, double y, double r) => oval(n, x, y, r, r);

  /// Şekli ve dikey eksene göre aynadaki eşini ekler.
  void both(int n, Path p, [double axis = 300]) {
    add(n, p);
    add(n, flip(p, axis));
  }

  void line(List<double> pts) => lines.add(open(pts));

  static Path flip(Path p, [double axis = 300]) =>
      _affine(p, -1, 0, 0, 1, 2 * axis, 0);

  static Path _affine(
    Path p,
    double a,
    double b,
    double c,
    double d,
    double tx,
    double ty,
  ) => p.transform(
    Float64List.fromList([a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1]),
  );

  /// (cx,cy) çevresinde küçültüp büyütür.
  static Path scale(Path p, double cx, double cy, double s) =>
      _affine(p, s, 0, 0, s, cx * (1 - s), cy * (1 - s));

  static Path ovalPath(
    double x,
    double y,
    double rx,
    double ry, [
    double rot = 0,
  ]) {
    final p = Path()
      ..addOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      );
    final c = math.cos(rot), s = math.sin(rot);
    return _affine(p, c, s, -s, c, x, y);
  }

  static Path poly(List<double> v) {
    final p = Path()..moveTo(v[0], v[1]);
    for (var i = 2; i < v.length; i += 2) {
      p.lineTo(v[i], v[i + 1]);
    }
    return p..close();
  }

  /// Noktalardan geçen yumuşak kapalı eğri (Catmull-Rom).
  static Path smooth(List<double> v) => _curve(v, true);
  static Path open(List<double> v) => _curve(v, false);

  static Path _curve(List<double> v, bool closed) {
    final n = v.length ~/ 2;
    Offset at(int i) {
      final k = closed ? (i + n) % n : i.clamp(0, n - 1);
      return Offset(v[k * 2], v[k * 2 + 1]);
    }

    final p = Path()..moveTo(v[0], v[1]);
    for (var i = 0; i < (closed ? n : n - 1); i++) {
      final a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
      final c1 = b + (c - a) / 6, c2 = c - (d - b) / 6;
      p.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, c.dx, c.dy);
    }
    if (closed) p.close();
    return p;
  }

  /// Üst kenarı eğri, sayfanın altına kadar inen zemin (tepe, deniz).
  void ground(int n, List<double> top) {
    final p = _curve(top, false)
      ..lineTo(620, 820)
      ..lineTo(-20, 820)
      ..close();
    add(n, p);
  }

  static Path cut(Path a, Path b) =>
      Path.combine(PathOperation.intersect, a, b);

  /// Taç yapraklı çiçek.
  void flower(
    int petal,
    int center,
    double x,
    double y,
    double r, {
    int n = 6,
    double wide = 0.34,
    double spin = 0,
  }) {
    for (var i = 0; i < n; i++) {
      final a = spin + i * 2 * math.pi / n;
      oval(
        petal,
        x + math.cos(a) * r * 0.62,
        y + math.sin(a) * r * 0.62,
        r * 0.44,
        r * wide,
        a,
      );
    }
    dot(center, x, y, r * 0.32);
  }

  /// Sivri uçlu yaprak: (x,y)'den [a] yönüne.
  void leaf(
    int n,
    double x,
    double y,
    double len,
    double a, [
    double w = 0.28,
  ]) {
    Offset o(double u, double v) => Offset(
      x + math.cos(a) * u * len - math.sin(a) * v * len,
      y + math.sin(a) * u * len + math.cos(a) * v * len,
    );
    final p1 = o(0.35, -w), p2 = o(0.8, -w * 0.8), e = o(1, 0);
    final p3 = o(0.8, w * 0.8), p4 = o(0.35, w);
    add(
      n,
      Path()
        ..moveTo(x, y)
        ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, e.dx, e.dy)
        ..cubicTo(p3.dx, p3.dy, p4.dx, p4.dy, x, y)
        ..close(),
    );
  }

  /// Verilen eğri boyunca kalın bant (sap, dal).
  void band(int n, List<double> pts, double w0, double w1) {
    final m = open(pts).computeMetrics().first;
    final l = <Offset>[], r = <Offset>[];
    const k = 14;
    for (var i = 0; i <= k; i++) {
      final t = m.getTangentForOffset(m.length * i / k)!;
      final nrm = Offset(-t.vector.dy, t.vector.dx) * (w0 + (w1 - w0) * i / k);
      l.add(t.position + nrm);
      r.add(t.position - nrm);
    }
    add(n, Path()..addPolygon([...l, ...r.reversed], true));
  }

  void cloud(int n, double x, double y, double s) => add(
    n,
    smooth([
      for (final (a, b) in const [
        (-70.0, 18.0), (-78.0, -4.0), (-52.0, -20.0), (-34.0, -44.0), //
        (4.0, -46.0), (26.0, -26.0), (54.0, -30.0), (76.0, -6.0),
        (66.0, 18.0), (0.0, 24.0),
      ]) ...[x + a * s, y + b * s],
    ]),
  );
}

void _butterfly(_Pen p) {
  p.page(1);
  p.ground(6, [-20, 690, 120, 655, 300, 690, 460, 660, 620, 700]);
  for (final (x, y, r, n) in const [
    (95.0, 640.0, 62.0, 7),
    (505.0, 650.0, 58.0, 7),
    (300.0, 720.0, 52.0, 3),
  ]) {
    if (y < 700) {
      p.band(6, [x, y, x + 6, y + 80, x - 4, 800], 6, 7);
      p.leaf(6, x, y + 130, 70, -0.6);
    }
    p.flower(n, n == 3 ? 4 : 3, x, y, r);
  }
  final up = _Pen.smooth([
    306,
    350,
    335,
    235,
    420,
    125,
    520,
    95,
    572,
    160,
    560,
    275,
    480,
    370,
    370,
    400, //
  ]);
  final low = _Pen.smooth([
    306,
    390,
    390,
    395,
    480,
    420,
    522,
    500,
    490,
    585,
    420,
    600,
    350,
    540,
    312,
    460, //
  ]);
  p.both(2, low);
  p.both(3, _Pen.scale(low, 405, 482, 0.68));
  p.both(4, _Pen.ovalPath(438, 520, 28, 34, -0.5));
  p.both(2, up);
  p.both(3, _Pen.scale(up, 445, 245, 0.72));
  p.both(4, _Pen.smooth([360, 330, 385, 250, 440, 230, 452, 280, 415, 335]));
  p.both(7, _Pen.ovalPath(492, 190, 34, 26, -0.7));
  p.both(4, _Pen.ovalPath(500, 270, 17, 17));
  p.oval(5, 300, 400, 17, 108);
  p.dot(5, 300, 280, 25);
  p.line([293, 258, 278, 200, 240, 165, 222, 178]);
  p.line([307, 258, 322, 200, 360, 165, 378, 178]);
  for (var y = 350.0; y < 480; y += 30) {
    p.line([285, y, 300, y + 7, 315, y]);
  }
}

void _fish(_Pen p) {
  p.page(1);
  p.ground(2, [-20, 690, 130, 665, 300, 700, 470, 670, 620, 695]);
  for (final (x, h, s) in const [
    (60.0, 300.0, 1.0), (115.0, 210.0, -1.0), (545.0, 330.0, -1.0), //
    (490.0, 200.0, 1.0),
  ]) {
    p.band(
      6,
      [
        x,
        720,
        x + 24 * s,
        720 - h * .35,
        x - 18 * s,
        720 - h * .7,
        x + 14 * s,
        720 - h,
      ],
      17,
      5,
    );
  }
  // kuyruk ve yüzgeçler
  p.add(
    5,
    _Pen.smooth([440, 375, 520, 290, 575, 280, 552, 375, 578, 475, 520, 460]),
  );
  p.add(5, _Pen.smooth([210, 270, 270, 185, 370, 175, 420, 235, 395, 300]));
  p.add(5, _Pen.smooth([260, 470, 290, 555, 360, 560, 375, 480]));
  final body = _Pen.smooth([
    62,
    385,
    120,
    300,
    230,
    245,
    350,
    270,
    465,
    360,
    465,
    390,
    350,
    480,
    230,
    505,
    120,
    465, //
  ]);
  p.add(3, body);
  for (final (x0, x1) in const [(205.0, 262.0), (350.0, 400.0)]) {
    p.add(
      4,
      _Pen.cut(
        body,
        Path()
          ..moveTo(x0, 200)
          ..quadraticBezierTo(x0 + 45, 375, x0, 560)
          ..lineTo(x1, 560)
          ..quadraticBezierTo(x1 + 45, 375, x1, 200)
          ..close(),
      ),
    );
  }
  p.add(5, _Pen.smooth([285, 385, 330, 350, 372, 370, 360, 420, 315, 430]));
  p.dot(4, 142, 355, 29);
  p.dot(7, 136, 357, 14);
  p.line([72, 408, 100, 425, 128, 418]);
  for (final (x, y, r) in const [
    (70.0, 260.0, 24.0), (110.0, 180.0, 34.0), (60.0, 105.0, 20.0), //
    (300.0, 80.0, 28.0), (480.0, 120.0, 38.0), (400.0, 60.0, 18.0),
  ]) {
    p.dot(8, x, y, r);
  }
  // denizyıldızı
  p.add(
    5,
    _Pen.smooth([
      for (var i = 0; i < 10; i++) ...[
        300 + math.cos(i * math.pi / 5 - math.pi / 2) * (i.isEven ? 58 : 26),
        725 + math.sin(i * math.pi / 5 - math.pi / 2) * (i.isEven ? 58 : 26),
      ],
    ]),
  );
}

void _balloon(_Pen p) {
  p.page(1);
  p.dot(3, 500, 110, 55);
  p.cloud(2, 100, 150, 1.05);
  p.cloud(2, 510, 330, 0.95);
  p.cloud(2, 80, 450, 0.8);
  p.ground(6, [-20, 640, 110, 590, 260, 640, 420, 600, 620, 650]);
  p.ground(7, [-20, 730, 150, 680, 330, 735, 480, 690, 620, 720]);
  final env = _Pen.smooth([
    300, 80, 415, 115, 475, 215, 455, 330, 375, 440, 340, 485, 300, 490, //
    260, 485, 225, 440, 145, 330, 125, 215, 185, 115,
  ]);
  p.add(4, env);
  p.add(3, _Pen.cut(env, _Pen.ovalPath(300, 285, 122, 215)));
  p.add(5, _Pen.cut(env, _Pen.ovalPath(300, 285, 70, 212)));
  p.add(2, _Pen.cut(env, _Pen.ovalPath(300, 285, 26, 209)));
  p.add(8, _Pen.poly([258, 470, 342, 470, 334, 502, 266, 502]));
  p.add(8, _Pen.smooth([258, 570, 342, 570, 338, 625, 300, 634, 262, 625]));
  p.add(
    3,
    Path()..addRRect(
      RRect.fromLTRBR(250, 556, 350, 578, const Radius.circular(10)),
    ),
  );
  p.line([268, 502, 262, 556]);
  p.line([332, 502, 338, 556]);
  p.line([300, 502, 300, 556]);
  for (final (x, y) in const [(180.0, 560.0), (215.0, 535.0), (440.0, 500.0)]) {
    p.line([x - 16, y - 6, x - 7, y - 12, x, y, x + 7, y - 12, x + 16, y - 6]);
  }
}

void _cat(_Pen p) {
  p.page(1);
  p.ground(9, [-20, 640, 300, 640, 620, 640]);
  p.oval(8, 300, 715, 270, 62);
  p.oval(4, 300, 715, 225, 42);
  // kuyruk
  p.band(2, [420, 690, 520, 660, 530, 560, 480, 500, 500, 440], 26, 17);
  p.add(3, _Pen.smooth([484, 470, 480, 430, 502, 408, 522, 432, 517, 472]));
  p.add(
    2,
    _Pen.smooth([
      300, 380, 395, 440, 440, 560, 445, 680, 390, 722, 300, 728, //
      210, 722, 155, 680, 160, 560, 205, 440,
    ]),
  );
  p.add(
    4,
    _Pen.smooth([300, 430, 355, 480, 365, 590, 300, 640, 235, 590, 245, 480]),
  );
  p.both(4, _Pen.ovalPath(350, 708, 46, 26));
  p.both(3, _Pen.smooth([442, 590, 400, 588, 380, 602, 402, 614, 445, 616]));
  // kulaklar ve baş
  p.both(2, _Pen.smooth([330, 190, 385, 110, 440, 78, 452, 150, 445, 250]));
  p.both(5, _Pen.smooth([372, 180, 400, 132, 428, 112, 432, 160, 425, 215]));
  p.add(
    2,
    _Pen.smooth([
      300, 165, 395, 185, 452, 260, 445, 345, 385, 405, 300, 420, //
      215, 405, 155, 345, 148, 260, 205, 185,
    ]),
  );
  p.add(
    3,
    _Pen.smooth([300, 168, 318, 172, 312, 225, 300, 240, 288, 225, 282, 172]),
  );
  p.both(3, _Pen.smooth([345, 173, 368, 180, 360, 222, 346, 230, 340, 205]));
  p.both(6, _Pen.ovalPath(368, 285, 34, 31));
  p.both(7, _Pen.ovalPath(366, 285, 12, 25));
  p.both(4, _Pen.ovalPath(330, 352, 36, 29));
  p.add(5, _Pen.smooth([278, 318, 300, 312, 322, 318, 300, 342]));
  p.add(
    8,
    _Pen.smooth([222, 408, 300, 426, 378, 408, 384, 432, 300, 452, 216, 432]),
  );
  p.dot(6, 300, 455, 19);
  for (final s in const [1.0, -1.0]) {
    p.line([300 + 62 * s, 345, 300 + 130 * s, 335, 300 + 190 * s, 340]);
    p.line([300 + 62 * s, 358, 300 + 130 * s, 362, 300 + 185 * s, 378]);
  }
}

void _flowers(_Pen p) {
  p.page(1);
  p.ground(2, [-20, 650, 300, 650, 620, 650]);
  p.band(5, [300, 480, 296, 330, 300, 190], 7, 6);
  p.band(5, [280, 480, 220, 380, 160, 290], 7, 6);
  p.band(5, [320, 480, 385, 380, 445, 280], 7, 6);
  p.band(5, [270, 490, 190, 450, 110, 450], 6, 5);
  p.band(5, [330, 490, 410, 450, 490, 450], 6, 5);
  p.leaf(5, 296, 340, 95, -0.7);
  p.leaf(5, 296, 370, 95, -2.4);
  p.leaf(5, 235, 440, 100, 2.6);
  p.leaf(5, 365, 440, 100, 0.5);
  p.flower(8, 7, 105, 450, 62, n: 5, wide: .4);
  p.flower(8, 7, 495, 450, 62, n: 5, wide: .4, spin: .6);
  p.flower(4, 7, 160, 270, 100, n: 9, wide: .24);
  p.flower(4, 7, 445, 260, 100, n: 9, wide: .24, spin: .2);
  p.flower(6, 7, 300, 160, 118, n: 8, wide: .32);
  final vase = _Pen.smooth([
    240, 478, 300, 484, 360, 478, 352, 520, 402, 585, 398, 670, 350, 725, //
    300, 730, 250, 725, 202, 670, 198, 585, 248, 520,
  ]);
  p.add(3, vase);
  p.add(
    4,
    _Pen.cut(vase, Path()..addRect(const Rect.fromLTRB(150, 590, 450, 655))),
  );
  for (var x = 225.0; x < 400; x += 50) {
    p.add(3, _Pen.poly([x, 600, x + 17, 622, x, 645, x - 17, 622]));
  }
  p.add(
    4,
    Path()..addRRect(
      RRect.fromLTRBR(232, 468, 368, 494, const Radius.circular(12)),
    ),
  );
}

void _house(_Pen p) {
  p.page(1);
  p.dot(2, 110, 120, 58);
  p.add(3, _Pen.poly([-20, 470, 130, 230, 260, 430, 300, 480, -20, 520]));
  p.add(3, _Pen.poly([190, 480, 400, 180, 620, 460, 620, 520]));
  p.add(
    4,
    _Pen.poly([130, 230, 171, 293, 148, 283, 128, 306, 108, 280, 92, 291]),
  );
  p.add(
    4,
    _Pen.poly([400, 180, 462, 259, 430, 250, 405, 282, 375, 250, 344, 260]),
  );
  p.cloud(4, 280, 120, 0.9);
  p.cloud(4, 520, 95, 0.75);
  p.ground(5, [-20, 460, 140, 420, 320, 460, 480, 425, 620, 455]);
  p.ground(6, [-20, 610, 160, 570, 340, 600, 500, 570, 620, 590]);
  // ağaç
  p.band(8, [500, 610, 503, 540, 500, 460], 17, 11);
  p.add(
    6,
    _Pen.smooth([
      430,
      470,
      408,
      425,
      430,
      375,
      470,
      340,
      520,
      338,
      565,
      372,
      588,
      425,
      565,
      475,
      500,
      490, //
    ]),
  );
  p.dot(7, 465, 420, 14);
  p.dot(7, 515, 385, 14);
  p.dot(7, 535, 445, 14);
  // yol
  p.add(
    9,
    _Pen.smooth([222, 640, 268, 640, 300, 710, 400, 830, 180, 830, 205, 720]),
  );
  // ev
  p.add(7, _Pen.poly([315, 330, 355, 330, 355, 430, 315, 430]));
  p.add(4, _Pen.poly([110, 440, 380, 440, 380, 645, 110, 645]));
  p.add(7, _Pen.poly([78, 455, 160, 325, 330, 325, 412, 455]));
  p.add(
    8,
    Path()..addRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTRB(212, 520, 278, 645),
        topLeft: const Radius.circular(33),
        topRight: const Radius.circular(33),
      ),
    ),
  );
  for (final x in const [135.0, 303.0]) {
    p.add(9, Path()..addRect(Rect.fromLTWH(x - 6, 506, 64, 70)));
    p.add(1, Path()..addRect(Rect.fromLTWH(x + 3, 515, 46, 52)));
    p.line([x + 26, 515, x + 26, 567]);
    p.line([x + 3, 541, x + 49, 541]);
  }
  p.dot(2, 264, 590, 6);
  p.dot(9, 245, 392, 25);
  for (final (x, y, n) in const [
    (70.0, 700.0, 7),
    (130.0, 750.0, 2),
    (460.0, 690.0, 2),
    (535.0, 740.0, 7),
  ]) {
    p.flower(n, n == 2 ? 7 : 2, x, y, 32, n: 5, wide: .4);
  }
}

void _owl(_Pen p) {
  p.page(1);
  p.dot(2, 470, 140, 92);
  for (final (x, y, r) in const [
    (90.0, 110.0, 30.0), (210.0, 70.0, 20.0), (70.0, 290.0, 22.0), //
    (540.0, 330.0, 26.0), (320.0, 70.0, 15.0), (535.0, 480.0, 18.0),
  ]) {
    p.add(
      2,
      _Pen.poly([
        for (var i = 0; i < 10; i++) ...[
          x +
              math.cos(i * math.pi / 5 - math.pi / 2) *
                  (i.isEven ? r : r * .45),
          y +
              math.sin(i * math.pi / 5 - math.pi / 2) *
                  (i.isEven ? r : r * .45),
        ],
      ]),
    );
  }
  p.both(4, _Pen.smooth([330, 235, 385, 185, 430, 150, 435, 215, 420, 290]));
  p.add(
    4,
    _Pen.smooth([
      300, 205, 400, 235, 445, 330, 450, 480, 410, 610, 300, 660, //
      190, 610, 150, 480, 155, 330, 200, 235,
    ]),
  );
  final belly = _Pen.smooth([
    300,
    400,
    375,
    430,
    390,
    520,
    360,
    605,
    300,
    632,
    240,
    605,
    210,
    520,
    225,
    430, //
  ]);
  p.add(5, belly);
  for (final (y, xs) in const [
    (470.0, [260.0, 300.0, 340.0]),
    (520.0, [240.0, 280.0, 320.0, 360.0]),
    (570.0, [260.0, 300.0, 340.0]),
  ]) {
    for (final x in xs) {
      p.line([x - 16, y, x, y + 20, x + 16, y]);
    }
  }
  p.both(
    3,
    _Pen.smooth([
      410,
      370,
      455,
      400,
      480,
      490,
      455,
      590,
      410,
      625,
      395,
      540,
      402,
      450,
    ]),
  );
  p.both(5, _Pen.ovalPath(355, 318, 68, 68));
  p.both(6, _Pen.ovalPath(352, 318, 46, 46));
  p.both(7, _Pen.ovalPath(350, 318, 25, 25));
  p.both(2, _Pen.ovalPath(358, 308, 8, 8));
  p.add(6, _Pen.smooth([300, 338, 322, 362, 300, 405, 278, 362]));
  // dal
  p.band(3, [-20, 690, 150, 655, 320, 672, 480, 650, 640, 680], 27, 22);
  for (final x in const [245.0, 355.0]) {
    for (final d in const [-22.0, 0.0, 22.0]) {
      p.oval(6, x + d, 645, 11, 23);
    }
  }
  p.leaf(8, 90, 690, 110, 1.0);
  p.leaf(8, 100, 640, 100, -1.1);
  p.leaf(8, 520, 675, 110, 1.9);
  p.leaf(8, 530, 635, 95, -0.9);
  p.leaf(8, 300, 700, 90, 1.4);
}

void _sailboat(_Pen p) {
  p.page(1);
  p.dot(2, 455, 190, 72);
  p.cloud(6, 120, 120, 1.0);
  p.cloud(6, 500, 330, 0.7);
  // ada
  p.add(
    8,
    _Pen.smooth([-30, 520, 20, 430, 90, 410, 150, 470, 190, 520, 80, 560]),
  );
  p.ground(3, [-20, 490, 100, 505, 220, 485, 340, 505, 460, 488, 620, 502]);
  // direk, yelkenler, bayrak
  p.add(8, _Pen.poly([293, 120, 305, 120, 305, 600, 293, 600]));
  p.add(7, _Pen.poly([305, 115, 372, 138, 305, 162]));
  final main = Path()
    ..moveTo(312, 175)
    ..quadraticBezierTo(470, 330, 490, 540)
    ..quadraticBezierTo(400, 556, 312, 545)
    ..close();
  p.add(6, main);
  p.add(
    7,
    _Pen.cut(main, Path()..addRect(const Rect.fromLTRB(300, 345, 520, 415))),
  );
  p.add(
    6,
    Path()
      ..moveTo(286, 200)
      ..quadraticBezierTo(170, 360, 130, 530)
      ..quadraticBezierTo(210, 552, 286, 543)
      ..close(),
  );
  final hull = Path()
    ..moveTo(105, 575)
    ..quadraticBezierTo(300, 605, 520, 565)
    ..quadraticBezierTo(480, 680, 420, 710)
    ..lineTo(200, 710)
    ..quadraticBezierTo(135, 660, 105, 575)
    ..close();
  p.add(8, hull);
  p.add(
    6,
    _Pen.cut(
      hull,
      Path()
        ..moveTo(80, 612)
        ..quadraticBezierTo(300, 642, 540, 602)
        ..lineTo(540, 634)
        ..quadraticBezierTo(300, 674, 80, 644)
        ..close(),
    ),
  );
  p.ground(4, [
    -20, 670, 40, 650, 100, 675, 160, 652, 220, 678, 280, 655, 340, 680, //
    400, 655, 460, 678, 520, 652, 580, 676, 620, 660,
  ]);
  p.ground(5, [
    -20, 735, 40, 755, 100, 730, 160, 756, 220, 732, 280, 758, 340, 734, //
    400, 758, 460, 732, 520, 756, 580, 730, 620, 745,
  ]);
  for (final (x, y) in const [(230.0, 210.0), (190.0, 250.0), (545.0, 80.0)]) {
    p.line([
      x - 22,
      y - 8,
      x - 10,
      y - 16,
      x,
      y,
      x + 10,
      y - 16,
      x + 22,
      y - 8,
    ]);
  }
}
