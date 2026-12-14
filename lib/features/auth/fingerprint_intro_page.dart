import 'dart:async';
import '../../core/widgets/theme_backdrop.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';

class FingerprintIntroPage extends StatefulWidget {
  final Widget nextPage;
  final String phase; // before_login | after_login
  final Duration duration;

  const FingerprintIntroPage({
    super.key,
    required this.nextPage,
    this.phase = 'before_login',
    this.duration = const Duration(seconds: 2),
  });

  @override
  State<FingerprintIntroPage> createState() => _FingerprintIntroPageState();
}

// Kontras khusus tema Majapahit: warna emas standar terlalu dekat dengan
// latar krem, sehingga ikon sidik jari dan indikator sulit dibaca.
// Hanya komponen verifikasi yang diberi tinta gelap; tema global tidak berubah.
class _FingerprintInk {
  static bool isMajapahit(AppThemePreset theme) =>
      theme.id == 'KERAJAAN_MAJAPAHIT';

  static Color main(AppThemePreset theme) => isMajapahit(theme)
      ? const Color(0xFF60330F) : theme.primary;

  static Color glow(AppThemePreset theme) => isMajapahit(theme)
      ? const Color(0xFF9B5615) : theme.secondary;

  static Color track(AppThemePreset theme) => isMajapahit(theme)
      ? const Color(0xFFBBA071) : theme.border.withOpacity(0.25);

  static Color disk(AppThemePreset theme) => isMajapahit(theme)
      ? const Color(0xFFFFF5DC) : theme.card.withOpacity(0.70);
}

class _FingerprintIntroPageState extends State<FingerprintIntroPage>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _scanCtrl;
  late final AnimationController _fadeCtrl;
  late final AnimationController _holdCtrl;
  late final Animation<double> _fade;
  Timer? _successTimer;
  bool _pressed = false;
  bool _completed = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic);
    _holdCtrl = AnimationController(vsync: this, duration: widget.duration);
    _holdCtrl.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted || _navigated) return;
      _scanCtrl.stop();
      setState(() {
        _completed = true;
        _pressed = false;
      });
      HapticFeedback.mediumImpact();
      _successTimer = Timer(const Duration(milliseconds: 420), _goNext);
    });
  }

  void _startHold() {
    if (!mounted || _completed || _navigated) return;
    setState(() => _pressed = true);
    _scanCtrl.repeat();
    _holdCtrl.forward(from: 0);
    HapticFeedback.selectionClick();
  }

  void _endHold() {
    if (!mounted || _completed || _navigated) return;
    _holdCtrl.stop();
    _holdCtrl.value = 0; // Lepas sebelum 2 detik = harus mengulang.
    _scanCtrl.stop();
    _scanCtrl.value = 0;
    setState(() => _pressed = false);
  }

  @override
  void dispose() {
    _successTimer?.cancel();
    _pulseCtrl.dispose();
    _scanCtrl.dispose();
    _fadeCtrl.dispose();
    _holdCtrl.dispose();
    super.dispose();
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final theme = AppThemeController.current;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          theme.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
      statusBarBrightness:
          theme.brightness == Brightness.dark ? Brightness.dark : Brightness.light,
    ));
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => widget.nextPage,
      transitionDuration: const Duration(milliseconds: 450),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        final ink = _FingerprintInk.main(theme);
        final isAfter = widget.phase == 'after_login';
        final title = isAfter ? 'Hampir Selesai' : 'VERIFIKASI SIDIK JARI';
        final subtitle = isAfter
            ? 'Tahan ikon sidik jari 2 detik untuk masuk ke X-ONXY.'
            : 'Tekan dan tahan ikon sidik jari selama 2 detik untuk melanjutkan.';
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              if (AppThemeHelper.isNebulaTheme)
                const Positioned.fill(child: ThemeBackdrop())
              else if (AppThemeHelper.isComicPopTheme)
                const Positioned.fill(child: ThemeBackdrop())
              else
                Positioned.fill(child: _AnimatedBackdrop(theme: theme, pulse: _pulseCtrl)),
              SafeArea(
                child: FadeTransition(
                  opacity: _fade,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: theme.card.withOpacity(0.72),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: theme.border.withOpacity(0.5)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.shield_rounded, color: ink, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    'X-ONXY Secure',
                                    style: TextStyle(
                                      color: theme.text,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Astral',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: ink.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: ink.withOpacity(0.58)),
                              ),
                              child: Text(
                                'HOLD 2s',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Listener menangani tahan sentuhan dengan durasi tepat 2 detik.
                      // Ini animasi UI, bukan pembaca biometrik perangkat.
                      Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (_) => _startHold(),
                        onPointerUp: (_) => _endHold(),
                        onPointerCancel: (_) => _endHold(),
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_pulseCtrl, _scanCtrl, _holdCtrl]),
                          builder: (_, __) => Transform.scale(
                            scale: 0.98 + (_pulseCtrl.value * 0.025) + (_pressed ? 0.012 : 0),
                            child: _FingerprintCore(
                              theme: theme,
                              scanValue: _scanCtrl.value,
                              progress: _holdCtrl.value,
                              pressed: _pressed,
                              completed: _completed,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 36),
                        child: Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.muted,
                            fontSize: 13,
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      AnimatedBuilder(
                        animation: _holdCtrl,
                        builder: (_, __) {
                          final remaining = (widget.duration.inMilliseconds *
                              (1 - _holdCtrl.value) / 1000).ceil();
                          return Column(
                            children: [
                              Text(
                                _completed
                                    ? 'BERHASIL • MEMBUKA...'
                                    : _pressed
                                        ? 'TAHAN • $remaining DETIK LAGI'
                                        : 'TEKAN & TAHAN 2 DETIK',
                                style: TextStyle(
                                  color: _completed ? theme.accentGreen : ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Astral',
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: 180,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: _holdCtrl.value,
                                    minHeight: 5,
                                    backgroundColor: _FingerprintInk.track(theme),
                                    valueColor: AlwaysStoppedAnimation<Color>(ink),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 26),
                        child: Text(
                          'Animasi pembukaan • Bukan autentikasi biometrik',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.muted.withOpacity(0.9),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedBackdrop extends StatelessWidget {
  final AppThemePreset theme;
  final AnimationController pulse;
  const _AnimatedBackdrop({required this.theme, required this.pulse});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (_, __) {
        final v = 0.85 + (pulse.value * 0.2);
        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.background,
                    Color.lerp(theme.background, theme.primary, 0.10)!,
                    Color.lerp(theme.background, theme.secondary, 0.12)!,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Positioned(
              top: -120,
              left: -80,
              child: Transform.scale(
                scale: v,
                child: _glowOrb(220, Color.lerp(theme.primary, Colors.white, 0.10)!.withOpacity(0.18)),
              ),
            ),
            Positioned(
              bottom: -130,
              right: -60,
              child: Transform.scale(
                scale: 1.08 - (pulse.value * 0.08),
                child: _glowOrb(260, theme.secondary.withOpacity(0.16)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _glowOrb(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      );
}

class _FingerprintCore extends StatelessWidget {
  final AppThemePreset theme;
  final double scanValue;
  final double progress;
  final bool pressed;
  final bool completed;
  const _FingerprintCore({
    required this.theme,
    required this.scanValue,
    required this.progress,
    required this.pressed,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    final primary = _FingerprintInk.main(theme);
    final secondary = _FingerprintInk.glow(theme);
    final majestic = _FingerprintInk.isMajapahit(theme);
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 246,
            height: 246,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 5,
              backgroundColor: _FingerprintInk.track(theme),
              valueColor: AlwaysStoppedAnimation<Color>(
                completed ? theme.accentGreen : primary,
              ),
            ),
          ),
          for (final item in [0.0, 0.14, 0.28])
            Container(
              width: 210 + (item * 100),
              height: 210 + (item * 100),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Color.lerp(primary, secondary, item)!.withOpacity(majestic ? 0.30 : 0.10),
                  width: majestic ? 1.8 : 1.2,
                ),
              ),
            ),
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _FingerprintInk.disk(theme),
              border: Border.all(
                color: primary.withOpacity(majestic ? 0.68 : 0.45),
                width: majestic ? 2.3 : 1.2,
              ),
              boxShadow: [
                BoxShadow(color: primary.withOpacity(majestic ? 0.28 : 0.20), blurRadius: 24, offset: const Offset(0, 10)),
              ],
            ),
          ),
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [primary.withOpacity(majestic ? 0.15 : 0.12), secondary.withOpacity(majestic ? 0.08 : 0.12)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          ShaderMask(
            shaderCallback: (rect) => LinearGradient(
              colors: [primary, secondary],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(rect),
            child: const Icon(
              Icons.fingerprint_rounded,
              color: Colors.white,
              size: 118,
            ),
          ),
          if (pressed)
            Positioned(
              top: 42 + (scanValue * 136),
              child: Container(
              width: 138,
              height: 5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    secondary.withOpacity(majestic ? 0.65 : 0.30),
                    secondary,
                    secondary.withOpacity(majestic ? 0.65 : 0.30),
                    Colors.transparent,
                  ],
                ),
                boxShadow: [
                  BoxShadow(color: secondary.withOpacity(majestic ? 0.70 : 0.45), blurRadius: 12, spreadRadius: 1),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _CircuitPainter(
                color: Color.lerp(primary, secondary, 0.35)!.withOpacity(majestic ? 0.55 : 0.28),
                progress: scanValue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingDots extends StatelessWidget {
  final AppThemePreset theme;
  final Animation<double> scan;
  const _LoadingDots({required this.theme, required this.scan});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scan,
      builder: (_, __) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            final t = ((scan.value * 3) - i).clamp(0.0, 1.0);
            final scale = 0.85 + (math.max(0.0, math.sin(t * math.pi)) * 0.35);
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.lerp(theme.primary, theme.secondary, i / 3)!.withOpacity(0.95),
                  boxShadow: [
                    BoxShadow(
                      color: Color.lerp(theme.primary, theme.secondary, i / 3)!.withOpacity(0.22),
                      blurRadius: 8,
                      spreadRadius: 1,
                    )
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _CircuitPainter extends CustomPainter {
  final Color color;
  final double progress;
  _CircuitPainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.50)
      ..lineTo(size.width * 0.24, size.height * 0.50)
      ..lineTo(size.width * 0.28, size.height * 0.40)
      ..lineTo(size.width * 0.37, size.height * 0.40)
      ..moveTo(size.width * 0.88, size.height * 0.55)
      ..lineTo(size.width * 0.76, size.height * 0.55)
      ..lineTo(size.width * 0.72, size.height * 0.66)
      ..lineTo(size.width * 0.61, size.height * 0.66)
      ..moveTo(size.width * 0.50, size.height * 0.12)
      ..lineTo(size.width * 0.50, size.height * 0.24)
      ..lineTo(size.width * 0.40, size.height * 0.28)
      ..lineTo(size.width * 0.40, size.height * 0.35)
      ..moveTo(size.width * 0.54, size.height * 0.88)
      ..lineTo(size.width * 0.54, size.height * 0.74)
      ..lineTo(size.width * 0.64, size.height * 0.71)
      ..lineTo(size.width * 0.64, size.height * 0.62);
    canvas.drawPath(path, p);

    final fill = Paint()..color = color.withOpacity(0.8);
    final points = <Offset>[
      Offset(size.width * 0.12, size.height * 0.50),
      Offset(size.width * 0.37, size.height * 0.40),
      Offset(size.width * 0.88, size.height * 0.55),
      Offset(size.width * 0.61, size.height * 0.66),
      Offset(size.width * 0.50, size.height * 0.12),
      Offset(size.width * 0.40, size.height * 0.35),
      Offset(size.width * 0.54, size.height * 0.88),
      Offset(size.width * 0.64, size.height * 0.62),
    ];
    for (int i = 0; i < points.length; i++) {
      final active = ((progress * points.length).floor() % points.length) == i;
      canvas.drawCircle(points[i], active ? 4.2 : 3.1, fill..color = active ? color.withOpacity(1) : color.withOpacity(0.6));
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
