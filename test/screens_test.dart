import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/film.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/main.dart';
import 'package:emupaint/screens/gallery_screen.dart';
import 'package:emupaint/screens/intro_screen.dart';
import 'package:emupaint/screens/studio_screen.dart';
import 'package:emupaint/widgets/mode_widgets.dart';
import 'package:emupaint/widgets/studio_widgets.dart';
import 'package:emupaint/widgets/surface_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class EmptyStore extends ArtworkStore {
  @override
  Future<bool> tourSeen() async => true;
  @override
  Future<List<Artwork>> list() async => [];
  @override
  Future<void> saveOptions(String id, Map<String, String> o) async {}
  @override
  Future<void> loadFilm(String id, Film film) async {}
  @override
  Future<void> saveFilm(String id, Film film) async {}
  @override
  Future<void> save(String id, PaintSurface s) async {}
  @override
  Future<void> saveMode(String id, ArtMode mode) async {}
  @override
  Future<void> savePalette(String id, PaintSurface p) async {}
}

void main() {
  testWidgets('açılış animasyonu biter ve galeri gelir', (t) async {
    await t.pumpWidget(EmuPaintApp(store: EmptyStore()));
    expect(find.byType(IntroScreen), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(GalleryScreen), findsOneWidget);
    expect(find.byType(ModeCard), findsNWidgets(6));
  });

  testWidgets('hareket azaltılmışken de galeriye geçilir', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(EmuPaintApp(store: EmptyStore()));
    await t.pump(const Duration(milliseconds: 750));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(IntroScreen), findsNothing);
  });

  // Taşma (overflow) olursa test düşer.
  for (final (name, size) in const [
    ('küçük telefon', Size(320, 568)),
    ('telefon', Size(393, 852)),
    ('telefon yatay', Size(667, 375)),
    ('iPad', Size(820, 1180)),
    ('iPad yatay', Size(1180, 820)),
  ]) {
    testWidgets('modlar açılır: $name', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        EmuPaintApp(
          store: EmptyStore(),
          home: GalleryScreen(store: EmptyStore()),
        ),
      );
      await t.pump();
      for (final (title, bar) in const [
        ('Boyama Kitabı', 'Çizgide kal'),
        ('Sayılarla Boya', '%0'),
        ('Adım Adım Çiz', 'Adım 1 / 7'),
        ('Mandala', 'Ayna'),
        ('Kazıma', 'Mürekkep ucu'),
      ]) {
        final card = find.widgetWithText(ModeCard, title);
        await t.ensureVisible(card);
        await t.pump();
        await t.tap(card);
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        if (title != 'Mandala' && title != 'Kazıma') {
          await t.ensureVisible(find.text('Kelebek'));
          await t.pump();
          await t.tap(find.text('Kelebek'));
          await t.pump();
          await t.pump(const Duration(seconds: 1));
        }
        await t.pump(const Duration(milliseconds: 100));
        expect(find.byType(StudioScreen), findsOneWidget);
        expect(
          title == 'Kazıma' ? find.byTooltip(bar) : find.text(bar),
          findsOneWidget,
        );
        await t.tap(find.byTooltip('Galeri'));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(find.byType(StudioScreen), findsNothing);
      }
    });
  }

  for (final (name, size) in const [
    ('küçük telefon', Size(320, 568)),
    ('telefon yatay', Size(667, 375)),
    ('iPad', Size(820, 1180)),
    ('iPad yatay', Size(1180, 820)),
  ]) {
    testWidgets('bez ve su iki görünümde de çalışır: $name', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        EmuPaintApp(
          store: EmptyStore(),
          home: StudioScreen(store: EmptyStore()),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      BrushPreview preview() => t.widget(find.byType(BrushPreview).first);

      await t.tap(find.byType(PaintTube).at(2));
      await t.pump();
      expect(preview().load, 1);
      await t.tap(find.byType(WaterCup));
      await t.pump();
      expect(
        t
            .widgetList<BrushPreview>(find.byType(BrushPreview))
            .every((p) => p.water == 1),
        isTrue,
      );
      expect(find.byIcon(Icons.water_drop_rounded), findsOneWidget);
      await t.tap(find.byTooltip('Fırçayı sil'));
      await t.pump();
      expect(preview().load, 0);
      expect(preview().water, 0);

      // temiz fırçayla boyamaya çalışınca sebebi söylenir
      final canvas = find.byWidgetPredicate(
        (w) => w is SurfaceView && w.zoomable,
      );
      await t.tapAt(t.getCenter(canvas));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Önce bir renk al'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('Önce bir renk al'), findsNothing);

      // odak modu: palet yokken de bez ve su elde
      await t.tap(find.byTooltip('Odak modu'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byTooltip('Fırçayı suya batır'));
      await t.pump();
      expect(preview().water, 1);
      await t.tap(find.byTooltip('Fırçayı bezle sil'));
      await t.pump();
      expect(preview().water, 0);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
