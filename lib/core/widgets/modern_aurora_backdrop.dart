import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Backdrop modern: aurora lembut yang bergerak pelan.
///
/// Dipakai oleh tema `MODERN_*` sebagai latar seluruh aplikasi dan
/// halaman dashboard. Semua efek dibuat dari `RadialGradient` di dalam
/// satu `AnimationController` agar ringan (tanpa blur/shader mahal).
class ModernAuroraBackdrop extends StatefulWidget {
  const ModernAuroraBackdrop({super.key, this.intensity = 1.0, this.preset});

  /// 0.0 – 1.6 : seberapa kuat warna aurora terlihat.
  final double intensity;

  /// Tema yang digambar; `null` = tema aktif.
  final AppThemePreset? preset;

  @override
  State<ModernAuroraBackdrop> createState() => _ModernAuroraBackdropState();
}

class _ModernAuroraBackdropState extends State<ModernAuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  );

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.preset ?? AppThemeController.current;
    final dark = t.brightness == Brightness.dark;
    final a = t.primary;
    final b = t.secondary;
    final base = t.background;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final p = _c.value;
          final rad = p * math.pi * 2;
          final k = widget.intensity.clamp(0.0, 1.6);

          return Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? [base, Color.lerp(base, a, .10)!, base]
                        : [base, Color.lerp(base, a, .07)!, base],
                  ),
                ),
              ),
              _blob(
                color: a,
                size: 460,
                dx: math.sin(rad) * 90 - 120,
                dy: math.cos(rad * .8) * 70 - 150,
                opacity: (dark ? .34 : .20) * k,
              ),
              _blob(
                color: b,
                size: 400,
                dx: math.cos(rad * .7) * 110 + 90,
                dy: math.sin(rad * .9) * 90 + 60,
                opacity: (dark ? .26 : .16) * k,
              ),
              _blob(
                color: t.accentPurple,
                size: 320,
                dx: math.sin(rad * 1.2) * 70,
                dy: math.cos(rad * 1.1) * 120 + 220,
                opacity: (dark ? .18 : .10) * k,
              ),
              // Grid halus supaya permukaan terasa premium, bukan flat.
              IgnorePointer(
                child: CustomPaint(
                  painter: _ModernGridPainter(
                    color: t.text.withOpacity(dark ? .045 : .035),
                  ),
                ),
              ),
              // Vignette lembut di tepi bawah.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        base.withOpacity(dark ? .55 : .28),
                      ],
                      stops: const [.62, 1.0],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _blob({
    required Color color,
    required double size,
    required double dx,
    required double dy,
    required double opacity,
  }) {
    return IgnorePointer(
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Align(
          alignment: Alignment.topLeft,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withOpacity(opacity),
                  color.withOpacity(opacity * .35),
                  color.withOpacity(0),
                ],
                stops: const [0.0, .55, 1.0],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModernGridPainter extends CustomPainter {
  _ModernGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const step = 44.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_ModernGridPainter oldDelegate) => oldDelegate.color != color;
}

/// Kartu kaca modern — dipakai layar yang ingin permukaan premium
/// tanpa mengubah struktur kontennya.
class ModernGlassCard extends StatelessWidget {
  const ModernGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 22,
    this.glow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    final dark = t.brightness == Brightness.dark;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [t.card.withOpacity(.92), Color.lerp(t.card, t.surface, .85)!]
              : [Colors.white, Color.lerp(Colors.white, t.primary, .035)!],
        ),
        border: Border.all(color: t.border.withOpacity(dark ? .85 : .7)),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: dark
                      ? Colors.black.withOpacity(.42)
                      : t.primary.withOpacity(.09),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// Judul seksi modern: label kecil + judul tebal + garis aksen pendek.
class ModernSectionTitle extends StatelessWidget {
  const ModernSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 26,
          margin: const EdgeInsets.only(right: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [t.primary, t.secondary],
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: t.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.3,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.muted, fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
