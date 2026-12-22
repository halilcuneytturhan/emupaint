import 'dart:io';

import 'package:emupaint/data/art_mode.dart';
import 'package:emupaint/data/artwork_store.dart';
import 'package:emupaint/data/film.dart';
import 'package:emupaint/data/lang.dart';
import 'package:emupaint/data/line_art.dart';
import 'package:emupaint/data/palettes.dart';
import 'package:emupaint/engine/paint_surface.dart';
import 'package:emupaint/main.dart';
import 'package:emupaint/screens/gallery_screen.dart';
import 'package:emupaint/screens/picture_picker_screen.dart';
import 'package:emupaint/screens/studio_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class NoStore extends ArtworkStore {
  NoStore({this.seen = true});
  final bool seen;
  @override
  Future<bool> tourSeen() async => seen;
  @override
  Future<void> markTourSeen() async {}
  @override
  Future<List<Artwork>> list() async => [];
  @override
  Future<bool> load(String id, PaintSurface s) async => false;
  @override
  Future<bool> loadPalette(String id, PaintSurface p) async => false;
  @override
  Future<Map<String, String>> loadOptions(String id) async => {};
  @override
  Future<void> saveOptions(String id, Map<String, String> o) async {}
  @override
  Future<void> loadFilm(String id, Film film) async {}
  @override
  Future<void> saveFilm(String id, Film film) async {}
  @override
  Future<void> saveMode(String id, ArtMode mode) async {}
  @override
  Future<void> save(String id, PaintSurface s) async {}
  @override
  Future<void> savePalette(String id, PaintSurface p) async {}
}

final turkish = RegExp('[çğıöşüÇĞİÖŞÜ]');

/// Ekrandaki yazı, ipucu ve ekran okuyucu etiketlerinde Türkçe kalmamalı.
void expectEnglish(WidgetTester t, String where) {
  final seen = <String>[];
  for (final e in find.byType(Text, skipOffstage: false).evaluate()) {
    seen.add((e.widget as Text).data ?? '');
  }
  for (final e in find.byType(Tooltip, skipOffstage: false).evaluate()) {
    seen.add((e.widget as Tooltip).message ?? '');
  }
  for (final e in find.byType(Semantics, skipOffstage: false).evaluate()) {
    seen.add((e.widget as Semantics).properties.label ?? '');
  }
  expect(seen.where(turkish.hasMatch), isEmpty, reason: where);
}

void main() {
  test('kodda çevrilecek diye işaretli her metnin İngilizcesi var', () {
    final literal = RegExp(r"((?:'(?:[^'\\]|\\.)*'\s*)+)\.tr(?:With\(|\b)");
    final part = RegExp(r"'((?:[^'\\]|\\.)*)'");
    var n = 0;
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || f.path.endsWith('lang.dart')) continue;
      // yorumlardaki kesme işaretleri eşleşmeyi kaydırmasın
      final code = f.readAsStringSync().replaceAll(
        RegExp(r'(^|\s)//.*$', multiLine: true),
        '',
      );
      for (final m in literal.allMatches(code)) {
        final key = part.allMatches(m[1]!).map((p) => p[1]).join();
        n++;
        expect(english, contains(key), reason: f.path);
      }
    }
    expect(n, greaterThan(90));
  });

  test('renk, çizim, zemin ve mod adlarının İngilizcesi var', () {
    final names = [
      for (final s in TubeSet.all) ...[s.name, for (final t in s.tubes) t.name],
      for (final a in LineArt.all) a.name,
      for (final g in Ground.all) g.name,
      for (final g in ScratchTheme.all) g.name,
    ];
    expect(names.where((n) => !english.containsKey(n)), isEmpty);
    expect(english.values.where(turkish.hasMatch), isEmpty);
    for (final e in english.entries) {
      expect(e.value.contains('{}'), e.key.contains('{}'), reason: e.key);
    }
  });

  group('İngilizce ekranlar', () {
    setUp(() => Lang.forceTurkish = false);
    tearDown(() => Lang.forceTurkish = true);

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 3; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    for (final size in const [Size(320, 568), Size(820, 1180)]) {
      testWidgets('galeri ve çizim seçme $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final store = NoStore();
        await t.pumpWidget(
          EmuPaintApp(
            store: store,
            home: GalleryScreen(store: store),
          ),
        );
        await settle(t);
        expect(find.text('Coloring Book'), findsOneWidget);
        expectEnglish(t, 'galeri');
        await t.pumpWidget(
          EmuPaintApp(
            store: store,
            home: PicturePickerScreen(kind: ModeKind.numbers),
          ),
        );
        await settle(t);
        expectEnglish(t, 'çizim seçme');
      });

      for (final mode in const [
        ArtMode.free,
        ArtMode.coloring('kedi'),
        ArtMode.numbers('kedi'),
        ArtMode.steps('kedi'),
        ArtMode.mandala(),
        ArtMode.scratch(),
      ]) {
        testWidgets('stüdyo ${mode.kind.name} $size', (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final store = NoStore(seen: mode.kind != ModeKind.free);
          await t.pumpWidget(
            EmuPaintApp(
              store: store,
              home: StudioScreen(store: store, artworkId: 'x', mode: mode),
            ),
          );
          await settle(t);
          expectEnglish(t, 'stüdyo');
          while (find.text('Next').evaluate().isNotEmpty) {
            await t.tap(find.text('Next').last);
            await t.pump();
            await t.pump(const Duration(milliseconds: 600));
            expectEnglish(t, 'tur');
          }
          if (find.text('Start painting').evaluate().isNotEmpty) {
            await t.tap(find.text('Start painting'));
            await settle(t);
          }
          for (final tip in [
            'Paint set',
            'Drawing aids',
            'Save, share, help',
          ]) {
            if (find.byTooltip(tip).evaluate().isEmpty) continue;
            await t.tap(find.byTooltip(tip));
            await t.pump();
            await t.pump(const Duration(milliseconds: 500));
            expectEnglish(t, tip);
            await t.tapAt(const Offset(5, 30));
            await t.pump();
            await t.pump(const Duration(milliseconds: 500));
          }
        });
      }
    }
  });
}
