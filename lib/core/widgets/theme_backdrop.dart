import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../theme/app_theme.dart';
import 'modern_aurora_backdrop.dart';
import 'ramadan_backdrop.dart';

/// Latar aplikasi yang mengikuti tema aktif.
/// - Tema Ramadhan × Modern → latar Ramadhan (video + langit malam + lentera).
/// - Tema Crimson Noir      → aurora glass merah.
/// - Tema Konoha × Modern   → video Naruto (`naruto.mp4`) + poster.
///
/// Dipakai di root `main.dart` dan di setiap halaman lewat `ThemeBackdrop()`
/// agar seluruh layar memakai latar tema yang sama.
class ThemeBackdrop extends StatelessWidget {
  /// `false` = tanpa video (dipakai di dalam dialog / area kecil).
  final bool withVideo;

  /// Tema yang ingin digambar. `null` = tema yang sedang aktif.
  /// Dipakai halaman pemilih tema untuk menampilkan pratinjau latar.
  final AppThemePreset? preset;

  const ThemeBackdrop({super.key, this.withVideo = true, this.preset});

  @override
  Widget build(BuildContext context) {
    final t = preset ?? AppThemeController.current;
    if (t.id == AppThemes.ramadhanModern.id) {
      return RamadhanBackdropLayer(withVideo: withVideo, preset: t);
    }
    if (t.id == AppThemes.konohaModern.id) {
      return NarutoBackdropLayer(withVideo: withVideo, preset: t);
    }
    return ModernAuroraBackdrop(preset: t);
  }
}

/// Latar tema ketiga (Konoha × Modern): video `naruto.mp4` (loop, tanpa suara)
/// di atas poster `naruto_bg.jpg`, ditutup lapisan gelap oranye agar teks
/// tetap kontras. Satu decoder dipakai bersama seluruh halaman.
class NarutoBackdropLayer extends StatefulWidget {
  final bool withVideo;
  final AppThemePreset? preset;
  const NarutoBackdropLayer({super.key, this.withVideo = true, this.preset});

  @override
  State<NarutoBackdropLayer> createState() => _NarutoBackdropLayerState();
}

class _NarutoBackdropLayerState extends State<NarutoBackdropLayer> {
  static VideoPlayerController? _shared;
  static bool _sharedReady = false;
  static Future<void>? _boot;
  static int _listeners = 0;

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (!widget.withVideo) return;
    _listeners++;
    _ready = _sharedReady;
    _boot ??= _startVideo();
    _boot!.then((_) {
      if (mounted) setState(() => _ready = _sharedReady);
    });
  }

  static Future<void> _startVideo() async {
    try {
      final c = VideoPlayerController.asset('assets/videos/naruto.mp4');
      _shared = c;
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      _sharedReady = true;
    } catch (e) {
      debugPrint('Backdrop Konoha (video) dilewati: $e');
      _shared = null;
      _sharedReady = false;
    }
  }

  @override
  void dispose() {
    if (widget.withVideo) {
      _listeners--;
      if (_listeners <= 0) {
        _listeners = 0;
        _shared?.pause();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.preset ?? AppThemeController.current;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final video = _shared;

    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: t.background),
            // Poster Naruto: terlihat sebelum video siap / saat animasi dimatikan.
            Opacity(
              opacity: .62,
              child: Image.asset(
                'assets/images/naruto_bg.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            if (_ready && video != null && !reduceMotion)
              Opacity(
                opacity: .62,
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: video.value.size.width,
                    height: video.value.size.height,
                    child: VideoPlayer(video),
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    t.background.withOpacity(.80),
                    Color.lerp(t.background, t.primary, .14)!
                        .withOpacity(.55),
                    t.background.withOpacity(.86),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0.85, -0.85),
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      t.primary.withOpacity(.26),
                      t.primary.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Latar Ramadhan: video `ramadhan.mp4` (loop, tanpa suara) di atas lukisan
/// langit malam + bulan + lentera, dengan lapisan hijau zamrud tipis agar teks
/// tetap terbaca. Jika video gagal dimuat, lukisan tetap tampil.
///
/// Controller video dipakai bersama (satu decoder untuk seluruh aplikasi)
/// supaya membuka banyak halaman tidak menumpuk pemutar video.
class RamadhanBackdropLayer extends StatefulWidget {
  final bool withVideo;
  final AppThemePreset? preset;
  const RamadhanBackdropLayer({super.key, this.withVideo = true, this.preset});

  @override
  State<RamadhanBackdropLayer> createState() => _RamadhanBackdropLayerState();
}

class _RamadhanBackdropLayerState extends State<RamadhanBackdropLayer> {
  static VideoPlayerController? _shared;
  static bool _sharedReady = false;
  static Future<void>? _boot;
  static int _listeners = 0;

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (!widget.withVideo) return;
    _listeners++;
    _ready = _sharedReady;
    _boot ??= _startVideo();
    _boot!.then((_) {
      if (mounted) setState(() => _ready = _sharedReady);
    });
  }

  static Future<void> _startVideo() async {
    try {
      final c = VideoPlayerController.asset('assets/videos/ramadhan.mp4');
      _shared = c;
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      _sharedReady = true;
    } catch (e) {
      debugPrint('Backdrop Ramadhan (video) dilewati: $e');
      _shared = null;
      _sharedReady = false;
    }
  }

  @override
  void dispose() {
    if (widget.withVideo) {
      _listeners--;
      if (_listeners <= 0) {
        // Tidak ada lagi halaman yang memakai video: hentikan agar hemat daya.
        _listeners = 0;
        _shared?.pause();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.preset ?? AppThemeController.current;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final video = _shared;

    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const RamadanBackdrop(),
            // Foto latar Ramadhan (assets/images/ramadhanb.jpg).
            Opacity(
              opacity: .55,
              child: Image.asset(
                'assets/images/ramadhanb.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            if (_ready && video != null && !reduceMotion)
              Opacity(
                opacity: .60,
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: video.value.size.width,
                    height: video.value.size.height,
                    child: VideoPlayer(video),
                  ),
                ),
              ),
            // Lapisan zamrud agar konten tetap terbaca di atas video.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    t.background.withOpacity(.72),
                    Color.lerp(t.background, t.primary, .10)!
                        .withOpacity(.52),
                    t.background.withOpacity(.80),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            // Cahaya emas di sudut kanan atas, mengikuti aksen tema.
            Align(
              alignment: const Alignment(0.85, -0.85),
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      t.secondary.withOpacity(.22),
                      t.secondary.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
