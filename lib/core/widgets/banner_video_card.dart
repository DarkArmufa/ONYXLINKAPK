import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../services/xonxy_soundtrack_service.dart';

/// Banner video di beranda: autoplay, loop, dan **bersuara** (bisa dibisukan).
///
/// Video memakai audio bawaan `assets/videos/banner.mp4`. Selama banner
/// berbunyi, BGM aplikasi dijeda sementara supaya tidak bertumpuk; BGM kembali
/// otomatis saat banner dibisukan atau halaman ditinggalkan.
class BannerVideoCard extends StatefulWidget {
  const BannerVideoCard({super.key});

  @override
  State<BannerVideoCard> createState() => _BannerVideoCardState();
}

class _BannerVideoCardState extends State<BannerVideoCard> {
  static const _prefKey = 'home_banner_muted';

  VideoPlayerController? _controller;
  bool _ready = false;
  bool _muted = false;
  bool _bgmPaused = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _muted = prefs.getBool(_prefKey) ?? false;
    } catch (_) {
      _muted = false;
    }

    final controller = VideoPlayerController.asset('assets/videos/banner.mp4');
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      await controller.setLooping(true);
      if (!mounted) return;
      await _syncAudio(controller);
      if (!mounted) return;
      await controller.play();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('Banner video gagal dimuat: $e');
      _resumeBgm();
    }
  }

  /// Atur volume video + jeda/lanjutkan BGM agar tidak saling menimpa.
  Future<void> _syncAudio(VideoPlayerController controller) async {
    try {
      await controller.setVolume(_muted ? 0.0 : 1.0);
    } catch (e) {
      debugPrint('Banner volume error: $e');
    }
    if (_muted) {
      _resumeBgm();
    } else {
      await _pauseBgm();
    }
  }

  Future<void> _pauseBgm() async {
    if (_bgmPaused) return;
    _bgmPaused = true;
    try {
      await XonxySoundtrackService.instance.enterMusicPage();
    } catch (e) {
      debugPrint('Banner BGM pause error: $e');
    }
  }

  void _resumeBgm() {
    if (!_bgmPaused) return;
    _bgmPaused = false;
    XonxySoundtrackService.instance.leaveMusicPage().catchError((Object e) {
      debugPrint('Banner BGM resume error: $e');
    });
  }

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    final controller = _controller;
    if (controller != null) await _syncAudio(controller);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, _muted);
    } catch (_) {}
  }

  @override
  void dispose() {
    _resumeBgm();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready =
        _ready && controller != null && controller.value.isInitialized;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Container(
        height: 220,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0xFF05070D),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ready)
              IgnorePointer(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.size.width,
                    height: controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              )
            else
              const Center(
                child: Icon(
                  Icons.image_not_supported_rounded,
                  color: Colors.white24,
                  size: 40,
                ),
              ),
            if (ready)
              Positioned(
                right: 10,
                top: 10,
                child: _SoundChip(muted: _muted, onTap: _toggleMute),
              ),
          ],
        ),
      ),
    );
  }
}

class _SoundChip extends StatelessWidget {
  const _SoundChip({required this.muted, required this.onTap});

  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(.55),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withOpacity(.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                color: Colors.white,
                size: 14,
              ),
              const SizedBox(width: 5),
              Text(
                muted ? 'BISU' : 'SUARA',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}