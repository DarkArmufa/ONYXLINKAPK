import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';
import '../../core/services/app_update.dart';
import '../dashboard/dashboard_page.dart';
import '../../core/widgets/theme_backdrop.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/services/xonxy_soundtrack_service.dart';

/// Plays the opening video, then shows the soundtrack intro.
class SplashScreen extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugNumber;
  final List<Map<String, dynamic>> listBugGroup;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;

  const SplashScreen({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.sessionKey,
    required this.listBug,
    List<Map<String, dynamic>>? listBugNumber,
    List<Map<String, dynamic>>? listBugGroup,
    required this.listDoos,
    required this.news,
  })  : listBugNumber = listBugNumber ?? listBug,
        listBugGroup = listBugGroup ?? const [];

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  final XonxySoundtrackService _soundtrack = XonxySoundtrackService.instance;
  late final AnimationController _vinylController;
  late final AnimationController _barsController;
  static const _openingVideoAsset = 'assets/videos/splash.mp4';
  VideoPlayerController? _openingVideo;
  bool _showOpening = true;
  bool _openingFailed = false;
  bool _openingCompleted = false;
  bool _playing = false;
  bool _soundReady = true;
  bool _entering = false;
  bool _muted = false;


  @override
  void initState() {
    super.initState();
    _vinylController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _barsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _soundtrack.addListener(_syncSoundtrackState);
    _syncSoundtrackState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_playOpeningVideo());
    });
  }

  Future<void> _playOpeningVideo() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      if (!mounted || !_showOpening) return;
      if (!manifest.listAssets().contains(_openingVideoAsset)) {
        _showOpeningError('splash.mp4 tidak tersedia');
        return;
      }
      const asset = _openingVideoAsset;
      final video = VideoPlayerController.asset(asset);
      _openingVideo = video;

      await video.initialize();
      if (!mounted || !_showOpening) return;
      await video.setLooping(false);
      if (!mounted || !_showOpening) return;
      setState(() {});
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_showOpening) return;
      video.addListener(_checkOpeningVideo);
      if (video.value.hasError) {
        _showOpeningError(video.value.errorDescription);
        return;
      }
      await video.play();
    } catch (error) {
      _showOpeningError(error);
    }
  }

  void _checkOpeningVideo() {
    final value = _openingVideo?.value;
    if (value == null || !_showOpening) return;
    if (value.hasError) {
      _showOpeningError(value.errorDescription);
    } else if (value.isInitialized &&
        value.duration > Duration.zero &&
        (value.isCompleted ||
            (!value.isPlaying && value.position >= value.duration))) {
      _openingCompleted = true;
      _showSoundtrackIntro();
    }
  }

  void _showOpeningError(Object? error) {
    if (!mounted || !_showOpening || _openingFailed) return;
    debugPrint('X-ONXY opening video: $error');
    setState(() => _openingFailed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _showOpening) unawaited(_releaseOpeningVideo());
    });
  }

  void _showSoundtrackIntro({bool skip = false}) {
    if (!mounted || !_showOpening ||
        (!skip && !_openingCompleted && !_openingFailed)) return;
    setState(() => _showOpening = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_startSoundtrack());
    });
  }

  Future<void> _releaseOpeningVideo() async {
    final video = _openingVideo;
    _openingVideo = null;
    if (video == null) return;
    video.removeListener(_checkOpeningVideo);
    try {
      await video.dispose();
    } catch (error) {
      debugPrint('X-ONXY opening video dispose: $error');
    }
  }

  Future<void> _startSoundtrack() async {
    await _releaseOpeningVideo();
    if (!mounted || _entering) return;
    await _soundtrack.setIntroVolume();
    if (!mounted || _entering) return;
    await _soundtrack.start();
  }

  void _syncSoundtrackState() {
    if (!mounted) return;
    final nowPlaying = _soundtrack.isPlaying;
    final nowReady = _soundtrack.isReady;
    final nowMuted = _soundtrack.isMuted;
    if (_playing != nowPlaying || _soundReady != nowReady || _muted != nowMuted) {
      setState(() {
        _playing = nowPlaying;
        _soundReady = nowReady;
        _muted = nowMuted;
      });
    }
    if (nowPlaying) {
      if (!_vinylController.isAnimating) _vinylController.repeat();
      if (!_barsController.isAnimating) _barsController.repeat();
    } else {
      _vinylController.stop();
      _barsController.stop();
    }
  }

  Future<void> _togglePlayback() async {
    if (_entering) return;
    await _soundtrack.togglePlayback();
  }

  Future<void> _toggleMute() async {
    if (_entering) return;
    await _soundtrack.toggleMute();
  }

  Future<void> _enterDashboard() async {
    if (_entering) return;
    setState(() => _entering = true);
    // Turunkan volume ke 30% tanpa menghentikan atau mengulang musik.
    await _soundtrack.setBackgroundVolume();
    if (!mounted) return;
    // Preserve the original update prompt before entering the dashboard.
    try {
      await XonxyAppUpdate.showIfNeeded(context);
    } catch (error) {
      debugPrint('X-ONXY update prompt: $error');
    }
    if (!mounted) return;
    // pushAndRemoveUntil: hapus seluruh route stack (login, splash, dll.)
    // supaya tombol back HP tidak bisa balik ke halaman sebelumnya.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => DashboardPage(
          username: widget.username,
          password: widget.password,
          role: widget.role,
          expiredDate: widget.expiredDate,
          sessionKey: widget.sessionKey,
          listBug: widget.listBug,
          listBugNumber: widget.listBugNumber,
          listBugGroup: widget.listBugGroup,
          listDoos: widget.listDoos,
          news: widget.news,
        ),
      ),
      (_) => false, // hapus semua route sebelumnya
    );
  }

  @override
  void dispose() {
    unawaited(_releaseOpeningVideo());
    _soundtrack.removeListener(_syncSoundtrackState);
    _vinylController.dispose();
    _barsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        if (_showOpening) {
          return PopScope(
            canPop: false,
            child: _buildOpening(theme),
          );
        }
        final accent = theme.primary;
        final secondary = theme.secondary;
        final canvas = Color.lerp(const Color(0xFF090912), accent, 0.11)!;
        final surface = Color.lerp(const Color(0xFF171820), accent, 0.07)!;
        final Color outline = Colors.white.withOpacity(0.11);
        final Color textMuted = Colors.white.withOpacity(0.56);
        final diameter =
            (MediaQuery.of(context).size.width - 100).clamp(210.0, 292.0).toDouble();

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: canvas,
            systemNavigationBarIconBrightness: Brightness.light,
          ),
          child: Scaffold(
            backgroundColor: const Color(0xD9141A27),
            body: NebulaPageBody(child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, 0.17),
                        radius: 1.2,
                        colors: [
                          Color.lerp(canvas, accent, 0.23)!,
                          canvas,
                          const Color(0xFF07070E),
                        ],
                        stops: const [0.0, 0.62, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _StarsPainter(accent: secondary.withOpacity(0.43)),
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 490),
                              child: Column(
                                children: [
                                  _brandHeader(accent, secondary, surface, outline),
                                  const SizedBox(height: 18),
                                  _titlePanel(accent, surface, outline, textMuted),
                                  const SizedBox(height: 18),
                                  _turntable(diameter, accent, secondary, surface, outline),
                                  const SizedBox(height: 18),
                                  _trackPanel(accent, secondary, surface, outline, textMuted),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      _dashboardButton(accent, secondary, canvas),
                    ],
                  ),
                ),
              ],
            )),
          ),
        );
      },
    );
  }

  Widget _buildOpening(AppThemePreset theme) {
    final video = _openingVideo;
    final canShowVideo = !_openingFailed &&
        video != null && video.value.isInitialized;
    final nebula = AppThemeHelper.isNebulaTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: canShowVideo ? Colors.black : AppThemeController.current.background,
        body: Stack(fit: StackFit.expand, children: [
          if (canShowVideo && video != null)
            Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: video.value.size.width,
                  height: video.value.size.height,
                  child: VideoPlayer(video),
                ),
              ),
            )
          else ...[
            if (nebula)
              const ThemeBackdrop()
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [theme.primary.withOpacity(.24), AppThemeController.current.background],
                  ),
                ),
              ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _brandLogo(size: 96, accent: theme.primary, secondary: theme.secondary),
                    const SizedBox(height: 24),
                    const Text(
                      'X-ONXY',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 38,
                        fontWeight: FontWeight.w900, letterSpacing: 3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _openingFailed ? 'Video pembuka tidak tersedia' : 'Selamat datang',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFB8C9E8), fontSize: 14),
                    ),
                    if (!_openingFailed) ...[
                      const SizedBox(height: 26),
                      SizedBox(
                        width: 96,
                        child: LinearProgressIndicator(
                          color: theme.secondary,
                          backgroundColor: theme.primary.withOpacity(.22),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ],
          // Video selesai otomatis, atau pengguna dapat memilih SKIP.
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 14, 0),
                child: TextButton.icon(
                  onPressed: () => _showSoundtrackIntro(skip: true),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xE60A1020),
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    side: BorderSide(color: theme.secondary.withOpacity(.64)),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.skip_next_rounded, size: 19),
                  label: const Text('SKIP'),
                ),
              ),
            ),
          ),
          if (_openingFailed)
            Positioned(
              bottom: 0,
              left: 24,
              right: 24,
              child: SafeArea(
                minimum: const EdgeInsets.only(bottom: 20),
                child: FilledButton.icon(
                  onPressed: _showSoundtrackIntro,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('LANJUT'),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _brandHeader(Color accent, Color secondary, Color surface, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: surface.withOpacity(0.94),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          _brandLogo(size: 52, accent: accent, secondary: secondary),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('X-ONXY AUDIO',
                  style: TextStyle(color: Colors.white, fontSize: 15,
                    fontWeight: FontWeight.w900, fontFamily: 'Astral',
                    letterSpacing: 0.6, fontStyle: FontStyle.italic)),
                SizedBox(height: 3),
                Text('MUSIC ENGINE',
                  style: TextStyle(color: Color(0xFFAAA9BB), fontSize: 10,
                    fontWeight: FontWeight.w800, fontFamily: 'Astral',
                    letterSpacing: 1.6)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: _muted ? 'Aktifkan suara' : 'Bisukan suara',
            child: InkWell(
              onTap: _toggleMute,
              borderRadius: BorderRadius.circular(40),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: accent.withOpacity(0.68)),
                ),
                child: Row(
                  children: [
                    Icon(_muted ? Icons.volume_off_rounded : Icons.graphic_eq_rounded,
                      size: 14, color: accent),
                    const SizedBox(width: 4),
                    Text(_muted ? 'MUTE' : 'STEREO',
                      style: const TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w900, fontSize: 10,
                        fontFamily: 'Astral')),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _titlePanel(Color accent, Color surface, Color border, Color muted) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: surface.withOpacity(0.91),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 9),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: accent.withOpacity(0.24), blurRadius: 18)],
            ),
            child: const Text('X-ONXY SOUNDTRACK',
              style: TextStyle(color: Colors.white, fontSize: 11,
                fontWeight: FontWeight.w900, letterSpacing: 1.25,
                fontFamily: 'Astral')),
          ),
          const SizedBox(height: 20),
          const Text('DENGARKAN MUSIK',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 25,
              fontWeight: FontWeight.w900, fontStyle: FontStyle.italic,
              fontFamily: 'Astral', letterSpacing: 0.5)),
          const SizedBox(height: 11),
          Text('Soundtrack X-ONXY tetap menemani saat menjelajahi aplikasi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12.5, height: 1.55,
              fontFamily: 'Astral')),
        ],
      ),
    );
  }

  Widget _turntable(double diameter, Color accent, Color secondary,
      Color surface, Color outline) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 21, horizontal: 11),
      decoration: BoxDecoration(
        color: surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: outline),
        boxShadow: [
          BoxShadow(color: accent.withOpacity(0.12), blurRadius: 32, spreadRadius: 1),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: diameter,
            height: diameter,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RotationTransition(
                  turns: _vinylController,
                  child: CustomPaint(
                    size: Size.square(diameter),
                    painter: _RecordPainter(primary: accent, secondary: secondary),
                    child: SizedBox.square(
                      dimension: diameter,
                      child: Center(
                        child: _brandLogo(
                          size: diameter * 0.40,
                          accent: accent,
                          secondary: secondary,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(child: IgnorePointer(
                  child: CustomPaint(painter: _TonearmPainter(accent: accent)),
                )),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(
                color: _playing ? const Color(0xFF49E2A4) : Colors.white38,
                shape: BoxShape.circle)),
              const SizedBox(width: 7),
              Text(_playing ? '33 1/3 RPM  •  PLAYING' : '33 1/3 RPM  •  PAUSED',
                style: TextStyle(color: _playing
                  ? const Color(0xFF6CE8B9) : Colors.white54,
                  fontSize: 10, fontWeight: FontWeight.w800,
                  fontFamily: 'Astral', letterSpacing: 0.5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _trackPanel(Color accent, Color secondary,
      Color surface, Color outline, Color muted) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 18),
      decoration: BoxDecoration(
        color: surface.withOpacity(0.91),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: outline),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 7, height: 7,
                decoration: BoxDecoration(shape: BoxShape.circle,
                  color: _playing ? const Color(0xFF49E2A4) : muted)),
              const SizedBox(width: 8),
              Text(_soundReady
                ? (_playing ? 'SEDANG DIPUTAR' : 'MUSIK DIJEDA')
                : 'MUSIK BELUM TERSEDIA',
                style: TextStyle(color: muted, letterSpacing: 1.8,
                  fontSize: 10, fontWeight: FontWeight.w900,
                  fontFamily: 'Astral')),
            ],
          ),
          const SizedBox(height: 10),
          const Text('X-ONXY',
            style: TextStyle(color: Colors.white,
              fontFamily: 'Astral', fontStyle: FontStyle.italic,
              fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('X-ONXY OPENING TRACK',
            style: TextStyle(color: muted, fontSize: 10,
              fontFamily: 'Astral', fontWeight: FontWeight.w700,
              letterSpacing: 1.2)),
          const SizedBox(height: 17),
          Container(
            height: 64,
            width: double.infinity,
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.57),
              borderRadius: BorderRadius.circular(17)),
            child: Center(child: AnimatedBuilder(
              animation: _barsController,
              builder: (_, __) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(19, (index) {
                  final raw = math.sin(index * 0.85 +
                      _barsController.value * math.pi * 4).abs();
                  final extra = _playing ? (raw * 24) : 3.0;
                  final height = 8.0 + (index % 4) * 3 + extra;
                  return Container(
                    width: 4,
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 2.2),
                    decoration: BoxDecoration(
                      color: Color.lerp(accent, secondary, index / 18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              ),
            )),
          ),
          const SizedBox(height: 11),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
              tooltip: _playing ? 'Jeda musik' : 'Putar musik',
              onPressed: _togglePlayback,
              icon: Icon(_playing ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_fill_rounded, color: accent, size: 40),
            ),
            const SizedBox(width: 10),
            Text(_soundReady ? (_playing ? 'Jeda' : 'Putar') : 'Coba Putar',
              style: TextStyle(color: Colors.white.withOpacity(0.75),
                fontWeight: FontWeight.w800, fontSize: 12,
                fontFamily: 'Astral')),
          ]),
          if (!_soundReady) ...[
            const SizedBox(height: 4),
            Text('Periksa assets/${XonxySoundtrackService.instance.soundtrackAsset} di proyek.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 10)),
          ],
        ],
      ),
    );
  }

  Widget _dashboardButton(Color accent, Color secondary, Color canvas) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 17),
      decoration: BoxDecoration(
        color: canvas,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.24), blurRadius: 20)],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 490),
          child: SizedBox(
            width: double.infinity,
            height: 60,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [accent, secondary]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: accent.withOpacity(0.25),
                  blurRadius: 15, offset: const Offset(0, 5))],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _entering ? null : _enterDashboard,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 17),
                    child: Row(
                      children: [
                        const Icon(Icons.rocket_launch_rounded,
                          color: Colors.white, size: 25),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('MASUK DASHBOARD',
                          style: TextStyle(fontSize: 14, color: Colors.white,
                            fontWeight: FontWeight.w900, fontFamily: 'Astral',
                            letterSpacing: 0.3))),
                        if (_entering)
                          const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.4))
                        else
                          const Icon(Icons.arrow_forward_rounded,
                            color: Colors.white, size: 23),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandLogo({required double size, required Color accent,
    required Color secondary}) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(math.max(2, size * 0.025)),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [accent, secondary]),
        boxShadow: [
          BoxShadow(color: accent.withOpacity(0.19), blurRadius: 14),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/images/xonxy_music_cover.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFF121521),
              alignment: Alignment.center,
              child: Text('X', style: TextStyle(color: Colors.white,
                fontSize: size * 0.44, fontWeight: FontWeight.w900,
                fontFamily: 'Astral')),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  const _RecordPainter({required this.primary, required this.secondary});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.47;
    canvas.drawCircle(center, radius, Paint()
      ..shader = const RadialGradient(colors: [
        Color(0xFF17191F), Color(0xFF020307), Color(0xFF171920), Color(0xFF030307)
      ], stops: [0, 0.45, 0.73, 1]).createShader(Rect.fromCircle(center: center, radius: radius)));
    final groovePaint = Paint()
      ..color = Colors.white.withOpacity(0.095)
      ..strokeWidth = 0.85
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 10; i++) {
      canvas.drawCircle(center, radius * (0.39 + i * 0.058), groovePaint);
    }
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = primary.withOpacity(0.35));
    canvas.drawCircle(center, radius * 0.29, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..color = secondary.withOpacity(0.45));
  }

  @override
  bool shouldRepaint(covariant _RecordPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

class _TonearmPainter extends CustomPainter {
  final Color accent;
  const _TonearmPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(size.width * 0.82, size.height * 0.12);
    final b = Offset(size.width * 0.88, size.height * 0.19);
    final c = Offset(size.width * 0.98, size.height * 0.49);
    canvas.drawLine(a, b, Paint()
      ..color = const Color(0xFFE8E8F3)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(b, c, Paint()
      ..color = const Color(0xFFC6C8D1)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round);
    canvas.drawCircle(a, 9, Paint()..color = Colors.white70);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.55);
    canvas.drawRRect(RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -13, 22, 26),
      const Radius.circular(4)), Paint()..color = accent);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _StarsPainter extends CustomPainter {
  final Color accent;
  const _StarsPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(18);
    for (var i = 0; i < 65; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final r = 0.4 + random.nextDouble() * 1.3;
      canvas.drawCircle(Offset(x, y), r, Paint()
        ..color = (i % 3 == 0 ? accent : Colors.white).withOpacity(0.13));
    }
  }

  @override
  bool shouldRepaint(covariant _StarsPainter oldDelegate) => oldDelegate.accent != accent;
}
