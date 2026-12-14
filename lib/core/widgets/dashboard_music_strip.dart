import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/xonxy_soundtrack_service.dart';

/// Kontrol musik supertipis khusus dashboard.
/// Icon play/pause beranimasi dan indikator gelombang mengikuti state audio.
class DashboardMusicStrip extends StatelessWidget {
  const DashboardMusicStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final service = XonxySoundtrackService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) => ValueListenableBuilder<AppThemePreset>(
        valueListenable: AppThemeController.instance,
        builder: (context, theme, _) {
          final playing = service.isPlaying;
          return Container(
            height: 35,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 3),
            padding: const EdgeInsets.only(left: 8, right: 3),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Color.lerp(theme.card, theme.primary, 0.14)!,
                Color.lerp(theme.card, theme.secondary, 0.10)!,
              ]),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.primary.withOpacity(0.28)),
            ),
            child: Row(children: [
              _MiniAudioBars(isPlaying: playing, primary: theme.primary, secondary: theme.secondary),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 230),
                  child: Text(
                    playing ? 'X-ONXY  •  Music ON · 30%' : 'X-ONXY  •  Music OFF',
                    key: ValueKey(playing),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: theme.text, fontSize: 10.5,
                        fontWeight: FontWeight.w800, fontFamily: 'Astral'),
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => service.togglePlayback(),
                child: SizedBox(
                  width: 31,
                  height: 29,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        key: ValueKey(playing),
                        size: 23,
                        color: theme.primary,
                      ),
                    ),
                  ),
                ),
              ),
              if (!playing)
                InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => service.hideMiniBar(),
                  child: SizedBox(width: 27, height: 29,
                      child: Icon(Icons.close_rounded, size: 17, color: theme.muted)),
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _MiniAudioBars extends StatefulWidget {
  final bool isPlaying;
  final Color primary;
  final Color secondary;
  const _MiniAudioBars({required this.isPlaying, required this.primary,
    required this.secondary});

  @override
  State<_MiniAudioBars> createState() => _MiniAudioBarsState();
}

class _MiniAudioBarsState extends State<_MiniAudioBars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    if (widget.isPlaying) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _MiniAudioBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
        _controller.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => SizedBox(
        width: 21,
        height: 19,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(4, (i) {
            final v = (math.sin((_controller.value * 2 * math.pi) + i) + 1) / 2;
            return Container(
              width: 3,
              height: widget.isPlaying ? 4 + (v * 15) : 4,
              decoration: BoxDecoration(
                color: i.isEven ? widget.primary : widget.secondary,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ),
    );
  }
}
