import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/art_mode.dart';
import '../data/artwork_store.dart';
import '../data/film.dart';
import '../data/line_art.dart';
import '../data/palettes.dart';
import '../engine/brush.dart';
import '../engine/overlays.dart';
import '../engine/framed.dart';
import '../engine/paint_surface.dart';
import '../engine/region_map.dart';
import 'replay_screen.dart';
import '../widgets/coach_marks.dart';
import '../widgets/mode_widgets.dart';
import '../widgets/studio_sheets.dart';
import '../widgets/studio_widgets.dart';
import '../widgets/surface_view.dart';
import '../data/lang.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({
    super.key,
    required this.store,
    this.artworkId,
    this.format = CanvasFormat.portrait,
    this.mode = ArtMode.free,
  });
  final ArtworkStore store;
  final String? artworkId;
  final CanvasFormat format;
  final ArtMode mode;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

/// Aletlerin tam ve kısa adları.
const _toolNames = {
  Tool.round: ('Yuvarlak fırça', 'Yuvarlak'),
  Tool.flat: ('Yassı fırça', 'Yassı'),
  Tool.knife: ('Boya bıçağı', 'Bıçak'),
  Tool.liner: ('Mürekkep ucu', 'İnce uç'),
  Tool.dry: ('Kuru fırça', 'Kuru'),
  Tool.spray: ('Sprey boya', 'Sprey'),
  Tool.fill: ('Boya kovası', 'Kova'),
  Tool.finger: ('Parmak', 'Parmak'),
  Tool.eraser: ('Silgi', 'Silgi'),
};

class _StudioScreenState extends State<StudioScreen>
    with WidgetsBindingObserver {
  final brush = Brush()..wipe();
  late final canvasSurface = PaintSurface(
    widget.format.w,
    widget.format.h,
    kind: SurfaceKind.linen,
  );
  PaintSurface? palette;
  late final String id = widget.artworkId ?? widget.store.newId();
  bool _loading = true;
  bool _saving = false, _saveAgain = false;
  final _film = Film();
  bool _canvasSaved = false;
  bool _sizing = false;
  static const _cleanWater = Color(0xFFBFE3F2);
  Color _waterTint = _cleanWater;
  int _dips = 0;
  bool _tour = false; // tanıtım gösteriliyor
  final _kTubes = GlobalKey(), _kPalette = GlobalKey(), _kCanvas = GlobalKey();
  final _kSide = GlobalKey(),
      _kTools = GlobalKey(); // boyut kaydırıcısı oynatılıyor
  bool _ragAnim = false;
  String? _hint; // tuvalin üstünde kısa süre görünen bilgi
  Timer? _hintTimer;
  bool _focus = false; // odak modu: palet şerite iner, tuval büyür
  final List<Float32List> _recent = []; // son karışımlar
  Timer? _autosave;
  int? _lastTube;
  late ArtMode _mode = widget.mode;
  NumbersOverlay? _numbers;
  bool _celebrated = false; // bitiş kutlaması bir kez gösterilir

  TubeSet _set = TubeSet.all.first;
  Ground _ground = Ground.all.first;
  final _aids = DrawAids();
  List<TubeColor> get tubes => _set.tubes;

  bool get _isNumbers => _mode.kind == ModeKind.numbers;
  bool get _isScratch => _mode.kind == ModeKind.scratch;

  /// Renkler hazır olduğu için palet gösterilmeyen modlar.
  bool get _noPalette => _isNumbers || _isScratch;

  /// Modda işe yarayan aletler.
  List<Tool> get _toolset => switch (_mode.kind) {
    ModeKind.scratch => const [Tool.liner, Tool.round, Tool.flat],
    ModeKind.numbers => const [
      Tool.round,
      Tool.flat,
      Tool.knife,
      Tool.liner,
      Tool.eraser,
    ],
    // boyama kitabında kova öne gelir
    ModeKind.coloring => [
      Tool.round,
      Tool.fill,
      ...Tool.values.where((t) => t != Tool.round && t != Tool.fill),
    ],
    _ => Tool.values,
  };

  /// Mandalada izler çoğaldığı için fırça daha küçük tutulur.
  double get _maxBrush => _mode.kind == ModeKind.mandala ? 24 : 50;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_mode.kind == ModeKind.mandala) brush.size = 8;
    // sayılarla boyamada renkler hazırdır: palet yerine ince şerit
    if (_noPalette) {
      _focus = true;
      brush.size = 14;
    }
    if (_isScratch) brush.tool = Tool.liner;
    if (_mode.kind == ModeKind.steps) {
      // eskiz için hazır: ince uç ve takımın koyu rengi
      brush
        ..tool = Tool.liner
        ..size = 8
        ..loadPaint(tubes.last.absorbance);
      _lastTube = tubes.length - 1;
    }
    _load();
  }

  Future<void> _load() async {
    if (widget.artworkId != null) {
      final o = await widget.store.loadOptions(id);
      _set = TubeSet.byId(o['tubes']);
      _ground = Ground.byId(o['ground']);
      if (_ground.id != Ground.all.first.id) {
        canvasSurface.setGround(absorbanceOf(_ground.color));
      }
      await widget.store.load(id, canvasSurface);
      await widget.store.loadFilm(id, _film);
    }
    if (!mounted) return;
    _setupMode();
    setState(() => _loading = false);
    if (_noPalette) return; // tanıtım paleti anlatır, burada palet yok
    // ilk kullanımda tanıtımı göster
    if (!await widget.store.tourSeen() && mounted) {
      setState(() {
        _focus = false;
        _tour = true;
      });
    }
  }

  void _setupMode() {
    final s = canvasSurface;
    switch (_mode.kind) {
      case ModeKind.free:
        break;
      case ModeKind.coloring:
        final art = LineArt.byId(_mode.picture);
        s
          ..mask = RegionMap(art, s.w, s.h).ids
          ..lockToRegion = true
          ..overlay = LineArtOverlay(art);
      case ModeKind.numbers:
        final art = LineArt.byId(_mode.picture);
        final o = NumbersOverlay(s, RegionMap(art, s.w, s.h));
        s.overlay = _numbers = o;
        _celebrated = o.complete;
        // yarım kalan resimde ilk bitmemiş sayıdan devam et
        var n = 1;
        while (n < art.colors.length && o.isDone(n)) {
          n++;
        }
        _selectNumber(n);
        o.addListener(_numbersChanged);
      case ModeKind.steps:
        s.overlay = StepsOverlay(LineArt.byId(_mode.picture), _mode.step);
      case ModeKind.scratch:
        s.setScratch(
          ScratchTheme.byId(_mode.theme).fill(s.w, s.h),
          cover: widget.artworkId == null,
        );
      case ModeKind.mandala:
        s
          ..folds = _mode.folds
          ..mirror = _mode.mirror
          ..overlay = MandalaOverlay(s);
    }
  }

  void _selectNumber(int n) {
    final o = _numbers!;
    o.select(n);
    brush.loadPaint(absorbanceOf(o.art.colors[n - 1]));
  }

  void _numbersChanged() {
    if (!mounted || _celebrated || !_numbers!.complete) return;
    _celebrated = true;
    HapticFeedback.heavyImpact();
    _saveNow();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(
          Icons.emoji_events_rounded,
          color: Wood.accent,
          size: 44,
        ),
        title: Text('Tamamladın!'.tr),
        content: Text(
          '{} bitti. Resmin galeride seni bekliyor.'.trWith(
            _numbers!.art.name.tr,
          ),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Kapat'.tr),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              _exportSheet();
            },
            child: Text('Kaydet / paylaş'.tr),
          ),
        ],
      ),
    );
  }

  void _setMandala({int? folds, bool? mirror}) {
    HapticFeedback.selectionClick();
    setState(() {
      _mode = ArtMode.mandala(
        folds: folds ?? _mode.folds,
        mirror: mirror ?? _mode.mirror,
      );
      canvasSurface
        ..folds = _mode.folds
        ..mirror = _mode.mirror;
    });
    (canvasSurface.overlay as MandalaOverlay?)?.refresh();
    if (_canvasSaved || widget.artworkId != null) {
      widget.store.saveMode(id, _mode);
    }
  }

  bool get _stored => _canvasSaved || widget.artworkId != null;

  Map<String, String> get _options => {'tubes': _set.id, 'ground': _ground.id};

  void _setStep(int step) {
    HapticFeedback.selectionClick();
    setState(() => _mode = ArtMode.steps(_mode.picture!, step: step));
    (canvasSurface.overlay! as StepsOverlay).step = step;
    if (_stored) widget.store.saveMode(id, _mode);
  }

  void _setTheme(ScratchTheme t) {
    HapticFeedback.selectionClick();
    setState(() => _mode = ArtMode.scratch(theme: t.id));
    canvasSurface.setScratch(
      t.fill(canvasSurface.w, canvasSurface.h),
      cover: false,
    );
    // galerideki küçük resim de yeni renklerle yenilensin
    if (_stored) {
      canvasSurface.dirty = true;
      _scheduleSave();
    }
  }

  /// Boya takımını değiştir ya da özel renk al.
  Future<void> _chooseSet() async {
    final r = await showTubeSets(context, _set);
    if (!mounted || r == null) return;
    if (r is TubeSet) {
      if (r.id == _set.id) return;
      setState(() {
        _set = r;
        _lastTube = null;
      });
      _resetPalette();
      if (_stored) await widget.store.saveOptions(id, _options);
      return;
    }
    final c = await showColorPicker(
      context,
      brush.load > 0.05 ? _brushColor : tubes[4].color,
    );
    if (c == null || !mounted) return;
    _loadColor(absorbanceOf(c));
    _picked();
  }

  void _openAids() => showDrawAids(
    context,
    aids: _aids,
    canMirror: _mode.kind == ModeKind.free,
    ground: switch (_mode.kind) {
      ModeKind.free || ModeKind.mandala || ModeKind.steps => _ground,
      _ => null,
    },
    onGround: (g) {
      _ground = g;
      canvasSurface.setGround(absorbanceOf(g.color));
      if (_stored) {
        canvasSurface.dirty = true;
        _scheduleSave();
      }
    },
    onChanged: () => setState(() {
      canvasSurface.guide = _aids.guide == GuideKind.none
          ? null
          : GuideOverlay(_aids.guide);
      if (_mode.kind == ModeKind.free) canvasSurface.mirror = _aids.mirror;
    }),
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _numbers?.dispose();
    _autosave?.cancel();
    _hintTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveNow();
    }
  }

  Future<void> _saveNow() async {
    _autosave?.cancel();
    if (_saving) {
      _saveAgain = true; // süren kayıt bitince bir daha bak
      return;
    }
    _saving = true;
    try {
      do {
        _saveAgain = false;
        await _saveOnce();
      } while (_saveAgain);
    } finally {
      _saving = false;
    }
  }

  Future<void> _saveOnce() async {
    final p = palette;
    if (canvasSurface.dirty) {
      if (_mode.kind != ModeKind.free) await widget.store.saveMode(id, _mode);
      await widget.store.saveOptions(id, _options);
      await widget.store.save(id, canvasSurface);
      _canvasSaved = true;
      if (_film.dirty) await widget.store.saveFilm(id, _film);
    }
    // boş resim galeriye düşmesin: tuvale hiç dokunulmadıysa kaydetme
    if (p != null && p.dirty && _stored) {
      await widget.store.savePalette(id, p);
    }
  }

  void _scheduleSave() {
    _autosave?.cancel();
    _autosave = Timer(const Duration(seconds: 4), _saveNow);
  }

  Color get _brushColor => Color.fromARGB(
    255,
    (math.exp(-brush.color[0]) * 255).round(),
    (math.exp(-brush.color[1]) * 255).round(),
    (math.exp(-brush.color[2]) * 255).round(),
  );

  void _pickTube(int i) {
    final c = tubes[i].absorbance;
    _loadColor(c);
    final p = palette;
    if (p != null) {
      _squeeze(p, i);
      p.commit();
    }
    HapticFeedback.selectionClick();
    setState(() => _lastTube = i);
  }

  /// i. tüpün boyasını paletin kenarındaki yerine sıkar.
  void _squeeze(PaintSurface p, int i) {
    final t = i / (tubes.length - 1);
    final ang = math.pi * (1.10 + 0.80 * t);
    final x = p.w * 0.53 + math.cos(ang) * p.w * 0.40;
    final y = p.h * 0.58 + math.sin(ang) * p.h * 0.44;
    p.blob(x, y, math.min(p.w * 0.058, p.h * 0.085), tubes[i].absorbance);
  }

  /// Dokunuşları engellemeyen kısa bilgi.
  void _say(String text) {
    _hintTimer?.cancel();
    setState(() => _hint = text);
    _hintTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _hint = null);
    });
  }

  /// Boyasız fırçayla iz çıkmaz: sebebini söyle.
  void _warnIfClean() {
    if (_noPalette || brush.load >= 0.03) return;
    if (brush.tool == Tool.finger || brush.tool == Tool.eraser) return;
    _say('Fırçan temiz. Önce bir renk al.'.tr);
  }

  /// Renk seçen kişi boyamak istiyor: silgi ya da parmak seçiliyse fırçaya dön.
  void _loadColor(Float32List c) {
    brush.loadPaint(c);
    if (brush.tool == Tool.eraser || brush.tool == Tool.finger) {
      brush.tool = Tool.round;
    }
  }

  /// Fırçayı suya batır. Boyalı fırça suyu biraz boyar.
  void _dip() {
    brush.dip();
    if (brush.load > 0.05) {
      _waterTint = Color.lerp(_waterTint, _brushColor, 0.12)!;
    }
    HapticFeedback.lightImpact();
    setState(() => _dips++);
    _say(
      brush.load > 0.05
          ? 'Boya inceldi: saydam sürülür'.tr
          : 'Fırça ıslak. Şimdi renk al ya da boyayı yay.'.tr,
    );
  }

  /// Fırçadaki rengi "son karışımlar"a ekle (aynısı varsa başa taşı).
  void _remember() {
    if (brush.load < 0.1) return;
    final c = Float32List.fromList(brush.color);
    _recent.removeWhere(
      (o) =>
          (o[0] - c[0]).abs() + (o[1] - c[1]).abs() + (o[2] - c[2]).abs() <
          0.12,
    );
    for (final t in tubes) {
      final a = t.absorbance;
      if ((a[0] - c[0]).abs() + (a[1] - c[1]).abs() + (a[2] - c[2]).abs() <
          0.12) {
        return; // saf tüp rengi karışım sayılmaz
      }
    }
    _recent.insert(0, c);
    if (_recent.length > 6) _recent.removeLast();
  }

  Color _rgb(Float32List c) => Color.fromARGB(
    255,
    (math.exp(-c[0]) * 255).round(),
    (math.exp(-c[1]) * 255).round(),
    (math.exp(-c[2]) * 255).round(),
  );

  void _setFocus(bool v) {
    if (v == _focus || _noPalette) return;
    HapticFeedback.lightImpact();
    setState(() => _focus = v);
  }

  void _picked() {
    _remember();
    HapticFeedback.mediumImpact();
    setState(() => _lastTube = null);
  }

  void _wipe() {
    brush.wipe();
    HapticFeedback.lightImpact();
    _say('Fırça temiz ve kuru'.tr);
    setState(() {
      _ragAnim = !_ragAnim;
      _lastTube = null;
    });
  }

  Future<bool> _confirm(String title, String body, String ok) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Vazgeç'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(ok),
          ),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _clearCanvas() async {
    if (await _confirm(
      'Tuvali temizle'.tr,
      'Tüm boya silinsin mi? Geri al ile dönebilirsin.'.tr,
      'Temizle'.tr,
    )) {
      canvasSurface.clear();
      _scheduleSave();
      setState(() {});
    }
  }

  void _resetPalette() {
    final p = palette;
    if (p == null) return;
    p.clear();
    _waterTint = _cleanWater; // su da tazelenir
    // tüplerin boyaları yerinde kalsın
    for (var i = 0; i < tubes.length; i++) {
      _squeeze(p, i);
    }
    p.commit();
  }

  void _clearPalette() {
    final p = palette;
    if (p == null) return;
    _resetPalette();
    HapticFeedback.mediumImpact();
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Palet temizlendi'.tr),
          // Eylemli bildirimler Flutter'da varsayılan olarak kapanmaz;
          // araç çubuğunu kapatmasın diye birkaç saniyede kendisi gider.
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(label: 'Geri al'.tr, onPressed: p.undo),
        ),
      );
  }

  void _toast(String msg, {IconData icon = Icons.check_circle_rounded}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              Icon(icon, color: Wood.accent),
              const SizedBox(width: 10),
              Expanded(child: Text(msg)),
            ],
          ),
        ),
      );
  }

  bool _framed = false; // paylaşırken ahşap çerçeve

  Future<Uint8List> _exportPng() async {
    if (!_framed) return canvasSurface.toPng();
    final img = await canvasSurface.toImage();
    final png = await framedPng(img);
    img.dispose();
    return png;
  }

  /// Resmin yapılışını oynat.
  Future<void> _replay() async {
    await _film.settle();
    if (_film.frames.length < 3) {
      _toast(
        'Biraz daha boya: birkaç vuruştan sonra izleyebilirsin.'.tr,
        icon: Icons.movie_outlined,
      );
      return;
    }
    final last = await canvasSurface.toPng();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReplayScreen(
          frames: List.of(_film.frames),
          last: last,
          surface: canvasSurface,
        ),
      ),
    );
  }

  Future<void> _exportSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF3A1D0F),
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (c) {
        Widget tile(IconData icon, String text, String v) => ListTile(
          leading: Icon(icon),
          title: Text(text),
          onTap: () => Navigator.pop(c, v),
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                tile(
                  Icons.photo_library_outlined,
                  'Fotoğraflara kaydet'.tr,
                  'gallery',
                ),
                tile(Icons.ios_share_rounded, 'Paylaş'.tr, 'share'),
                StatefulBuilder(
                  builder: (_, set) => SwitchListTile(
                    secondary: const Icon(Icons.filter_frames_outlined),
                    title: Text('Ahşap çerçeve ekle'.tr),
                    subtitle: Text('Kaydederken ve paylaşırken'.tr),
                    value: _framed,
                    onChanged: (v) => set(() => _framed = v),
                  ),
                ),
                tile(
                  Icons.play_circle_outline_rounded,
                  'Yapılışını izle'.tr,
                  'replay',
                ),
                const Divider(color: Colors.white12, height: 9),
                tile(Icons.layers_clear_outlined, 'Tuvali temizle'.tr, 'clear'),
                tile(
                  Icons.help_outline_rounded,
                  'Nasıl kullanılır?'.tr,
                  'help',
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'replay':
        await _replay();
      case 'gallery':
        try {
          // Yalnız "ekleme" izni istenir (albüm için tam fotoğraf erişimi
          // istenmez): kullanıcının fotoğraflarını okumayız.
          if (!await Gal.hasPermission()) {
            if (!await Gal.requestPermission()) {
              _toast(
                'Fotoğraflar izni verilmedi. Ayarlar > EmuPaint > Fotoğraflar '
                        'bölümünden izin verebilirsin.'
                    .tr,
                icon: Icons.error_outline,
              );
              return;
            }
          }
          await Gal.putImageBytes(await _exportPng(), name: 'emupaint_$id');
          _toast('Fotoğraflara kaydedildi'.tr);
        } on GalException catch (e) {
          _toast(switch (e.type) {
            GalExceptionType.permissionDenied =>
              'Fotoğraflar izni verilmedi. Ayarlar > EmuPaint > Fotoğraflar '
                      'bölümünden izin verebilirsin.'
                  .tr,
            GalExceptionType.notEnoughSpace =>
              'Cihazda yeterli yer yok, kaydedilemedi.'.tr,
            _ => 'Resim kaydedilemedi, lütfen tekrar dene.'.tr,
          }, icon: Icons.error_outline);
        }
      case 'share':
        final png = await _exportPng();
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/emupaint_$id.png');
        await f.writeAsBytes(png);
        if (!mounted) return;
        final box = context.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(f.path)],
            text: 'EmuPaint ile yaptım'.tr,
            sharePositionOrigin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      case 'help' when _mode.kind != ModeKind.free:
        await _modeHelp();
      case 'help':
        setState(() {
          _focus = false;
          _tour = true;
        });
      case 'clear':
        await _clearCanvas();
    }
  }

  Future<void> _modeHelp() async {
    final tour = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(_mode.title),
        content: Text(switch (_mode.kind) {
          ModeKind.coloring =>
            'Rengini tüpten al ya da palette karıştır, bir bölgeye dokunup '
                    'boya. Kova, dokunduğun bölgeyi tek seferde doldurur. '
                    '"Çizgide kal" açıkken boya, başladığın bölgenin dışına '
                    'çıkmaz.'
                .tr,
          ModeKind.numbers =>
            'Alttan bir numara seç. O numaranın boş yerleri taralı görünür; '
                    'boya yalnız oralara sürülür. Küçük bölgeler için iki parmakla '
                    'yakınlaş.'
                .tr,
          ModeKind.steps =>
            'Mavi çizgilerin üstünden geç, sonra ileri okuna dokun. Büyük '
                    'biçimlerden ayrıntılara gidersin. Son adımdan sonra kılavuz '
                    'gizlenir; resmini istediğin gibi boya. Kılavuz kaydedilen '
                    'resimde görünmez.'
                .tr,
          ModeKind.scratch =>
            'Siyah boyayı kazı, altından renkler çıksın. İnce uçla çiz, '
                    'yuvarlak ve yassı uçla geniş alan aç. Alttaki renkleri '
                    'şeritten değiştirebilirsin.'
                .tr,
          _ =>
            'Tuvalin herhangi bir yerine çiz, desen bütün dilimlerde '
                    'tekrarlanır. Dilim sayısını ve aynayı üstten değiştir. '
                    'Kılavuz çizgileri kaydedilen resimde görünmez.'
                .tr,
        }),
        actions: [
          if (!_noPalette)
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('Aletleri göster'.tr),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Tamam'.tr),
          ),
        ],
      ),
    );
    if (tour == true && mounted) {
      setState(() {
        _focus = false;
        _tour = true;
      });
    }
  }

  // ------------------------------------------------------------------ düzen

  /// Moda özel kısa kontroller (tuvalin üstünde).
  Widget _modeBar() {
    Widget chip(String label, bool on, VoidCallback tap, {IconData? icon}) =>
        Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: tap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 34,
              constraints: const BoxConstraints(minWidth: 38),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? Wood.accent : Colors.white10,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: on ? Wood.dark : Wood.cream),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: on ? Wood.dark : Wood.cream,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    final Widget child;
    switch (_mode.kind) {
      case ModeKind.free || ModeKind.scratch:
        return const SizedBox.shrink();
      case ModeKind.steps:
        final n = LineArt.byId(_mode.picture).stepCount;
        final at = math.min(_mode.step, n);
        Widget arrow(IconData i, String tip, int to) => IconButton(
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          color: Wood.accent,
          disabledColor: Colors.white24,
          onPressed: to < 0 || to > n ? null : () => _setStep(to),
          icon: Icon(i),
        );
        child = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            arrow(Icons.chevron_left_rounded, 'Önceki adım'.tr, at - 1),
            SizedBox(
              width: 128,
              child: Text(
                at == n
                    ? 'Kılavuz gizli'.tr
                    : 'Adım {}'.trWith('${at + 1} / $n'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Wood.cream,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            arrow(Icons.chevron_right_rounded, 'Sonraki adım'.tr, at + 1),
          ],
        );
      case ModeKind.coloring:
        final on = canvasSurface.lockToRegion;
        child = chip('Çizgide kal'.tr, on, () {
          HapticFeedback.selectionClick();
          setState(() {
            canvasSurface
              ..lockToRegion = !on
              ..maskValue = -1;
          });
        }, icon: on ? Icons.lock_rounded : Icons.lock_open_rounded);
      case ModeKind.mandala:
        child = Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            for (final n in ArtMode.foldChoices)
              chip('$n', _mode.folds == n, () => _setMandala(folds: n)),
            const SizedBox(width: 4),
            chip(
              'Ayna'.tr,
              _mode.mirror,
              () => _setMandala(mirror: !_mode.mirror),
              icon: Icons.flip_rounded,
            ),
          ],
        );
      case ModeKind.numbers:
        final o = _numbers;
        if (o == null) return const SizedBox(height: 34);
        child = ListenableBuilder(
          listenable: o,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: o.progress,
                    minHeight: 7,
                    color: Wood.accent,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '%{}'.trWith((o.progress * 100).floor()),
                style: const TextStyle(
                  color: Wood.cream,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
    }
    return SizedBox(
      height: 34,
      child: Center(
        child: FittedBox(fit: BoxFit.scaleDown, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) => _saveNow(),
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide =
                      c.maxWidth > c.maxHeight * 1.05 && c.maxWidth >= 560;
                  final canvas = KeyedSubtree(key: _kCanvas, child: _easel());
                  if (wide) {
                    return Column(
                      children: [
                        _topBar(modeBar: true),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(child: canvas),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                                child: SizedBox(
                                  width: _focus
                                      ? 132
                                      : math.min(
                                          c.maxWidth >= 1000 ? 440 : 420,
                                          c.maxWidth * 0.42,
                                        ),
                                  child: _focus
                                      ? _strip(vertical: true)
                                      : _studio(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      _topBar(),
                      if (_mode.kind != ModeKind.free && !_isScratch)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                          child: _modeBar(),
                        ),
                      Expanded(child: canvas),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _focus
                            ? _strip()
                            : SizedBox(
                                // tablette tuvale daha çok yer
                                height:
                                    c.maxHeight *
                                    (MediaQuery.sizeOf(context).shortestSide >=
                                            600
                                        ? 0.38
                                        : 0.55),
                                child: _studio(),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (_tour)
              Positioned.fill(
                child: CoachMarks(
                  steps: _tourSteps(),
                  onDone: () {
                    setState(() => _tour = false);
                    widget.store.markTourSeen();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<CoachStep> _tourSteps() => [
    CoachStep(
      _kTubes,
      'Renk al'.tr,
      'Bir tüpe dokun: fırçan o renge batar ve palete taze boya sıkılır.'.tr,
      icon: Icons.colorize_rounded,
    ),
    CoachStep(
      _kPalette,
      'Palette karıştır'.tr,
      'Renkleri palette üst üste sür, gerçek boya gibi karışsın: mavi + sarı = yeşil. '
              'Bir renge dokununca fırçan onu alır. Su kabına dokunursan boya saydamlaşır.'
          .tr,
      icon: Icons.palette_outlined,
    ),
    CoachStep(
      _kCanvas,
      'Tuvale boya'.tr,
      'Parmağınla ya da kalemle tuvale sür. İki parmakla yakınlaşıp kaydırabilirsin. '
              'Bir yere basılı tutarsan oradaki renk fırçana alınır.'
          .tr,
      icon: Icons.brush_rounded,
    ),
    CoachStep(
      _kSide,
      'Temizle ve boyut seç'.tr,
      'Bez fırçanı siler, sünger paleti temizler. Kaydırıcıyla fırça boyutunu ayarla; '
              'aşağıdaki daire fırçandaki rengi ve boya miktarını gösterir.'
          .tr,
      icon: Icons.cleaning_services_outlined,
    ),
    CoachStep(
      _kTools,
      'Aletini seç'.tr,
      'Fırçalar, bıçak, mürekkep ucu, sprey, kova, silgi: şeridi kaydırınca hepsi çıkar. '
              'Resmin kendiliğinden kaydedilir.'
          .tr,
      icon: Icons.handyman_outlined,
    ),
  ];

  Widget _topBar({bool modeBar = false}) {
    final narrow = MediaQuery.sizeOf(context).width < 380;
    Widget btn(
      IconData icon,
      String tip,
      VoidCallback? onTap, {
      bool on = false,
    }) => Padding(
      padding: EdgeInsets.only(left: narrow ? 3 : 6),
      child: IconButton.filled(
        visualDensity: narrow ? VisualDensity.compact : null,
        tooltip: tip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: on ? Wood.accent : Wood.cream,
          foregroundColor: Wood.mid,
          disabledBackgroundColor: Wood.cream.withValues(alpha: 0.25),
          disabledForegroundColor: Wood.mid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon, size: 22),
      ),
    );
    // logo: EMU işareti + "Paint"
    final logo = Semantics(
      label: 'EmuPaint',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Image.asset(
            'assets/brand/mark.png',
            height: 24,
            filterQuality: FilterQuality.medium,
          ),
          // dar ekranda düğmelere yer kalsın diye yalnız işaret
          if (MediaQuery.sizeOf(context).width >= 480)
            const Padding(
              padding: EdgeInsets.only(left: 6, bottom: 1),
              child: Text(
                'Paint',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  height: 1,
                  color: Wood.accent,
                ),
              ),
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Galeri'.tr,
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Wood.cream,
            ),
          ),
          if (modeBar) ...[
            logo,
            Expanded(child: _modeBar()),
          ] else
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(fit: BoxFit.scaleDown, child: logo),
              ),
            ),
          if (!_noPalette)
            btn(Icons.palette_rounded, 'Boya takımı'.tr, _chooseSet),
          btn(
            Icons.architecture_rounded,
            'Çizim yardımcıları'.tr,
            _openAids,
            on: _aids.active,
          ),
          btn(
            Icons.undo_rounded,
            'Geri al'.tr,
            canvasSurface.canUndo
                ? () {
                    canvasSurface.undo();
                    _scheduleSave();
                    setState(() {});
                  }
                : null,
          ),
          btn(
            Icons.redo_rounded,
            'İleri al'.tr,
            canvasSurface.canRedo
                ? () {
                    canvasSurface.redo();
                    _scheduleSave();
                    setState(() {});
                  }
                : null,
          ),
          btn(
            Icons.more_horiz_rounded,
            'Kaydet, paylaş, yardım'.tr,
            _exportSheet,
          ),
        ],
      ),
    );
  }

  Widget _easel() {
    const pad = 6.0, ledge = 8.0;
    return LayoutBuilder(
      builder: (context, c) {
        // tuvali biçimine göre mevcut alana sığdır
        final aw = c.maxWidth - 20 - pad * 2;
        final ah = c.maxHeight - 8 - pad * 2 - ledge;
        var w = aw, h = aw / widget.format.aspect;
        if (h > ah) {
          h = ah;
          w = ah * widget.format.aspect;
        }
        if (w < 40 || h < 40) return const SizedBox();
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(pad),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFA8743F), Color(0xFF8A5A2C)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black54,
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: w,
                  height: h,

                  child: _loading
                      ? const ColoredBox(
                          color: Color(0xFFF2EEE4),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: Wood.accent,
                            ),
                          ),
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            SurfaceView(
                              surface: canvasSurface,
                              brush: brush,
                              zoomable: true,
                              onPick: _noPalette ? null : _picked,
                              steady: _aids.steady,
                              shape: _aids.shape,
                              onStrokeStart: () {
                                canvasSurface.pushUndo();
                                _warnIfClean();
                                // renk hiç bitmesin ve karışmasın
                                final o = _numbers;
                                if (o != null) {
                                  brush.loadPaint(
                                    absorbanceOf(o.art.colors[o.selected - 1]),
                                  );
                                }
                              },
                              onStrokeEnd: () {
                                _film.capture(canvasSurface);
                                _scheduleSave();
                                setState(() {});
                              },
                            ),
                            Positioned(
                              top: 10,
                              left: 8,
                              right: 8,
                              child: _HintPill(_hint),
                            ),
                            // odak modu düğmesi
                            if (!_noPalette)
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: _FocusButton(
                                  focus: _focus,
                                  onTap: () => _setFocus(!_focus),
                                ),
                              ),
                            // boyut seçilirken fırçanın gerçek izini göster
                            IgnorePointer(
                              child: Center(
                                child: AnimatedOpacity(
                                  opacity: _sizing ? 1 : 0,
                                  duration: const Duration(milliseconds: 150),
                                  child: Container(
                                    width: brush.size * 2,
                                    height: brush.size * 2,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _brushColor.withValues(
                                        alpha: brush.load > 0.02 ? 0.55 : 0,
                                      ),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black38,
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              Container(
                width: w + pad * 2,
                height: ledge,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(5),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFB07A43), Color(0xFF7C4F26)],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Fırça boyutu kaydırıcısı (dikey ya da yatay).
  Widget _sizeSlider({bool vertical = true}) {
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: Wood.accent,
        inactiveTrackColor: Colors.black38,
        thumbColor: Wood.cream,
        overlayColor: Wood.accent.withValues(alpha: 0.2),
        trackHeight: vertical ? 6 : 5,
      ),
      child: Slider(
        min: 3,
        max: _maxBrush,
        value: brush.size,
        onChangeStart: (_) => setState(() => _sizing = true),
        onChangeEnd: (_) => setState(() => _sizing = false),
        onChanged: (v) => setState(() => brush.size = v),
      ),
    );
    return vertical ? RotatedBox(quarterTurns: 3, child: slider) : slider;
  }

  Widget _studio() {
    return LayoutBuilder(
      builder: (context, c) => c.maxHeight > c.maxWidth * 1.4
          ? _studioTall(c)
          : _studioBody(compact: c.maxHeight < 440),
    );
  }

  /// Uzun ve dar panel (yatay iPad): palet üstte, kontroller altında yatay.
  Widget _studioTall(BoxConstraints c) {
    final paletteH = math.min((c.maxWidth - 28) / 0.92, c.maxHeight - 400);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF55301A), Color(0xFF3A1D0F)],
        ),
      ),
      child: Column(
        children: [
          _Handle(onDown: () => _setFocus(true), down: true),
          Row(
            key: _kTubes,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < tubes.length; i++)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PaintTube(
                      color: tubes[i].color,
                      name: tubes[i].name.tr,
                      selected: _lastTube == i,
                      onTap: () => _pickTube(i),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: paletteH,
            child: KeyedSubtree(key: _kPalette, child: _palette()),
          ),
          const SizedBox(height: 18),
          Row(
            key: _kSide,
            children: [
              Tooltip(
                message: 'Fırçayı sil'.tr,
                child: GestureDetector(
                  onTap: _wipe,
                  child: SizedBox(
                    width: 64,
                    child: AnimatedRotation(
                      turns: _ragAnim ? -0.01 : -0.03,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.elasticOut,
                      child: const RagWidget(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Paleti temizle'.tr,
                child: GestureDetector(
                  onTap: _clearPalette,
                  child: const SizedBox(width: 64, child: Sponge()),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: _sizeSlider(vertical: false),
                ),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([canvasSurface, ?palette]),
                builder: (_, _) => BrushPreview(
                  color: _brushColor,
                  load: brush.load,
                  size: brush.size,
                  water: brush.water,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          // son karışımlar: palette yaptığın renklere tek dokunuşla dön
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Son karışımlar'.tr,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Wood.cream.withValues(alpha: 0.75),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _recent.isEmpty
                ? Text(
                    'Palette renkleri karıştırınca burada görünür.'.tr,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Wood.cream.withValues(alpha: 0.45),
                    ),
                  )
                : Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final m in _recent)
                        _Swatch(
                          color: _rgb(m),
                          ring: true,
                          onTap: () {
                            brush.loadPaint(m);
                            HapticFeedback.selectionClick();
                            setState(() => _lastTube = null);
                          },
                        ),
                    ],
                  ),
          ),
          const Spacer(),
          KeyedSubtree(key: _kTools, child: _tools()),
        ],
      ),
    );
  }

  Widget _studioBody({required bool compact}) {
    return Container(
      alignment: Alignment.topCenter,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF55301A), Color(0xFF3A1D0F)],
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          children: [
            _Handle(onDown: () => _setFocus(true), down: true),
            Row(
              key: _kTubes,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < tubes.length; i++)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PaintTube(
                        color: tubes[i].color,
                        name: tubes[i].name.tr,
                        selected: _lastTube == i,
                        onTap: () => _pickTube(i),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: KeyedSubtree(key: _kPalette, child: _palette()),
                  ),
                  const SizedBox(width: 10),
                  KeyedSubtree(
                    key: _kSide,
                    child: _side(compact: compact),
                  ),
                ],
              ),
            ),
            // alçak ekranda (telefon yatay) boyut kaydırıcısı yatay durur
            if (compact)
              Row(
                children: [
                  const Icon(Icons.circle, size: 8, color: Wood.cream),
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: _sizeSlider(vertical: false),
                    ),
                  ),
                  const Icon(Icons.circle, size: 18, color: Wood.cream),
                ],
              )
            else
              const SizedBox(height: 10),
            KeyedSubtree(key: _kTools, child: _tools()),
          ],
        ),
      ),
    );
  }

  /// Odak modunda tuvalin altında (yatayda yanında) kalan ince şerit.
  Widget _strip({bool vertical = false}) {
    if (_isScratch) {
      return _stripBody(vertical, [
        for (final t in ScratchTheme.all)
          Semantics(
            button: true,
            selected: t.id == _mode.theme,
            label: '{} renkleri'.trWith(t.name.tr),
            child: _Swatch(
              color: t.colors.first,
              gradient: SweepGradient(colors: [...t.colors, t.colors.first]),
              selected: t.id == _mode.theme,
              onTap: () => _setTheme(t),
            ),
          ),
      ]);
    }
    final o = _numbers;
    if (o == null) return _stripBody(vertical, _stripColors());
    return ListenableBuilder(
      listenable: o,
      builder: (_, _) => _stripBody(vertical, [
        for (var n = 1; n <= o.art.colors.length; n++)
          NumberSwatch(
            number: n,
            color: o.art.colors[n - 1],
            progress: (o.coverage[n] / NumbersOverlay.doneAt).clamp(0, 1),
            done: o.isDone(n),
            selected: o.selected == n,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectNumber(n));
            },
          ),
      ]),
    );
  }

  List<Widget> _stripColors() => [
    for (final c in _recent)
      _Swatch(
        color: _rgb(c),
        ring: true,
        onTap: () {
          _loadColor(c);
          HapticFeedback.selectionClick();
          setState(() => _lastTube = null);
        },
      ),
    for (var i = 0; i < tubes.length; i++)
      _Swatch(
        color: tubes[i].color,
        selected: _lastTube == i,
        onTap: () {
          _loadColor(tubes[i].absorbance);
          HapticFeedback.selectionClick();
          setState(() => _lastTube = i);
        },
      ),
  ];

  Widget _stripBody(bool vertical, List<Widget> swatches) {
    final preview = ListenableBuilder(
      listenable: canvasSurface,
      builder: (_, _) => BrushPreview(
        color: _brushColor,
        load: brush.load,
        size: brush.size,
        water: brush.water,
      ),
    );
    // odak modunda palet yok: bez ve su burada küçük düğme olarak durur
    Widget care(IconData icon, String tip, Color bg, VoidCallback tap) =>
        Tooltip(
          message: tip,
          child: Semantics(
            button: true,
            label: tip,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: tap,
              // dokunma alanı görünenden yüksek
              child: SizedBox(
                width: vertical ? 32 : 40,
                height: 46,
                child: Center(
                  child: Container(
                    width: vertical ? 32 : 40,
                    height: vertical ? 32 : 40,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: vertical ? 18 : 21,
                      color: Wood.dark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    final rag = care(
      Icons.cleaning_services_rounded,
      'Fırçayı bezle sil'.tr,
      Wood.cream,
      _wipe,
    );
    final water = care(
      Icons.water_drop_rounded,
      'Fırçayı suya batır'.tr,
      _cleanWater,
      _dip,
    );
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: Wood.accent,
        inactiveTrackColor: Colors.black38,
        thumbColor: Wood.cream,
        overlayColor: Wood.accent.withValues(alpha: 0.2),
        trackHeight: 5,
      ),
      child: Slider(
        min: 3,
        max: _maxBrush,
        value: brush.size,
        onChangeStart: (_) => setState(() => _sizing = true),
        onChangeEnd: (_) => setState(() => _sizing = false),
        onChanged: (v) => setState(() => brush.size = v),
      ),
    );
    final deco = BoxDecoration(
      borderRadius: vertical
          ? const BorderRadius.horizontal(left: Radius.circular(18))
          : const BorderRadius.vertical(top: Radius.circular(18)),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF55301A), Color(0xFF3A1D0F)],
      ),
    );
    if (vertical) {
      return Container(
        decoration: deco,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Column(
          children: [
            if (_noPalette)
              const SizedBox(height: 12)
            else
              _Handle(onDown: () => _setFocus(false), down: false),
            if (!_noPalette) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [rag, preview, water],
              ),
              const SizedBox(height: 6),
            ],
            Flexible(
              flex: _isNumbers ? 4 : 2,
              child: GridView.count(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                crossAxisCount: _isNumbers ? 2 : 3,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: swatches,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 3,
              child: RotatedBox(quarterTurns: 3, child: slider),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final t in _toolset)
                  Tooltip(
                    message: _toolNames[t]!.$1.tr,
                    child: _MiniTool(
                      tool: t,
                      selected: brush.tool == t,
                      // az alet varsa dokunma alanı büyür
                      pad: _toolset.length <= 5 ? 8 : 4,
                      onTap: () => setState(() => brush.tool = t),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    return GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -100) _setFocus(false);
      },
      child: Container(
        decoration: deco,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_noPalette)
              const SizedBox(height: 12)
            else
              _Handle(onDown: () => _setFocus(false), down: false),
            Row(
              children: [
                if (!_noPalette) ...[
                  preview,
                  const SizedBox(width: 10),
                  rag,
                  const SizedBox(width: 8),
                  water,
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: SizedBox(
                    height: _isNumbers ? 46 : 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: swatches.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => swatches[i],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 34, child: slider),
            _tools(),
          ],
        ),
      ),
    );
  }

  Widget _palette() {
    return LayoutBuilder(
      builder: (context, c) {
        // palet çok uzun/dar olmasın (tablet): oranı 0.9–1.7 arasında tut
        var bw = c.maxWidth, bh = c.maxHeight;
        if (bh > bw / 0.9) bh = bw / 0.9;
        if (bw > bh * 1.7) bw = bh * 1.7;
        if (bw < 40 || bh < 40) return const SizedBox();
        final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
        final pw = (bw * dpr).round(), ph = (bh * dpr).round();
        final p = palette;
        if (p == null || (p.w - pw).abs() > 8 || (p.h - ph).abs() > 8) {
          final np = PaintSurface(pw, ph, kind: SurfaceKind.wood);
          // başlangıçta tüm renkler palette hazır dursun
          for (var i = 0; i < tubes.length; i++) {
            _squeeze(np, i);
          }
          np.commit();
          np.dirty = false;
          palette = np;
          if (widget.artworkId != null) {
            widget.store.loadPalette(id, np);
          }
        }
        return Center(
          child: SizedBox(
            width: bw,
            height: bh,
            child: Container(
              key: const Key('palette'),
              decoration: const ShapeDecoration(
                shape: PaletteShape(),
                shadows: [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipPath(
                      clipper: const ShapeBorderClipper(shape: PaletteShape()),
                      child: CustomPaint(
                        foregroundPainter: const PaletteBevelPainter(),
                        child: SurfaceView(
                          surface: palette!,
                          brush: brush,
                          onPick: _picked,
                          onStrokeStart: () => palette!.dirty = true,
                          onStrokeEnd: () {
                            _remember();
                            _scheduleSave();
                            setState(() => _lastTube = null);
                          },
                        ),
                      ),
                    ),
                  ),
                  // paletin sağ altında duran su kabı
                  Builder(
                    builder: (_) {
                      final d = math.min(bw * 0.30, bh * 0.36);
                      return Positioned(
                        left: bw * 0.78 - d / 2,
                        top: bh * 0.70 - d / 2,
                        width: d,
                        height: d,
                        child: WaterCup(
                          tint: _waterTint,
                          dips: _dips,
                          onDip: _dip,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _side({bool compact = false}) {
    final column = SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Tooltip(
            message: 'Fırçayı sil'.tr,
            child: GestureDetector(
              onTap: _wipe,
              behavior: HitTestBehavior.opaque,
              child: AnimatedRotation(
                turns: _ragAnim ? -0.01 : -0.03,
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
                child: const RagWidget(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Tooltip(
            message: 'Paleti temizle'.tr,
            child: Semantics(
              button: true,
              label: 'Paleti süngerle temizle'.tr,
              child: GestureDetector(
                onTap: _clearPalette,
                child: const Sponge(),
              ),
            ),
          ),
          if (compact)
            const SizedBox(height: 12)
          else
            Expanded(child: _sizeSlider()),
          // fırça boyayı aldıkça/harcadıkça anlık güncellenir
          ListenableBuilder(
            listenable: Listenable.merge([canvasSurface, ?palette]),
            builder: (_, _) => BrushPreview(
              color: _brushColor,
              load: brush.load,
              size: brush.size,
              water: brush.water,
            ),
          ),
        ],
      ),
    );
    // alçak ekranda sığmazsa küçülür
    return compact
        ? Center(
            widthFactor: 1,
            child: FittedBox(fit: BoxFit.scaleDown, child: column),
          )
        : column;
  }

  /// Yüzen, buzlu cam görünümlü alet çubuğu.
  Widget _tools() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 56,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.10),
                Colors.black.withValues(alpha: 0.30),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: LayoutBuilder(
            builder: (_, c) => ListView(
              scrollDirection: Axis.horizontal,
              // sığmayan aletler kaydırınca gelir; kenarda yarım görünen alet
              // devamı olduğunu belli eder
              children: [
                for (final t in _toolset)
                  SizedBox(
                    width: _toolset.length * 62 <= c.maxWidth
                        ? c.maxWidth / _toolset.length
                        : c.maxWidth / ((c.maxWidth / 62).floor() - .5),
                    child: Tooltip(
                      message: _toolNames[t]!.$1.tr,
                      child: Semantics(
                        button: true,
                        selected: brush.tool == t,
                        label: _toolNames[t]!.$1.tr,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => brush.tool = t);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: brush.tool == t
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              border: Border.all(
                                color: brush.tool == t
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : Colors.transparent,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ToolIcon(
                                  t,
                                  size: 22,
                                  color: brush.tool == t
                                      ? Colors.white
                                      : const Color(0xFFD9CFC5),
                                ),
                                const SizedBox(height: 2),
                                // yazı tipi: iPhone'da Apple'ın, Android'de Android'in sistem yazı tipi
                                Text(
                                  _toolNames[t]!.$2.tr,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    height: 1.1,
                                    fontWeight: brush.tool == t
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: brush.tool == t
                                        ? Colors.white
                                        : const Color(0xFFD9CFC5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tuvalin üstünde beliren kısa bilgi; dokunuşları engellemez.
class _HintPill extends StatelessWidget {
  const _HintPill(this.text);
  final String? text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: text == null
          ? const SizedBox.shrink()
          : Semantics(
              key: ValueKey(text),
              liveRegion: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Wood.dark.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    text!,
                    style: const TextStyle(
                      color: Wood.cream,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}

/// Tuvalin köşesindeki odak modu düğmesi.
class _FocusButton extends StatelessWidget {
  const _FocusButton({required this.focus, required this.onTap});
  final bool focus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: focus ? 'Paleti göster'.tr : 'Odak modu'.tr,
      child: Semantics(
        button: true,
        label: focus ? 'Paleti göster'.tr : 'Odak modu: tuvali büyüt'.tr,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(
              focus
                  ? Icons.close_fullscreen_rounded
                  : Icons.open_in_full_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paneli açıp kapatan tutamaç (dokun ya da kaydır).
class _Handle extends StatelessWidget {
  const _Handle({required this.onDown, required this.down});
  final VoidCallback onDown;
  final bool down; // true: aşağı kaydırınca kapanır
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: down ? 'Paleti gizle'.tr : 'Paleti göster'.tr,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDown,
        onVerticalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (down ? v > 100 : v < -100) onDown();
        },
        child: SizedBox(
          height: 18,
          width: double.infinity,
          child: Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Şeritteki yuvarlak renk.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.onTap,
    this.selected = false,
    this.ring = false,
    this.gradient,
  });
  final Color color;
  final VoidCallback onTap;
  final bool selected, ring;
  final Gradient? gradient;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: selected
                ? Wood.accent
                : ring
                ? Colors.white70
                : Colors.black45,
            width: selected ? 3 : (ring ? 2 : 1),
          ),
          gradient:
              gradient ??
              RadialGradient(
                center: const Alignment(-0.4, -0.5),
                colors: [Color.lerp(color, Colors.white, 0.35)!, color],
              ),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3)],
        ),
      ),
    );
  }
}

class _MiniTool extends StatelessWidget {
  const _MiniTool({
    this.pad = 4,
    required this.tool,
    required this.selected,
    required this.onTap,
  });
  final double pad;
  final Tool tool;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected ? Colors.white.withValues(alpha: 0.16) : null,
        ),
        child: ToolIcon(
          tool,
          size: 20,
          color: selected ? Colors.white : const Color(0xFFD9CFC5),
        ),
      ),
    );
  }
}
