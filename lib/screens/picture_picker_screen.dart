import 'package:flutter/material.dart';

import '../data/art_mode.dart';
import '../data/line_art.dart';
import '../widgets/studio_widgets.dart';
import '../data/lang.dart';

/// Boyama kitabı, sayılarla boyama ve adım adım çizim için resim seçimi.
class PicturePickerScreen extends StatelessWidget {
  const PicturePickerScreen({super.key, required this.kind});
  final ModeKind kind;

  ArtMode _mode(String id) => switch (kind) {
    ModeKind.numbers => ArtMode.numbers(id),
    ModeKind.steps => ArtMode.steps(id),
    _ => ArtMode.coloring(id),
  };

  @override
  Widget build(BuildContext context) {
    final numbers = kind == ModeKind.numbers;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Wood.dark,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Wood.cream,
        centerTitle: true,
        title: Text(
          _mode('').title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
                child: Text(
                  numbers
                      ? 'Bir çizim seç, her bölgeyi kendi numarasının rengiyle doldur.'
                            .tr
                      : kind == ModeKind.steps
                      ? 'Bir resim seç, kılavuzu izleyerek kendin çiz.'.tr
                      : 'Bir çizim seç, istediğin renklerle boya.'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFBFA98C)),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.66,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _tile(context, LineArt.all[i], numbers),
                  childCount: LineArt.all.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, LineArt art, bool numbers) {
    return Semantics(
      button: true,
      label: art.name.tr,
      excludeSemantics: true,
      onTap: () => Navigator.pop(context, _mode(art.id)),
      child: GestureDetector(
        onTap: () => Navigator.pop(context, _mode(art.id)),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: LineArt.width / LineArt.height,
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 12,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _PreviewPainter(art, numbers),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              art.name.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Wood.cream,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(switch (kind) {
              ModeKind.numbers => '{} renk'.trWith(art.colors.length),
              ModeKind.steps => '{} adım'.trWith(art.stepCount),
              _ => '{} bölge'.trWith(art.shapes.length),
            }, style: const TextStyle(color: Color(0xFFBFA98C), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter(this.art, this.colored);
  final LineArt art;
  final bool colored;

  @override
  void paint(Canvas canvas, Size size) =>
      art.paintPreview(canvas, size, colored: colored);

  @override
  bool shouldRepaint(_PreviewPainter o) => o.art != art || o.colored != colored;
}
