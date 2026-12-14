import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../accounts/theme_page.dart';
import 'spotify_music_player.dart';
import 'youtube_music_page.dart';
import '../../core/services/xonxy_soundtrack_service.dart';

/// Halaman musik tunggal yang dipanggil dari dashboard, tanpa mengganti route lain.
/// Kedua player tidak di-mount bersamaan sehingga audio tidak bertabrakan.
class MusikPage extends StatefulWidget {
  final dynamic sharedPlayer;
  final int? initialTrack;
  const MusikPage({super.key, this.sharedPlayer, this.initialTrack});

  @override
  State<MusikPage> createState() => _MusikPageState();
}

class _MusikPageState extends State<MusikPage> {
  bool _youtube = false;
  late final Future<void> _bgmPause;

  @override
  void initState() {
    super.initState();
    _bgmPause = XonxySoundtrackService.instance.enterMusicPage();
  }

  @override
  void dispose() {
    // Beri player yang di-unmount kesempatan mematikan suara sebelum BGM lanjut.
    unawaited(_bgmPause.then((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await XonxySoundtrackService.instance.leaveMusicPage();
    }));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, t, _) {
        final onPrimary = t.primary.computeLuminance() > .45
            ? const Color(0xFF10131A) : Colors.white;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border(bottom: BorderSide(color: t.border, width: 1)),
                ),
                child: Row(children: [
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: t.text, size: 19),
                  ),
                  Expanded(child: Container(
                    height: 43,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: t.border),
                    ),
                    child: Row(children: [
                      _switchButton(t, onPrimary, 'MUSIC', Icons.library_music_rounded, !_youtube, () => setState(() => _youtube = false)),
                      const SizedBox(width: 4),
                      _switchButton(t, onPrimary, 'YOUTUBE', Icons.play_circle_outline_rounded, _youtube, () => setState(() => _youtube = true)),
                    ]),
                  )),
                  IconButton(
                    tooltip: 'Ganti tema musik',
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThemePage())),
                    icon: Icon(Icons.palette_outlined, color: t.primary),
                  ),
                ]),
              ),
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(_youtube ? 'youtube' : 'spotify'),
                  child: _youtube
                      ? const MusicPage()
                      : const SpotifyMusicPlayer(sessionKey: 'xonxy_music', username: 'X-ONXY'),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _switchButton(AppThemePreset t, Color onPrimary, String text,
      IconData icon, bool active, VoidCallback action) {
    return Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: action,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 210),
        decoration: BoxDecoration(
          color: active ? t.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: active ? onPrimary : t.muted),
          const SizedBox(width: 5),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
              color: active ? onPrimary : t.text))),
        ]),
      ),
    ));
  }
}
