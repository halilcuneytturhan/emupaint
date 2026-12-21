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

  /// Adım adım çizim sırası: büyük biçimlerden ayrıntılara. Her şeklin
  /// hangi adımda çizildiğini verir (zemin için -1).
  late final List<int> stepOf = () {
    double area(ArtShape s) {
      final b = s.path.getBounds().intersect(
        const Rect.fromLTWH(0, 0, width, height),
      );
      return b.width * b.height;
    }

    final order = [for (var i = 1; i < shapes.length; i++) i]
      ..sort((a, b) {
        final d = area(shapes[b]).compareTo(area(shapes[a]));
        return d != 0 ? d : a.compareTo(b);
      });
    final per = (order.length / 7).ceil();
    final out = List.filled(shapes.length, -1);
    var step = 0, n = 0;
    for (var k = 0; k < order.length; k++) {
      // eş boydaki şekiller (kanatlar, gözler) aynı adımda kalsın
      final same =
          k > 0 &&
          (area(shapes[order[k]]) - area(shapes[order[k - 1]])).abs() <
              area(shapes[order[k]]) * 0.02;
      if (n >= per && !same) {
        step++;
        n = 0;
      }
      out[order[k]] = step;
      n++;
    }
    return out;
  }();

  int get stepCount => stepOf.reduce(math.max) + 1 + (lines.isEmpty ? 0 : 1);

  /// Kılavuz: önceki adımlar silik, şimdiki adım belirgin.
  void paintStep(Canvas canvas, int step, {double weight = 1}) {
    const page = Rect.fromLTWH(0, 0, width, height);
    final clear = Paint()..blendMode = BlendMode.clear;
    final old = _stroke(2.2 * weight)..color = const Color(0x667A8CA3);
    final now = _stroke(4 * weight)..color = const Color(0xCC1A8FC9);
    canvas.save();
    canvas.clipRect(page);
    canvas.saveLayer(page, Paint());
    for (var i = 1; i < shapes.length; i++) {
      canvas.drawPath(shapes[i].path, clear);
      if (stepOf[i] <= step) {
        canvas.drawPath(shapes[i].path, stepOf[i] == step ? now : old);
      }
    }
    if (step >= stepCount - 1) {
      for (final l in lines) {
        canvas.drawPath(l, now);
      }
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
    LineArt._('roket', 'Roket', const [
      Color(0xFF252B5C),
      Color(0xFFF9E08A),
      Color(0xFFF5F3EC),
      Color(0xFFD9403A),
      Color(0xFF6CC5E0),
      Color(0xFFF08A2C),
      Color(0xFF9B7FC7),
      Color(0xFFB9BCC8),
    ], _rocket),
    LineArt._('kaplumbaga', 'Kaplumbağa', const [
      Color(0xFFC5E6F0),
      Color(0xFFF9D55C),
      Color(0xFF9CC860),
      Color(0xFF7FB38A),
      Color(0xFF8A5E34),
      Color(0xFFD39A4E),
      Color(0xFF26231F),
      Color(0xFFF08FA5),
      Color(0xFFFBF7EA),
    ], _turtle),
    LineArt._('penguen', 'Penguen', const [
      Color(0xFFBBD9EE),
      Color(0xFFF7FAFB),
      Color(0xFF2A3044),
      Color(0xFFF5A02F),
      Color(0xFFD8423F),
      Color(0xFF8CC3DE),
      Color(0xFFF6CF57),
    ], _penguin),
    LineArt._('dondurma', 'Dondurma', const [
      Color(0xFFCFEBE4),
      Color(0xFFE0A55C),
      Color(0xFFF39AB4),
      Color(0xFFFCF0CF),
      Color(0xFF7A4A33),
      Color(0xFFD62F3C),
      Color(0xFF69B56B),
      Color(0xFF5CB0DB),
      Color(0xFFF7CF48),
    ], _iceCream),
    LineArt._('mantar', 'Mantarlar', const [
      Color(0xFFD5E8C4),
      Color(0xFF6B9E57),
      Color(0xFFD23B34),
      Color(0xFFFBF4E2),
      Color(0xFFEAD3A6),
      Color(0xFF3F7048),
      Color(0xFFEE9A3E),
      Color(0xFF8C5B3B),
    ], _mushrooms),
    LineArt._('araba', 'Araba', const [
      Color(0xFFBFE1EE),
      Color(0xFF66697A),
      Color(0xFFE0483C),
      Color(0xFFE9F5F8),
      Color(0xFF2B2A30),
      Color(0xFFF6CB45),
      Color(0xFF74AE5C),
      Color(0xFFE3B98C),
      Color(0xFF8D9FC4),
    ], _car),
    LineArt._('fener', 'Deniz Feneri', const [
      Color(0xFF33497F),
      Color(0xFFF9E394),
      Color(0xFFF8F4EA),
      Color(0xFFD23F3A),
      Color(0xFF7D6A5E),
      Color(0xFF2F7FA8),
      Color(0xFF63B3CB),
      Color(0xFF24242C),
    ], _lighthouse),
    LineArt._('dinozor', 'Dinozor', const [
      Color(0xFFFBE3BC),
      Color(0xFF7DBB6A),
      Color(0xFFC9E29A),
      Color(0xFFEF8E45),
      Color(0xFF8E6A55),
      Color(0xFFD9402F),
      Color(0xFF4C8B52),
      Color(0xFFFDFBF3),
      Color(0xFF29252B),
    ], _dino),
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

void _star(_Pen p, int n, double x, double y, double r) => p.add(
  n,
  _Pen.poly([
    for (var i = 0; i < 10; i++) ...[
      x + math.cos(i * math.pi / 5 - math.pi / 2) * (i.isEven ? r : r * .45),
      y + math.sin(i * math.pi / 5 - math.pi / 2) * (i.isEven ? r : r * .45),
    ],
  ]),
);

Path _box(double l, double t, double r, double b, [double round = 0]) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(round)));

void _rocket(_Pen p) {
  p.page(1);
  for (final (x, y, r) in const [
    (70.0, 90.0, 26.0), (190.0, 60.0, 16.0), (520.0, 330.0, 24.0), //
    (60.0, 330.0, 18.0), (110.0, 520.0, 24.0), (540.0, 520.0, 17.0),
    (400.0, 70.0, 18.0),
  ]) {
    _star(p, 2, x, y, r);
  }
  // halkalı gezegen
  p.oval(6, 490, 180, 104, 24, -0.35);
  p.oval(1, 490, 180, 80, 13, -0.35);
  p.dot(7, 490, 180, 56);
  p.add(
    6,
    _Pen.cut(
      _Pen.ovalPath(490, 180, 104, 24, -0.35),
      _Pen.poly([380, 236, 600, 156, 620, 260, 380, 300]),
    ),
  );
  p.ground(8, [-20, 705, 120, 670, 300, 690, 480, 665, 620, 700]);
  p.oval(7, 95, 735, 44, 17);
  p.oval(7, 480, 740, 58, 20);
  p.oval(7, 300, 765, 32, 12);
  // alev
  p.add(
    4,
    _Pen.smooth([
      245,
      540,
      355,
      540,
      368,
      590,
      335,
      625,
      300,
      690,
      265,
      625,
      232,
      590,
    ]),
  );
  p.add(
    6,
    _Pen.smooth([
      262,
      540,
      338,
      540,
      342,
      580,
      318,
      605,
      300,
      645,
      282,
      605,
      258,
      580,
    ]),
  );
  p.add(2, _Pen.smooth([280, 540, 320, 540, 320, 570, 300, 602, 280, 570]));
  p.both(
    4,
    _Pen.smooth([368, 390, 420, 430, 450, 500, 445, 575, 405, 535, 355, 520]),
  );
  final body = _Pen.smooth([
    300, 100, 350, 165, 382, 260, 384, 380, 360, 490, 345, 530, //
    255, 530, 240, 490, 216, 380, 218, 260, 250, 165,
  ]);
  p.add(3, body);
  p.add(4, _Pen.cut(body, _box(150, 60, 450, 205)));
  p.add(5, _Pen.cut(body, _box(150, 420, 450, 455)));
  p.dot(8, 300, 285, 50);
  p.dot(5, 300, 285, 35);
  p.dot(8, 300, 380, 20);
  p.add(8, _box(244, 522, 356, 548, 8));
  p.line([282, 275, 290, 262, 305, 258]);
}

void _turtle(_Pen p) {
  p.page(1);
  p.dot(2, 95, 110, 55);
  p.cloud(9, 300, 120, 1.0);
  p.cloud(9, 510, 190, 0.8);
  p.ground(3, [-20, 560, 150, 535, 320, 555, 480, 530, 620, 560]);
  p.add(4, _Pen.smooth([70, 545, 25, 560, 8, 590, 60, 592, 110, 580]));
  // arka ve ön bacaklar
  p.add(
    4,
    _Pen.smooth([95, 540, 175, 540, 190, 610, 185, 660, 110, 662, 92, 610]),
  );
  p.add(
    4,
    _Pen.smooth([310, 540, 395, 540, 410, 610, 402, 660, 325, 662, 308, 610]),
  );
  for (final x in const [120.0, 146.0, 170.0, 336.0, 362.0, 386.0]) {
    p.line([x - 9, 660, x, 645, x + 9, 660]);
  }
  p.add(
    4,
    _Pen.smooth([
      365, 545, 400, 470, 415, 400, 450, 350, 510, 345, 550, 385, 545, 440, //
      495, 465, 470, 510, 440, 575,
    ]),
  );
  p.dot(9, 500, 392, 19);
  p.dot(7, 505, 394, 9);
  p.dot(8, 466, 432, 15);
  p.line([505, 440, 522, 438, 535, 424]);
  // kabuk
  final shell = _Pen.smooth([
    60,
    560,
    75,
    450,
    140,
    350,
    240,
    310,
    340,
    350,
    405,
    450,
    420,
    560,
    240,
    572, //
  ]);
  p.add(6, shell);
  p.add(
    5,
    _Pen.poly([192, 385, 288, 385, 325, 455, 288, 522, 192, 522, 155, 455]),
  );
  p.add(
    5,
    _Pen.cut(shell, _Pen.poly([172, 372, 210, 290, 270, 290, 308, 372])),
  );
  p.add(
    5,
    _Pen.cut(
      shell,
      _Pen.poly([136, 455, 172, 390, 120, 330, 20, 470, 100, 500]),
    ),
  );
  p.add(
    5,
    _Pen.cut(
      shell,
      _Pen.poly([344, 455, 308, 390, 360, 330, 460, 470, 380, 500]),
    ),
  );
  p.add(
    6,
    _Pen.smooth([48, 545, 240, 556, 432, 545, 440, 568, 240, 588, 40, 568]),
  );
  for (final (x, y, n) in const [
    (60.0, 720.0, 8),
    (250.0, 735.0, 2),
    (520.0, 640.0, 8),
    (450.0, 735.0, 9),
  ]) {
    p.flower(n, n == 2 ? 6 : 2, x, y, 36, n: 5, wide: .4);
  }
}

void _penguin(_Pen p) {
  p.page(1);
  p.add(6, _Pen.poly([-20, 520, 90, 330, 160, 420, 230, 540, -20, 580]));
  p.add(2, _Pen.poly([90, 330, 125, 375, 98, 392, 78, 378, 62, 380]));
  // iglo
  p.add(
    2,
    Path()
      ..addArc(const Rect.fromLTRB(400, 410, 640, 690), math.pi, math.pi)
      ..close(),
  );
  p.line([486, 520, 540, 520, 600, 520]);
  p.line([474, 465, 520, 465, 600, 465]);
  p.line([540, 465, 540, 520]);
  p.line([520, 412, 520, 465]);
  p.ground(2, [-20, 560, 150, 540, 320, 555, 480, 540, 620, 560]);
  p.ground(6, [-20, 740, 150, 715, 320, 740, 480, 712, 620, 735]);
  p.both(
    4,
    _Pen.smooth([310, 690, 350, 672, 400, 690, 408, 712, 350, 722, 308, 712]),
  );
  p.both(
    3,
    _Pen.smooth([400, 370, 450, 430, 478, 520, 462, 560, 430, 530, 395, 480]),
  );
  p.add(
    3,
    _Pen.smooth([
      300, 170, 380, 200, 412, 290, 420, 420, 430, 560, 385, 680, 300, 702, //
      215, 680, 170, 560, 180, 420, 188, 290, 220, 200,
    ]),
  );
  p.add(
    2,
    _Pen.smooth([
      300,
      390,
      370,
      420,
      392,
      530,
      365,
      645,
      300,
      676,
      235,
      645,
      208,
      530,
      230,
      420, //
    ]),
  );
  p.add(
    2,
    _Pen.smooth([
      300, 262, 335, 230, 378, 250, 384, 310, 350, 362, 300, 375, //
      250, 362, 216, 310, 222, 250, 265, 230,
    ]),
  );
  p.both(3, _Pen.ovalPath(342, 288, 13, 17));
  p.both(5, _Pen.ovalPath(362, 326, 14, 9));
  p.add(4, _Pen.smooth([268, 312, 300, 300, 332, 312, 300, 345]));
  // atkı
  p.add(
    7,
    _Pen.smooth([350, 385, 392, 380, 398, 470, 402, 520, 362, 522, 356, 450]),
  );
  p.add(
    5,
    _Pen.smooth([192, 352, 300, 386, 408, 352, 416, 392, 300, 428, 184, 392]),
  );
  // bere
  p.add(
    5,
    _Pen.smooth([210, 215, 230, 140, 300, 108, 370, 140, 390, 215, 300, 200]),
  );
  p.add(
    7,
    _Pen.smooth([198, 205, 300, 182, 402, 205, 404, 236, 300, 214, 196, 236]),
  );
  p.dot(7, 300, 98, 25);
  for (final (x, y, r) in const [
    (60.0, 90.0, 13.0), (140.0, 180.0, 10.0), (90.0, 260.0, 14.0), //
    (180.0, 60.0, 10.0), (460.0, 80.0, 14.0), (540.0, 170.0, 11.0),
    (470.0, 250.0, 12.0), (560.0, 320.0, 13.0), (400.0, 40.0, 9.0),
  ]) {
    p.dot(2, x, y, r);
  }
}

void _iceCream(_Pen p) {
  p.page(1);
  for (final (x, y, n) in const [
    (70.0, 100.0, 9), (520.0, 90.0, 3), (90.0, 420.0, 8), //
    (530.0, 400.0, 9), (110.0, 680.0, 3), (500.0, 690.0, 8),
  ]) {
    _star(p, n, x, y, 38);
  }
  final cone = _Pen.poly([178, 470, 422, 470, 300, 775]);
  p.add(2, cone);
  // külah kareleri
  for (var i = 0; i < 4; i++) {
    for (var k = 0; k <= i; k++) {
      final y = 700.0 - i * 66, x = 300 + (k - i / 2) * 58;
      p.add(
        9,
        _Pen.cut(cone, _Pen.poly([x, y - 30, x + 26, y, x, y + 30, x - 26, y])),
      );
    }
  }
  p.add(
    5,
    _Pen.smooth([
      160, 440, 165, 350, 230, 310, 370, 310, 435, 350, 440, 440, //
      410, 482, 375, 462, 340, 498, 300, 468, 255, 500, 220, 464, 185, 480,
    ]),
  );
  p.add(
    4,
    _Pen.smooth([
      178, 340, 182, 250, 240, 205, 360, 205, 418, 250, 422, 340, //
      395, 372, 355, 350, 315, 380, 275, 350, 235, 376, 200, 366,
    ]),
  );
  p.add(
    3,
    _Pen.smooth([
      200, 235, 208, 155, 260, 112, 340, 112, 392, 155, 400, 235, //
      370, 262, 335, 242, 300, 268, 262, 242, 225, 262,
    ]),
  );
  p.dot(6, 300, 90, 34);
  p.line([300, 60, 308, 35, 335, 20]);
  p.leaf(7, 312, 40, 55, 0.1, .3);
  for (final (x, y, a, n) in const [
    (240.0, 185.0, .5, 8), (300.0, 165.0, -.6, 9), (355.0, 195.0, 1.2, 7), //
    (285.0, 215.0, 1.5, 6), (225.0, 400.0, -.4, 9), (300.0, 420.0, .8, 3),
    (375.0, 395.0, -.9, 8),
    (235.0, 300.0, .9, 6),
    (320.0, 305.0, -.3, 7),
    (375.0, 285.0, 1.3, 3),
  ]) {
    p.oval(n, x, y, 19, 8, a);
  }
}

void _mushrooms(_Pen p) {
  p.page(1);
  for (final (x, w) in const [
    (60.0, 26.0),
    (205.0, 18.0),
    (500.0, 30.0),
    (400.0, 16.0),
  ]) {
    p.add(8, _box(x - w, -20, x + w, 640));
  }
  p.ground(2, [-20, 570, 140, 545, 320, 575, 480, 545, 620, 570]);
  p.add(
    5,
    _Pen.smooth([
      255,
      380,
      345,
      380,
      352,
      500,
      385,
      640,
      340,
      672,
      260,
      672,
      215,
      640,
      248,
      500,
    ]),
  );
  p.add(
    4,
    _Pen.smooth([210, 400, 300, 380, 390, 400, 372, 440, 300, 455, 228, 440]),
  );
  final cap = _Pen.smooth([
    75,
    385,
    95,
    270,
    180,
    170,
    300,
    135,
    420,
    170,
    505,
    270,
    525,
    385,
    420,
    412,
    300,
    400,
    180,
    412, //
  ]);
  p.add(3, cap);
  for (final (x, y, r) in const [
    (300.0, 215.0, 40.0), (190.0, 285.0, 32.0), (410.0, 290.0, 35.0), //
    (300.0, 335.0, 27.0), (110.0, 355.0, 30.0), (495.0, 360.0, 28.0),
  ]) {
    p.add(4, _Pen.cut(cap, _Pen.ovalPath(x, y, r, r * .85)));
  }
  // küçük mantarlar
  for (final (x, y, k) in const [(110.0, 640.0, 1.0), (480.0, 620.0, 1.15)]) {
    p.add(
      5,
      _Pen.smooth([
        x - 20 * k,
        y - 40 * k,
        x + 20 * k,
        y - 40 * k,
        x + 26 * k,
        y + 55 * k,
        x,
        y + 65 * k,
        x - 26 * k,
        y + 55 * k,
      ]),
    );
    p.add(
      7,
      _Pen.smooth([
        x - 72 * k,
        y - 30 * k,
        x - 45 * k,
        y - 85 * k,
        x,
        y - 108 * k,
        x + 45 * k,
        y - 85 * k,
        x + 72 * k,
        y - 30 * k,
        x,
        y - 20 * k,
      ]),
    );
    p.dot(4, x - 22 * k, y - 62 * k, 12 * k);
    p.dot(4, x + 24 * k, y - 55 * k, 11 * k);
    p.dot(4, x + 2 * k, y - 87 * k, 9 * k);
  }
  // salyangoz
  p.add(
    5,
    _Pen.smooth([
      215,
      738,
      330,
      735,
      372,
      690,
      392,
      672,
      408,
      690,
      395,
      735,
      350,
      762,
      240,
      762,
    ]),
  );
  p.dot(7, 292, 708, 46);
  p.dot(4, 292, 708, 28);
  p.dot(8, 292, 708, 12);
  p.line([390, 676, 388, 655, 380, 642]);
  p.line([402, 678, 410, 658, 420, 648]);
  for (final x in const [30.0, 560.0]) {
    p.leaf(6, x, 800, 130, -1.9, .16);
    p.leaf(6, x, 800, 150, -1.5, .14);
    p.leaf(6, x, 800, 130, -1.1, .16);
  }
}

void _car(_Pen p) {
  p.page(1);
  p.dot(6, 510, 95, 50);
  p.cloud(4, 130, 95, 0.9);
  p.cloud(4, 340, 150, 0.7);
  for (final (l, t, r, n) in const [
    (20.0, 260.0, 130.0, 9),
    (120.0, 190.0, 230.0, 8),
    (330.0, 240.0, 440.0, 8),
    (430.0, 200.0, 560.0, 9),
  ]) {
    p.add(n, _box(l, t, r, 560));
    for (var y = t + 25; y < 440; y += 62) {
      for (final x in [l + 18, r - 46]) {
        p.add(6, _box(x, y, x + 28, y + 36));
      }
    }
  }
  p.ground(7, [-20, 500, 160, 485, 320, 500, 460, 488, 620, 500]);
  p.add(2, _box(-20, 600, 620, 760));
  for (var x = 10.0; x < 600; x += 130) {
    p.add(4, _box(x, 700, x + 75, 716));
  }
  p.add(
    3,
    _Pen.smooth([
      50,
      590,
      52,
      520,
      95,
      490,
      165,
      478,
      220,
      400,
      300,
      378,
      385,
      385,
      440,
      470, //
      530, 492, 558, 540, 552, 598, 450, 608, 300, 610, 120, 608,
    ]),
  );
  p.add(4, _Pen.smooth([200, 478, 240, 420, 290, 403, 292, 480]));
  p.add(4, _Pen.smooth([315, 480, 314, 402, 372, 408, 412, 478]));
  p.line([303, 400, 304, 500, 303, 600]);
  p.add(6, _Pen.smooth([525, 505, 552, 525, 552, 552, 524, 545]));
  p.add(6, _Pen.smooth([54, 520, 80, 512, 82, 545, 52, 550]));
  p.add(4, _box(322, 505, 358, 518, 6));
  for (final x in const [160.0, 445.0]) {
    p.dot(5, x, 605, 58);
    p.dot(4, x, 605, 33);
    p.dot(9, x, 605, 13);
  }
}

void _lighthouse(_Pen p) {
  p.page(1);
  for (final (x, y, r) in const [
    (70.0, 70.0, 17.0), (170.0, 180.0, 14.0), (540.0, 60.0, 17.0), //
    (460.0, 330.0, 15.0), (80.0, 390.0, 16.0), (550.0, 430.0, 14.0),
  ]) {
    _star(p, 2, x, y, r);
  }
  p.add(2, _Pen.poly([318, 170, 640, 70, 640, 290]));
  p.add(2, _Pen.poly([282, 170, -40, 100, -40, 290]));
  p.ground(6, [-20, 560, 150, 550, 320, 560, 480, 550, 620, 560]);
  p.add(
    5,
    _Pen.smooth([
      90,
      690,
      130,
      600,
      200,
      570,
      300,
      555,
      400,
      568,
      480,
      605,
      530,
      690,
      300,
      730,
    ]),
  );
  p.line([180, 640, 215, 615, 240, 640]);
  p.line([400, 645, 430, 620, 455, 650]);
  final tower = _Pen.poly([245, 235, 355, 235, 385, 600, 215, 600]);
  p.add(3, tower);
  for (final y in const [235.0, 385.0, 530.0]) {
    p.add(4, _Pen.cut(tower, _box(100, y, 500, y + 72)));
  }
  p.add(8, _box(222, 214, 378, 238, 6));
  p.add(2, _box(258, 140, 342, 214));
  p.line([300, 140, 300, 214]);
  p.add(4, _Pen.smooth([246, 142, 262, 105, 300, 78, 338, 105, 354, 142]));
  p.dot(8, 300, 72, 9);
  p.add(
    8,
    Path()..addRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTRB(275, 530, 325, 600),
        topLeft: const Radius.circular(25),
        topRight: const Radius.circular(25),
      ),
    ),
  );
  p.add(8, _box(286, 330, 314, 368, 12));
  p.add(8, _box(286, 470, 314, 508, 12));
  p.ground(7, [
    -20, 690, 40, 668, 100, 692, 160, 670, 220, 694, 280, 672, 340, 696, //
    400, 672, 460, 694, 520, 668, 580, 690, 620, 676,
  ]);
  p.ground(6, [
    -20, 745, 40, 765, 100, 740, 160, 766, 220, 742, 280, 768, 340, 744, //
    400, 768, 460, 742, 520, 766, 580, 740, 620, 755,
  ]);
}

void _dino(_Pen p) {
  p.page(1);
  p.dot(4, 500, 100, 50);
  p.cloud(8, 420, 215, 0.75);
  // yanardağ
  p.add(
    6,
    _Pen.smooth([
      95,
      260,
      90,
      200,
      120,
      170,
      150,
      120,
      175,
      175,
      205,
      205,
      200,
      262,
    ]),
  );
  p.add(5, _Pen.poly([95, 250, 200, 250, 330, 560, -60, 560]));
  p.add(
    6,
    _Pen.smooth([
      90,
      252,
      205,
      252,
      222,
      300,
      200,
      340,
      180,
      300,
      155,
      360,
      130,
      300,
      105,
      330,
      80,
      292,
    ]),
  );
  p.ground(7, [-20, 545, 150, 525, 320, 545, 480, 520, 620, 545]);
  p.ground(3, [-20, 690, 150, 665, 320, 690, 480, 665, 620, 690]);
  // sırt dikenleri
  for (final (x, y, a) in const [
    (440.0, 330.0, .15), (418.0, 385.0, -.1), (385.0, 440.0, -.5), //
    (325.0, 462.0, -.25),
    (262.0, 470.0, .05),
    (205.0, 500.0, -.4),
    (150.0, 545.0, -.5),
  ]) {
    p.add(
      4,
      _Pen._affine(
        _Pen.poly([-26, 20, 0, -36, 26, 20]),
        math.cos(a - .3),
        math.sin(a - .3),
        -math.sin(a - .3),
        math.cos(a - .3),
        x,
        y,
      ),
    );
  }
  p.add(
    7,
    _Pen.smooth([232, 600, 300, 600, 298, 690, 292, 712, 240, 712, 236, 690]),
  );
  p.add(
    7,
    _Pen.smooth([380, 600, 440, 600, 440, 690, 434, 712, 385, 712, 380, 690]),
  );
  p.add(
    2,
    _Pen.smooth([
      30,
      640,
      110,
      575,
      200,
      505,
      290,
      465,
      370,
      455,
      420,
      400,
      430,
      320,
      455,
      262, //
      520,
      245,
      575,
      275,
      580,
      320,
      530,
      340,
      500,
      350,
      498,
      430,
      490,
      540,
      460,
      620,
      360,
      650,
      230,
      645,
      130,
      630,
    ]),
  );
  p.add(
    3,
    _Pen.smooth([
      476,
      400,
      494,
      440,
      486,
      540,
      456,
      612,
      360,
      642,
      262,
      638,
      330,
      600,
      420,
      560,
      462,
      480,
    ]),
  );
  p.add(
    2,
    _Pen.smooth([180, 580, 260, 580, 268, 690, 262, 722, 200, 722, 190, 690]),
  );
  p.add(
    2,
    _Pen.smooth([330, 590, 405, 590, 402, 690, 396, 722, 338, 722, 334, 690]),
  );
  p.dot(8, 512, 283, 17);
  p.dot(9, 516, 285, 8);
  p.line([575, 305, 548, 316, 528, 310]);
  p.dot(7, 235, 540, 19);
  p.dot(7, 300, 515, 23);
  p.dot(7, 365, 505, 17);
  p.dot(7, 445, 400, 14);
  for (final x in const [212.0, 240.0, 352.0, 380.0]) {
    p.line([x - 9, 721, x, 706, x + 9, 721]);
  }
}
