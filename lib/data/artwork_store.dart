import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../engine/paint_surface.dart';
import 'art_mode.dart';
import 'film.dart';

/// Tuval şekli ve çözünürlüğü.
class CanvasFormat {
  const CanvasFormat(this.name, this.w, this.h);
  final String name;
  final int w, h;
  double get aspect => w / h;

  static const landscape = CanvasFormat('Yatay', 1600, 1200);
  static const portrait = CanvasFormat('Dikey', 1200, 1600);
  static const square = CanvasFormat('Kare', 1400, 1400);
  static const all = [portrait, landscape, square];

  /// Mandala: kopyalanan izler akıcı kalsın diye daha küçük.
  static const mandala = CanvasFormat('Mandala', 1000, 1000);

  /// Eski sürümde kaydedilmiş resimler.
  static const legacy = CanvasFormat('Yatay', 1024, 768);
}

/// Galerideki bir resim.
class Artwork {
  Artwork(
    this.id,
    this.thumb,
    this.modified, [
    this.format = CanvasFormat.landscape,
    this.mode = ArtMode.free,
  ]);
  final String id;
  final File thumb;
  final DateTime modified;
  final CanvasFormat format;
  final ArtMode mode;
}

/// Resimleri cihazda saklar: her resim için ıslak boya durumu (.paint)
/// ve galeri için küçük önizleme (.png).
class ArtworkStore extends ChangeNotifier {
  Directory? _dir;

  Future<Directory> get dir async {
    if (_dir != null) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/artworks');
    if (!d.existsSync()) d.createSync(recursive: true);
    return _dir = d;
  }

  /// Tanıtım bir kez gösterildi mi?
  Future<bool> tourSeen() async =>
      File('${(await dir).parent.path}/tour_seen').existsSync();

  Future<void> markTourSeen() async {
    await File('${(await dir).parent.path}/tour_seen').writeAsString('1');
  }

  String newId() => DateTime.now().millisecondsSinceEpoch.toString();

  Future<List<Artwork>> list() async {
    final d = await dir;
    final items = <Artwork>[];
    for (final f in d.listSync().whereType<File>()) {
      if (!f.path.endsWith('.png')) continue;
      final id = f.uri.pathSegments.last.replaceAll('.png', '');
      items.add(
        Artwork(id, f, f.statSync().modified, _formatOf(d, id), _modeOf(d, id)),
      );
    }
    items.sort((a, b) => b.modified.compareTo(a.modified));
    return items;
  }

  /// Resmin boyutu: yanındaki .size dosyasından; yoksa eski sürüm boyutu.
  CanvasFormat _formatOf(Directory d, String id) {
    final f = File('${d.path}/$id.size');
    if (!f.existsSync()) return CanvasFormat.legacy;
    final p = f.readAsStringSync().split('x');
    final w = int.tryParse(p.first) ?? 1024, h = int.tryParse(p.last) ?? 768;
    for (final c in [...CanvasFormat.all, CanvasFormat.mandala]) {
      if (c.w == w && c.h == h) return c;
    }
    return CanvasFormat('Özel', w, h);
  }

  /// Resmin modu: yanındaki .mode dosyasından; yoksa serbest resim.
  ArtMode _modeOf(Directory d, String id) {
    final f = File('${d.path}/$id.mode');
    return f.existsSync() ? ArtMode.parse(f.readAsStringSync()) : ArtMode.free;
  }

  Future<void> saveMode(String id, ArtMode mode) async {
    final d = await dir;
    await File('${d.path}/$id.mode').writeAsString(mode.encode());
  }

  /// Resme özel seçimler: boya takımı, tuval rengi.
  Future<Map<String, String>> loadOptions(String id) async {
    final f = File('${(await dir).path}/$id.opts');
    if (!f.existsSync()) return {};
    try {
      return (jsonDecode(await f.readAsString()) as Map).cast<String, String>();
    } on FormatException {
      return {}; // yarım yazılmış dosya: varsayılanlarla aç
    }
  }

  Future<void> saveOptions(String id, Map<String, String> o) async {
    await File('${(await dir).path}/$id.opts').writeAsString(jsonEncode(o));
  }

  /// Paleti resimle birlikte saklar (kaldığın karışımlar kaybolmasın).
  Future<void> savePalette(String id, PaintSurface p) async {
    final d = await dir;
    p.dirty = false; // kayıt sürerken değişirse yeniden kaydedilsin
    try {
      final data = await compute(PaintSurface.encode, p.snapshot());
      await _write('${d.path}/$id.palette', data);
    } catch (_) {
      p.dirty = true;
      rethrow;
    }
  }

  /// Kayıtlı paleti, boyutu aynıysa geri yükler.
  Future<bool> loadPalette(String id, PaintSurface p) async {
    final d = await dir;
    final f = File('${d.path}/$id.palette');
    if (!f.existsSync()) return false;
    final res = await compute(_decode, (await f.readAsBytes(), p.w, p.h));
    if (res == null) return false;
    p.restore(res.$1, res.$2);
    return true;
  }

  Future<void> save(String id, PaintSurface s) async {
    final d = await dir;
    // Önce temiz say: kayıt sürerken gelen vuruş yeniden kaydedilsin.
    s.dirty = false;
    try {
      final data = await compute(PaintSurface.encode, s.snapshot());
      final png = await s.toPng();
      await File('${d.path}/$id.size').writeAsString('${s.w}x${s.h}');
      await _write('${d.path}/$id.paint', data);
      await _write('${d.path}/$id.png', png);
    } catch (_) {
      s.dirty = true;
      rethrow;
    }
    notifyListeners();
  }

  /// Önce yan dosyaya yazar, sonra yerine koyar: yazarken uygulama kapanırsa
  /// eski kayıt sağlam kalır.
  static Future<void> _write(String path, Uint8List bytes) async {
    final tmp = File('$path.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(path);
  }

  /// Yapılış filmi.
  Future<void> loadFilm(String id, Film film) async {
    final f = File('${(await dir).path}/$id.film');
    if (f.existsSync()) film.decode(await f.readAsBytes());
  }

  Future<void> saveFilm(String id, Film film) async {
    await film.settle();
    film.dirty = false;
    await _write('${(await dir).path}/$id.film', film.encode());
  }

  Future<bool> load(String id, PaintSurface s) async {
    final d = await dir;
    final f = File('${d.path}/$id.paint');
    if (!f.existsSync()) return false;
    final bytes = await f.readAsBytes();
    final res = await compute(_decode, (bytes, s.w, s.h));
    if (res == null) return false;
    s.restore(res.$1, res.$2);
    return true;
  }

  Future<void> delete(String id) async {
    final d = await dir;
    for (final ext in [
      'paint',
      'png',
      'palette',
      'size',
      'mode',
      'opts',
      'film',
    ]) {
      final f = File('${d.path}/$id.$ext');
      if (f.existsSync()) await f.delete();
    }
    notifyListeners();
  }

  Future<String> duplicate(String id) async {
    final d = await dir;
    final nid = newId();
    for (final ext in [
      'paint',
      'png',
      'palette',
      'size',
      'mode',
      'opts',
      'film',
    ]) {
      final f = File('${d.path}/$id.$ext');
      if (f.existsSync()) await f.copy('${d.path}/$nid.$ext');
    }
    notifyListeners();
    return nid;
  }
}

(Float32List, Float32List)? _decode((Uint8List, int, int) p) =>
    PaintSurface.decode(p.$1, p.$2, p.$3);
