import 'package:flutter/material.dart';

import '../data/palettes.dart';
import '../engine/overlays.dart';
import 'studio_widgets.dart';
import 'surface_view.dart';
import '../data/lang.dart';

const _sheetColor = Color(0xFF3A1D0F);

Widget _title(String s) => Padding(
  padding: const EdgeInsets.only(top: 14, bottom: 10),
  child: Text(
    s.tr,
    style: const TextStyle(
      color: Wood.cream,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    ),
  ),
);

Future<T?> _sheet<T>(BuildContext context, Widget Function(BuildContext) b) =>
    showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: b(c),
        ),
      ),
    );

/// Boya takımı seçimi. [TubeSet] ya da özel renk istenirse `true` döner.
Future<Object?> showTubeSets(
  BuildContext context,
  TubeSet current,
) => _sheet<Object>(
  context,
  (c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Boya takımı'.tr,
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      for (final s in TubeSet.all)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            button: true,
            selected: s.id == current.id,
            label: '{} boya takımı'.trWith(s.name.tr),
            excludeSemantics: true,
            onTap: () => Navigator.pop(c, s),
            child: Material(
              color: s.id == current.id
                  ? Wood.accent.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: s.id == current.id ? Wood.accent : Colors.transparent,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.pop(c, s),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 92,
                        child: Text(
                          s.name.tr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Row(
                            children: [
                              for (final t in s.tubes)
                                Expanded(
                                  child: Container(height: 30, color: t.color),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      const SizedBox(height: 4),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.pop(c, true),
          icon: const Icon(Icons.colorize_rounded),
          label: Text('Özel renk seç'.tr),
        ),
      ),
    ],
  ),
);

/// Ton + doygunluk/parlaklık alanıyla renk seçici.
Future<Color?> showColorPicker(BuildContext context, Color start) =>
    _sheet<Color>(context, (_) => _ColorPicker(start));

class _ColorPicker extends StatefulWidget {
  const _ColorPicker(this.start);
  final Color start;

  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  late HSVColor _c = HSVColor.fromColor(widget.start);

  @override
  Widget build(BuildContext context) {
    final color = _c.toColor();
    final hex = (color.toARGB32() & 0xFFFFFF)
        .toRadixString(16)
        .padLeft(6, '0')
        .toUpperCase();
    return Column(
      children: [
        SizedBox(
          height: 190,
          child: LayoutBuilder(
            builder: (_, box) {
              void at(Offset p) => setState(() {
                _c = _c
                    .withSaturation((p.dx / box.maxWidth).clamp(0, 1))
                    .withValue(1 - (p.dy / box.maxHeight).clamp(0, 1));
              });
              return Semantics(
                label: 'Doygunluk ve parlaklık'.tr,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => at(d.localPosition),
                  // pan: sayfanın kaydırmasıyla karışmasın diye dikeyi de alır
                  onVerticalDragUpdate: (d) => at(d.localPosition),
                  onHorizontalDragUpdate: (d) => at(d.localPosition),
                  child: CustomPaint(
                    size: box.biggest,
                    painter: _ShadePainter(_c),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 16,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    colors: [
                      for (var h = 0; h <= 360; h += 60)
                        HSVColor.fromAHSV(1, h % 360, 1, 1).toColor(),
                    ],
                  ),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                ),
                child: Slider(
                  max: 359,
                  value: _c.hue.clamp(0, 359),
                  semanticFormatterCallback: (v) => 'Ton {}'.trWith(v.round()),
                  onChanged: (v) => setState(() => _c = _c.withHue(v)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 52,
              height: 44,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Wood.cream, width: 2),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '#$hex',
              style: const TextStyle(
                color: Wood.cream,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.pop(context, color),
              child: Text('Fırçaya al'.tr),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShadePainter extends CustomPainter {
  const _ShadePainter(this.c);
  final HSVColor c;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)));
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white, HSVColor.fromAHSV(1, c.hue, 1, 1).toColor()],
        ).createShader(r),
    );
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xFF000000)],
        ).createShader(r),
    );
    canvas.restore();
    final o = Offset(c.saturation * s.width, (1 - c.value) * s.height);
    canvas.drawCircle(o, 11, Paint()..color = Colors.white);
    canvas.drawCircle(o, 8.5, Paint()..color = c.toColor());
  }

  @override
  bool shouldRepaint(_ShadePainter o) => o.c != c;
}

/// Çizim yardımcılarının durumu.
class DrawAids {
  /// Çizgi sabitleyici: 0 kapalı .. 1'e yakın güçlü.
  double steady = 0;
  GuideKind guide = GuideKind.none;
  bool mirror = false;
  DrawShape shape = DrawShape.free;

  /// Açık bir yardımcı var mı? (düğmesi renkli görünür)
  bool get active =>
      steady > 0 ||
      guide != GuideKind.none ||
      mirror ||
      shape != DrawShape.free;
}

/// Çizim yardımcıları. Seçimler anında uygulanır.
Future<void> showDrawAids(
  BuildContext context, {
  required DrawAids aids,
  required VoidCallback onChanged,
  Ground? ground,
  ValueChanged<Ground>? onGround,
  bool canMirror = false,
}) => _sheet<void>(context, (_) {
  var picked = ground;
  return StatefulBuilder(
    builder: (context, set) {
      void change(VoidCallback f) {
        set(f);
        onChanged();
      }

      Widget choices<T>(List<(T, String)> items, T value, ValueChanged<T> on) =>
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (v, name) in items)
                ChoiceChip(
                  label: Text(name.tr),
                  selected: v == value,
                  showCheckmark: false,
                  onSelected: (_) => change(() => on(v)),
                ),
            ],
          );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Çizim yardımcıları'.tr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          _title('Şekil çiz'),
          choices(
            const [
              (DrawShape.free, 'Serbest'),
              (DrawShape.line, 'Düz çizgi'),
              (DrawShape.rect, 'Dikdörtgen'),
              (DrawShape.ellipse, 'Daire'),
            ],
            aids.shape,
            (v) => aids.shape = v,
          ),
          _title('Çizgi sabitleyici'),
          choices(
            const [(0.0, 'Kapalı'), (0.6, 'Hafif'), (0.85, 'Güçlü')],
            aids.steady,
            (v) => aids.steady = v,
          ),
          _title('Kılavuz (kaydedilen resimde görünmez)'),
          choices(
            const [
              (GuideKind.none, 'Kapalı'),
              (GuideKind.thirds, 'Üçler kuralı'),
              (GuideKind.grid, 'Izgara'),
              (GuideKind.perspective, 'Perspektif'),
            ],
            aids.guide,
            (v) => aids.guide = v,
          ),
          if (canMirror) ...[
            _title('Ayna'),
            choices(
              const [(false, 'Kapalı'), (true, 'Sağ ve sol aynı')],
              aids.mirror,
              (v) => aids.mirror = v,
            ),
          ],
          if (picked != null) ...[
            _title('Tuval rengi: {}'.trWith(picked!.name.tr)),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final g in Ground.all)
                  Semantics(
                    button: true,
                    selected: g.id == picked!.id,
                    label: '{} tuval'.trWith(g.name.tr),
                    child: GestureDetector(
                      onTap: () {
                        set(() => picked = g);
                        onGround?.call(g);
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: g.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: g.id == picked!.id
                                ? Wood.accent
                                : Colors.white30,
                            width: g.id == picked!.id ? 4 : 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      );
    },
  );
});
