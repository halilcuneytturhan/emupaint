import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../engine/paint_surface.dart';

/// Resmin yapılış kaydı: vuruşlardan sonra alınan küçük kareler.
/// Kare sayısı sınıra gelince seyrekleşir; böylece kısa resim de saatler
/// süren resim de birkaç saniyelik bir film olur ve az yer kaplar.
class Film {
  static const maxFrames = 120;
  static const width = 420; // karenin uzun kenarı değil, genişliği

  final List<Uint8List> frames = []; // JPEG
  int _stride = 1, _strokes = 0;
  bool dirty = false;
  Future<void> _queue = Future.value();

  /// Bir vuruş bitti: gerekiyorsa kare al.
  void capture(PaintSurface s) {
    if (_strokes++ % _stride != 0) return;
    s.commit();
    final (w, h, rgb) = s.small(width);
    _queue = _queue.then((_) async {
      add(await compute(_jpeg, (w, h, rgb)));
    });
  }

  @visibleForTesting
  void add(Uint8List frame) {
    frames.add(frame);
    if (frames.length > maxFrames) {
      // birer atlayarak seyrelt, ilk kare kalsın
      final half = [for (var i = 0; i < frames.length; i += 2) frames[i]];
      frames
        ..clear()
        ..addAll(half);
      _stride *= 2;
    }
    dirty = true;
  }

  /// Sıradaki kareler hazır olsun.
  Future<void> settle() => _queue;

  static Uint8List _jpeg((int, int, Uint8List) p) => img.encodeJpg(
    img.Image.fromBytes(
      width: p.$1,
      height: p.$2,
      bytes: p.$3.buffer,
      numChannels: 3,
    ),
    quality: 82,
  );

  // ---- dosya: 'EMF1', seyreklik, kare sayısı, (uzunluk, baytlar)...
  static const _magic = 0x31464D45;

  Uint8List encode() {
    final out = BytesBuilder(copy: false);
    void n(int v) => out.add(
      (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
    );
    n(_magic);
    n(_stride);
    n(frames.length);
    for (final f in frames) {
      n(f.length);
      out.add(f);
    }
    return out.takeBytes();
  }

  /// Bozuk ya da yarım dosya: okunabilen kareler alınır.
  void decode(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    if (bytes.length < 12 || d.getUint32(0, Endian.little) != _magic) return;
    _stride = d.getUint32(4, Endian.little).clamp(1, 1 << 20);
    final count = d.getUint32(8, Endian.little);
    final old = <Uint8List>[];
    var at = 12;
    for (var i = 0; i < count && at + 4 <= bytes.length; i++) {
      final len = d.getUint32(at, Endian.little);
      at += 4;
      if (at + len > bytes.length) break;
      old.add(Uint8List.sublistView(bytes, at, at + len));
      at += len;
    }
    frames.insertAll(0, old);
  }

  /// Paylaşmak için hareketli resim (GIF). [last]: resmin bitmiş hali.
  static Future<Uint8List> gif(
    List<Uint8List> frames,
    PaintSurface s, {
    required Uint8List last,
    int count = 48,
    int w = 360,
  }) async {
    final h = (w * s.h / s.w).round();
    final n = frames.length;
    final pick = [
      if (n <= count)
        ...frames
      else
        for (var i = 0; i < count; i++) frames[i * n ~/ count],
      last,
    ];
    final raw = <Uint8List>[];
    for (final f in pick) {
      final codec = await ui.instantiateImageCodec(f);
      final image = (await codec.getNextFrame()).image;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawImageRect(
        image,
        ui.Rect.fromLTWH(0, 0, image.width * 1.0, image.height * 1.0),
        ui.Rect.fromLTWH(0, 0, w * 1.0, h * 1.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      if (!identical(f, last)) {
        c.scale(w / s.w, h / s.h);
        s.overlay?.paint(
          c,
          ui.Size(s.w.toDouble(), s.h.toDouble()),
          export: true,
        );
      }
      final pic = rec.endRecording();
      final small = await pic.toImage(w, h);
      raw.add((await small.toByteData())!.buffer.asUint8List());
      pic.dispose();
      small.dispose();
      image.dispose();
      codec.dispose();
    }
    return compute(_gif, (w, h, raw));
  }

  static Uint8List _gif((int, int, List<Uint8List>) p) {
    final (w, h, raw) = p;
    final enc = img.GifEncoder(
      repeat: 0,
      samplingFactor: 20,
      dither: img.DitherKernel.none,
    );
    for (var i = 0; i < raw.length; i++) {
      enc.addFrame(
        img.Image.fromBytes(
          width: w,
          height: h,
          bytes: raw[i].buffer,
          numChannels: 4,
        ).convert(numChannels: 3),
        duration: i == raw.length - 1 ? 250 : 10, // saniyenin yüzde biri
      );
    }
    return enc.finish()!;
  }
}
