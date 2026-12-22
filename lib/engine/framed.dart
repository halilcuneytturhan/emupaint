import 'dart:typed_data';
import 'dart:ui' as ui;

/// Resmi, beyaz paspartulu ahşap bir çerçeveye koyar.
Future<Uint8List> framedPng(ui.Image art) async {
  final aw = art.width.toDouble(), ah = art.height.toDouble();
  final unit = art.width < art.height ? aw : ah;
  final wood = unit * 0.055, mat = unit * 0.075;
  final pad = wood + mat;
  final size = ui.Size(aw + pad * 2, ah + pad * 2);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  final full = ui.Offset.zero & size;

  // dört çıta, köşelerde 45° birleşir; ışık sol üstten
  final o = [full.topLeft, full.topRight, full.bottomRight, full.bottomLeft];
  final inner = full.deflate(wood);
  final n = [
    inner.topLeft,
    inner.topRight,
    inner.bottomRight,
    inner.bottomLeft,
  ];
  const tones = [0xFFC08A52, 0xFF8A5A2C, 0xFF6E4520, 0xFFA8743F];
  c.drawRect(full, ui.Paint()..color = const ui.Color(0xFF8A5A2C));
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    final side = ui.Path()..addPolygon([o[i], o[j], n[j], n[i]], true);
    c.drawPath(side, ui.Paint()..color = ui.Color(tones[i]));
    c.save();
    c.clipPath(side);
    // çıtanın yuvarlak sırtı ve ince damarları
    for (final (t, w, color) in const [
      (0.16, 0.10, 0x33FFFFFF),
      (0.36, 0.03, 0x33000000),
      (0.55, 0.05, 0x22FFFFFF),
      (0.72, 0.03, 0x2E000000),
      (0.95, 0.10, 0x66000000),
    ]) {
      c.drawRect(
        full.deflate(wood * t),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = wood * w
          ..color = ui.Color(color),
      );
    }
    c.restore();
  }
  c.drawRect(inner, ui.Paint()..color = const ui.Color(0xFFF7F3EA));
  // çerçevenin paspartuya düşen gölgesi
  for (var i = 0; i < 6; i++) {
    c.drawRect(
      inner.deflate(unit * 0.0015 * i),
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = unit * 0.002
        ..color = ui.Color.fromARGB(60 - i * 10, 0, 0, 0),
    );
  }
  final at = ui.Rect.fromLTWH(pad, pad, aw, ah);
  c.drawRect(
    at.inflate(unit * 0.005),
    ui.Paint()..color = const ui.Color(0xFFD9CFBC),
  );
  c.drawImage(art, at.topLeft, ui.Paint());
  final pic = rec.endRecording();
  final img = await pic.toImage(size.width.round(), size.height.round());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  pic.dispose();
  img.dispose();
  return data!.buffer.asUint8List();
}
