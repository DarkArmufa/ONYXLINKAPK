import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// One clock for the backdrop, screen frame and all projections.
class NebulaMotion extends StatefulWidget {
  const NebulaMotion({super.key, required this.theme, required this.child});

  final AppThemePreset theme;
  final Widget child;

  static AppThemePreset themeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NebulaClock>()?.theme ??
      AppThemeController.current;

  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NebulaClock>()?.phase ??
      const AlwaysStoppedAnimation<double>(.23);

  @override
  State<NebulaMotion> createState() => _NebulaMotionState();
}

class _NebulaMotionState extends State<NebulaMotion>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
    value: .23,
  );

  void _syncMotion() {
    if (widget.theme.id.startsWith('NEBULA_') &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!_clock.isAnimating) _clock.repeat();
    } else {
      _clock.stop();
      _clock.value = .23;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant NebulaMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _NebulaClock(phase: _clock, theme: widget.theme, child: widget.child);
}

class _NebulaClock extends InheritedWidget {
  const _NebulaClock({required this.phase, required this.theme, required super.child});
  final Animation<double> phase;
  final AppThemePreset theme;

  @override
  bool updateShouldNotify(_NebulaClock oldWidget) =>
      phase != oldWidget.phase || theme != oldWidget.theme;
}

class NebulaBackdrop extends StatelessWidget {
  static const voidColor = Color(0xFF070B19);
  const NebulaBackdrop({super.key, this.animated = true, this.dark = false});
  final bool animated;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final theme = NebulaMotion.themeOf(context);
    final phase = animated
        ? NebulaMotion.of(context)
        : const AlwaysStoppedAnimation<double>(.23);
    final ground = dark ? voidColor : theme.background;
    final backdrop = IgnorePointer(
      child: Stack(fit: StackFit.expand, children: [
        ColoredBox(color: ground),
        const RepaintBoundary(
          child: Image(
            image: AssetImage('assets/images/bgholo.jpg'),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: _backgroundFallback,
          ),
        ),
        ColoredBox(color: ground.withOpacity(dark ? .34 : .73)),
        RepaintBoundary(
          child: CustomPaint(
            painter: _NebulaGrid(theme, phase, dark),
            child: const SizedBox.expand(),
          ),
        ),
      ]),
    );
    if (!dark) return backdrop;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: backdrop,
    );
  }
}

Widget _backgroundFallback(
  BuildContext context,
  Object error,
  StackTrace? stackTrace,
) => const SizedBox.expand();

class _NebulaGrid extends CustomPainter {
  _NebulaGrid(this.theme, this.phase, this.dark) : super(repaint: phase);

  final AppThemePreset theme;
  final Animation<double> phase;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final center = Offset(size.width * .72, size.height * .28);
    final paint = Paint()
      ..shader = RadialGradient(
        radius: .65,
        colors: [
          theme.primary.withOpacity(dark ? .16 : .08),
          theme.primary.withOpacity(0),
        ],
      ).createShader(Rect.fromCircle(
        center: center,
        radius: math.max(size.width, size.height) * .72,
      ));
    canvas.drawRect(rect, paint);
    paint.shader = null;

    final horizon = size.height * .42;
    final vanishing = Offset(size.width * .58, horizon);
    paint.color = theme.primary.withOpacity(.22);
    for (int i = -8; i <= 8; i++) {
      canvas.drawLine(vanishing,
        Offset(vanishing.dx + i * size.width / 5, size.height), paint);
    }
    final depth = size.height - horizon;
    for (int i = 0; i < 12; i++) {
      final step = (i + phase.value) / 12;
      paint.color = theme.primary.withOpacity(.34 * step);
      final y = horizon + depth * step * step;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    for (int i = 0; i < 27; i++) {
      final point = Offset(size.width * ((i * 37 % 103) / 103),
        horizon * ((i * 23 % 97) / 97));
      final pulse = .5 + .5 * math.sin((phase.value + i / 7) * math.pi * 2);
      paint.color = theme.secondary.withOpacity(.18 + pulse * .34);
      canvas.drawCircle(point, i % 5 == 0 ? 1.8 : .85, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NebulaGrid old) =>
      old.theme != theme || old.phase != phase || old.dark != dark;
}
