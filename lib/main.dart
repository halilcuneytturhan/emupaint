import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';

import 'data/artwork_store.dart';
import 'screens/gallery_screen.dart';
import 'screens/intro_screen.dart';
import 'widgets/studio_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Telefon ve tablet: her yön serbest (yatayda tuval ve palet yan yana).
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Wood.dark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(EmuPaintApp(store: ArtworkStore()));
}

class EmuPaintApp extends StatelessWidget {
  const EmuPaintApp({super.key, required this.store, this.home});
  final ArtworkStore store;

  /// Ana ekran yerine açılacak ekran (önizleme ve ekran görüntüleri için).
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Wood.accent,
      brightness: Brightness.dark,
      surface: const Color(0xFF33241A),
      primary: Wood.accent,
    );
    return MaterialApp(
      title: 'EmuPaint',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: Wood.dark,
        dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF3A1D0F)),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF3A1D0F),
          contentTextStyle: TextStyle(color: Wood.cream),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      home: home ?? _Start(store: store),
    );
  }
}

/// Açılış animasyonu, ardından galeri.
class _Start extends StatefulWidget {
  const _Start({required this.store});
  final ArtworkStore store;

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  bool _intro = true;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 420),
    child: _intro
        ? IntroScreen(onFinished: () => setState(() => _intro = false))
        : GalleryScreen(store: widget.store),
  );
}
