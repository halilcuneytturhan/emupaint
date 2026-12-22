import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/film.dart';
import '../engine/paint_surface.dart';
import '../widgets/studio_widgets.dart';
import '../data/lang.dart';

/// Resmin yapılışını baştan sona oynatır ve hareketli resim olarak paylaşır.
class ReplayScreen extends StatefulWidget {
  const ReplayScreen({
    super.key,
    required this.frames,
    required this.last,
    required this.surface,
  });
  final List<Uint8List> frames;
  final Uint8List last; // bitmiş hali (PNG)
  final PaintSurface surface;

  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen> {
  int _i = 0;
  bool _playing = true, _making = false;
  Timer? _timer;

  int get _count => widget.frames.length + 1;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tick() {
    _timer?.cancel();
    if (!_playing) return;
    // az kareli film göz açıp kapayana kadar bitmesin
    final ms = (6000 / _count).clamp(60, 350).round();
    _timer = Timer(Duration(milliseconds: ms), () {
      if (!mounted) return;
      setState(() {
        if (_i < _count - 1) {
          _i++;
        } else {
          _playing = false;
        }
      });
      _tick();
    });
  }

  void _toggle() {
    setState(() {
      if (!_playing && _i == _count - 1) _i = 0;
      _playing = !_playing;
    });
    _tick();
  }

  Future<void> _share() async {
    setState(() {
      _making = true;
      _playing = false;
    });
    _timer?.cancel();
    try {
      final gif = await Film.gif(
        widget.frames,
        widget.surface,
        last: widget.last,
      );
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/emupaint_yapilis.gif');
      await f.writeAsBytes(gif);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: 'image/gif')],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hazırlanamadı, lütfen tekrar dene.'.tr)),
        );
      }
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.surface;
    final done = _i == _count - 1;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Wood.dark,
        foregroundColor: Wood.cream,
        title: Text('Yapılışını izle'.tr),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: Wood.frame, width: 8),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: AspectRatio(
                        aspectRatio: s.w / s.h,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              done ? widget.last : widget.frames[_i],
                              gaplessPlayback: true,
                              fit: BoxFit.fill,
                            ),
                            if (!done && s.overlay != null)
                              CustomPaint(painter: _LinesPainter(s)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton.filled(
                    tooltip: _playing ? 'Duraklat'.tr : 'Oynat'.tr,
                    onPressed: _toggle,
                    style: IconButton.styleFrom(
                      backgroundColor: Wood.accent,
                      foregroundColor: Wood.dark,
                    ),
                    icon: Icon(
                      _playing
                          ? Icons.pause_rounded
                          : done
                          ? Icons.replay_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      max: (_count - 1).toDouble(),
                      value: _i.toDouble(),
                      semanticFormatterCallback: (v) =>
                          'Kare {}'.trWith(v.round() + 1),
                      onChanged: (v) {
                        _timer?.cancel();
                        setState(() {
                          _playing = false;
                          _i = v.round();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: FilledButton.icon(
                onPressed: _making ? null : _share,
                icon: _making
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(
                  _making
                      ? 'Hazırlanıyor…'.tr
                      : 'Hareketli resim olarak paylaş'.tr,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Boyama kitabı çizgileri karelerde yoktur; üstüne çizilir.
class _LinesPainter extends CustomPainter {
  const _LinesPainter(this.s);
  final PaintSurface s;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / s.w, size.height / s.h);
    s.overlay?.paint(
      canvas,
      Size(s.w.toDouble(), s.h.toDouble()),
      export: true,
    );
  }

  @override
  bool shouldRepaint(_LinesPainter old) => old.s != s;
}
