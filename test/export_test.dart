import 'dart:io';
import 'dart:ui' as ui;

import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/film.dart';
import 'package:emupaint/data/lang.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/main.dart';
import 'package:emupaint/screens/replay_screen.dart';
import 'package:emupaint/screens/studio_screen.dart';
import 'package:emupaint/widgets/surface_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class TempStore extends ArtworkStore {
  final d = Directory.systemTemp.createTempSync('emupaint_export');
  @override
  Future<Directory> get dir async => d;
  @override
  Future<bool> tourSeen() async => true;
}

const shots = String.fromEnvironment('shots');

void main() {
  tearDown(() => Lang.forceTurkish = true);

  Future<void> settle(WidgetTester t, [int n = 4]) async {
    for (var i = 0; i < n; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    if (shots == '') return;
    final ro = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('root')),
    );
    await t.runAsync(() async {
      final im = await ro.toImage(pixelRatio: 1.5);
      final d = await im.toByteData(format: ui.ImageByteFormat.png);
      File('$shots/$name.png').writeAsBytesSync(d!.buffer.asUint8List());
    });
  }

  for (final (size, turkish) in const [
    (Size(320, 568), true),
    (Size(667, 375), false),
    (Size(820, 1180), true),
  ]) {
    testWidgets('çiz, menüyü aç, yapılışını izle $size', (t) async {
      Lang.forceTurkish = turkish;
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final store = TempStore();
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('root'),
          child: EmuPaintApp(
            store: store,
            home: StudioScreen(store: store, mode: const ArtMode.scratch()),
          ),
        ),
      );
      await settle(t);
      final menu = find.byTooltip('Kaydet, paylaş, yardım'.tr);
      Future<void> open() async {
        await t.tap(menu);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
      }

      // henüz çizilmedi: film açılmaz, neden açılmadığı söylenir
      await open();
      await t.ensureVisible(find.text('Yapılışını izle'.tr));
      await t.pump();
      await shot(t, 'menu_${size.width.toInt()}');
      await t.tap(find.text('Yapılışını izle'.tr));
      await settle(t);
      expect(find.byType(ReplayScreen), findsNothing);

      final c = t.getCenter(find.byType(SurfaceView).first);
      for (var i = 0; i < 4; i++) {
        final g = await t.startGesture(c + Offset(-40, -30.0 + i * 15));
        for (var k = 0; k < 6; k++) {
          await g.moveBy(const Offset(12, 0));
          await t.pump(const Duration(milliseconds: 16));
        }
        await g.up();
        await settle(t, 2);
      }
      await open();
      await t.ensureVisible(find.text('Ahşap çerçeve ekle'.tr));
      await t.tap(find.text('Ahşap çerçeve ekle'.tr));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.widget<Switch>(find.byType(Switch)).value, isTrue);
      await t.ensureVisible(find.text('Yapılışını izle'.tr));
      await t.pump();
      await t.tap(find.text('Yapılışını izle'.tr));
      await settle(t, 8);
      expect(find.byType(ReplayScreen), findsOneWidget);
      await shot(t, 'film_${size.width.toInt()}');
      await t.pumpWidget(const SizedBox());
      await settle(t);
    });
  }

  test('kare yakalamak çizimi bekletmez', () async {
    final s = PaintSurface(1200, 1600, kind: SurfaceKind.linen);
    final f = Film();
    for (var i = 0; i < 5; i++) {
      f.capture(s); // ısınma
    }
    await f.settle();
    final w = Stopwatch()..start();
    for (var i = 0; i < 20; i++) {
      f.capture(s);
    }
    final ms = w.elapsedMicroseconds / 20000;
    await f.settle();
    debugPrint('kare: ${ms.toStringAsFixed(2)} ms');
    expect(ms, lessThan(40));
  });
}
