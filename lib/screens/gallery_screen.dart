import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/art_mode.dart';
import '../data/artwork_store.dart';
import '../widgets/mode_widgets.dart';
import '../widgets/studio_widgets.dart';
import 'picture_picker_screen.dart';
import 'studio_screen.dart';
import '../data/lang.dart';

/// Ana ekran: kaydedilmiş resimler.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key, required this.store});
  final ArtworkStore store;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  late Future<List<Artwork>> _items = widget.store.list();

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _items = widget.store.list();
    });
  }

  /// Yeni resim: önce tuval şeklini seç.
  Future<void> _new() async {
    final f = await showModalBottomSheet<CanvasFormat>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFF3A1D0F),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tuval seç'.tr,
                style: Theme.of(c).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final f in CanvasFormat.all)
                    Expanded(child: _formatTile(f, () => Navigator.pop(c, f))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (f != null) await _open(format: f);
  }

  Future<void> _startMode(ModeKind kind) async {
    switch (kind) {
      case ModeKind.free:
        await _new();
      case ModeKind.mandala:
        await _open(
          format: CanvasFormat.mandala,
          mode: const ArtMode.mandala(),
        );
      case ModeKind.scratch:
        await _open(mode: const ArtMode.scratch());
      case ModeKind.coloring || ModeKind.numbers || ModeKind.steps:
        final mode = await Navigator.of(context).push<ArtMode>(
          MaterialPageRoute(builder: (_) => PicturePickerScreen(kind: kind)),
        );
        if (mode != null && mounted) await _open(mode: mode);
    }
  }

  Widget _formatTile(CanvasFormat f, VoidCallback onTap) {
    const box = 86.0;
    final w = f.aspect >= 1 ? box : box * f.aspect;
    final h = f.aspect >= 1 ? box / f.aspect : box;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            SizedBox(
              height: box,
              child: Center(
                child: Container(
                  width: w,
                  height: h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2EEE4),
                    border: Border.all(color: Wood.frame, width: 4),
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              f.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${f.w}×${f.h}',
              style: TextStyle(
                color: Wood.cream.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open({
    Artwork? artwork,
    CanvasFormat format = CanvasFormat.portrait,
    ArtMode mode = ArtMode.free,
  }) async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, _, _) => StudioScreen(
          store: widget.store,
          artworkId: artwork?.id,
          format: artwork?.format ?? format,
          mode: artwork?.mode ?? mode,
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(
              begin: 0.96,
              end: 1.0,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
    );
    // çıkışta kaydedilen resmi gör
    imageCache.clear();
    _refresh();
  }

  Future<void> _options(Artwork a) async {
    HapticFeedback.mediumImpact();
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFF3A1D0F),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: Text('Kopyasını oluştur'.tr),
              onTap: () => Navigator.pop(c, 'dup'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFFF8A80),
              ),
              title: Text('Sil'.tr, style: TextStyle(color: Color(0xFFFF8A80))),
              onTap: () => Navigator.pop(c, 'del'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'dup') {
      await widget.store.duplicate(a.id);
    } else if (choice == 'del') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Resmi sil'.tr),
          content: Text('Bu resim kalıcı olarak silinecek.'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text('Vazgeç'.tr),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('Sil'.tr),
            ),
          ],
        ),
      );
      if (ok == true) await widget.store.delete(a.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // yatay telefonda kartların üstünü kapatmasın (Serbest Resim kartı aynı işi görür)
      floatingActionButton: MediaQuery.sizeOf(context).height < 500
          ? null
          : FloatingActionButton.extended(
              onPressed: _new,
              backgroundColor: Wood.accent,
              foregroundColor: Wood.dark,
              icon: const Icon(Icons.brush_rounded),
              label: Text(
                'Yeni resim'.tr,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: Wood.dark,
            expandedHeight: 130,
            flexibleSpace: FlexibleSpaceBar(
              background: SafeArea(
                child: Padding(
                  padding: MediaQuery.sizeOf(context).shortestSide >= 600
                      ? const EdgeInsets.fromLTRB(16, 14, 16, 14)
                      : const EdgeInsets.fromLTRB(40, 14, 40, 14),
                  child: Image.asset(
                    // tablette logo sol üstte
                    alignment: MediaQuery.sizeOf(context).shortestSide >= 600
                        ? Alignment.centerLeft
                        : Alignment.center,
                    'assets/brand/wordmark.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    semanticLabel: 'EmuPaint',
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: _modes()),
          SliverToBoxAdapter(child: _heading('Resimlerim'.tr)),
          FutureBuilder<List<Artwork>>(
            future: _items,
            builder: (context, snap) {
              final items = snap.data;
              if (items == null) {
                return const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (items.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: _empty(),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent:
                        MediaQuery.sizeOf(context).shortestSide >= 600
                        ? 330
                        : 260,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.92,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _tile(items[i]),
                    childCount: items.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Wood.cream,
        ),
      ),
    ),
  );

  /// Resim yapma modları: telefonda 2'li, tablette 3'lü, genişte tek sıra.
  Widget _modes() {
    final screen = MediaQuery.sizeOf(context);
    final wide = screen.width >= 840 && screen.width > screen.height;
    const items = [
      (ModeKind.free, 'Serbest Resim', 'Boş tuval, palet, fırça'),
      (ModeKind.coloring, 'Boyama Kitabı', 'Hazır çizimleri boya'),
      (ModeKind.numbers, 'Sayılarla Boya', 'Numarayı takip et'),
      (ModeKind.steps, 'Adım Adım Çiz', 'Çizmeyi öğren'),
      (ModeKind.mandala, 'Mandala', 'Simetrik desenler çiz'),
      (ModeKind.scratch, 'Kazıma', 'Siyahı kazı, renk çıksın'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Ne yapmak istersin?'.tr),
        LayoutBuilder(
          builder: (context, c) => GridView.count(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // yatay tablette tek sıra, dikeyde büyük kartlarla iki sıra
            crossAxisCount: wide
                ? 6
                : c.maxWidth >= 560
                ? 3
                : 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: wide && c.maxWidth < 1000
                ? 0.95
                : !wide && c.maxWidth >= 700
                ? 1.35
                : 1.12,
            children: [
              for (final (kind, title, text) in items)
                ModeCard(
                  kind: kind,
                  title: title.tr,
                  text: text.tr,
                  onTap: () => _startMode(kind),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _empty() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 16, 40, 110),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 90,
            decoration: BoxDecoration(
              color: const Color(0xFFF2EEE4),
              border: Border.all(color: Wood.frame, width: 8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(
              Icons.palette_outlined,
              size: 40,
              color: Wood.frame,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Tuvalin seni bekliyor'.tr,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Wood.cream,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Yukarıdan bir mod seç; resimlerin burada birikecek.'.tr,
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFBFA98C)),
          ),
        ],
      ),
    );
  }

  Widget _tile(Artwork a) {
    final d = a.modified;
    final date =
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    return GestureDetector(
      onTap: () => _open(artwork: a),
      onLongPress: () => _options(a),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            // resimler kırpılmadan, sığdığı kadar büyük; alttan hizalı
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AspectRatio(
                aspectRatio: a.format.aspect,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFA8743F), Color(0xFF8A5A2C)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 12,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Image.file(
                    a.thumb,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  a.mode.kind == ModeKind.free
                      ? date
                      : '${a.mode.title} · $date',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFBFA98C),
                    fontSize: 13,
                  ),
                ),
              ),
              InkResponse(
                onTap: () => _options(a),
                child: const Icon(
                  Icons.more_horiz_rounded,
                  color: Color(0xFFBFA98C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
