import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'nebula_backdrop.dart';

class NebulaHoloDecor {
  static BoxDecoration panel({
    Color? color,
    double radius = 20,
    bool vivid = false,
    bool circle = false,
    bool dark = false,
  }) {
    final t = AppThemeController.current;
    final base = color ?? (dark ? const Color(0xFF121C33) : t.card);
    return BoxDecoration(
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.only(
        topLeft: Radius.circular(math.min(radius, 3.0)),
        topRight: Radius.circular(radius),
        bottomLeft: Radius.circular(radius),
        bottomRight: Radius.circular(math.min(radius, 3.0)),
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(base, t.primary, vivid ? .22 : .12)!,
          base.withOpacity(.92),
          Color.lerp(base, t.secondary, .12)!,
        ],
        stops: const [0, .47, 1],
      ),
      border: Border.all(color: t.primary.withOpacity(vivid ? .86 : .55)),
      boxShadow: [BoxShadow(
        color: t.primary.withOpacity(vivid ? .24 : .13),
        blurRadius: vivid ? 19 : 10,
      )],
    );
  }
}

/// Applies the hologram environment to existing feature routes.
class NebulaPageBody extends StatelessWidget {
  const NebulaPageBody({super.key, this.child, this.dark = false});
  final Widget? child;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (!NebulaMotion.themeOf(context).id.startsWith('NEBULA_')) {
      return child ?? const SizedBox.shrink();
    }
    return Stack(fit: StackFit.expand, children: [
      Positioned.fill(child: NebulaBackdrop(animated: dark, dark: dark)),
      if (child != null) child!,
    ]);
  }
}

/// Display-only frame. It leaves buttons, scrolling and semantics to the route.
class NebulaAtmosphereOverlay extends StatelessWidget {
  const NebulaAtmosphereOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = NebulaMotion.themeOf(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FramePainter(theme.primary, NebulaMotion.of(context),
            MediaQuery.viewPaddingOf(context)),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.color, this.phase, this.insets) : super(repaint: phase);

  final Color color;
  final Animation<double> phase;
  final EdgeInsets insets;

  @override
  void paint(Canvas canvas, Size size) {
    final top = insets.top + 5;
    final bottom = size.height - insets.bottom - 5;
    if (size.width < 38 || bottom - top < 38) return;
    final stroke = Paint()
      ..color = color.withOpacity(.76)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final point in [
      Offset(5, top), Offset(size.width - 5, top),
      Offset(5, bottom), Offset(size.width - 5, bottom),
    ]) {
      final dx = point.dx < size.width / 2 ? 1.0 : -1.0;
      final dy = point.dy == top ? 1.0 : -1.0;
      canvas.drawPath(Path()
        ..moveTo(point.dx, point.dy + 17 * dy)
        ..lineTo(point.dx, point.dy + 5 * dy)
        ..lineTo(point.dx + 5 * dx, point.dy)
        ..lineTo(point.dx + 17 * dx, point.dy), stroke);
    }
    final y = top + 14 + (bottom - top - 28) * phase.value;
    final track = Paint()..color = color.withOpacity(.15);
    for (final x in [5.0, size.width - 5]) {
      canvas.drawLine(Offset(x, top + 20), Offset(x, bottom - 20), track);
      canvas.drawLine(Offset(x, y - 12), Offset(x, y + 12), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _FramePainter old) =>
      old.color != color || old.phase != phase || old.insets != insets;
}

/// Rotating wireframe projected above a luminous emitter.
class NebulaProjection extends StatelessWidget {
  const NebulaProjection({super.key, this.size = 126});
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = NebulaMotion.themeOf(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _ProjectionPainter(theme, NebulaMotion.of(context)),
        ),
      ),
    );
  }
}

class _ProjectionPainter extends CustomPainter {
  _ProjectionPainter(this.theme, this.phase) : super(repaint: phase);

  final AppThemePreset theme;
  final Animation<double> phase;

  static const edges = <List<int>>[
    [0, 1], [0, 2], [0, 4], [1, 3], [1, 5], [2, 3],
    [2, 6], [3, 7], [4, 5], [4, 6], [5, 7], [6, 7],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final unit = size.shortestSide;
    final angle = phase.value * math.pi * 2;
    final base = Offset(size.width / 2, size.height * .82);
    final core = base.translate(0, unit * (-.42 + math.sin(angle * 2) * .045));
    final line = Paint()
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final beam = Path()
      ..moveTo(base.dx - unit * .34, base.dy)
      ..lineTo(core.dx - unit * .19, core.dy - unit * .24)
      ..lineTo(core.dx + unit * .19, core.dy - unit * .24)
      ..lineTo(base.dx + unit * .34, base.dy)
      ..close();
    canvas.drawPath(beam, Paint()..shader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [theme.primary.withOpacity(.34), theme.secondary.withOpacity(0)],
    ).createShader(beam.getBounds()));
    for (int i = 0; i < 3; i++) {
      line.color = theme.primary.withOpacity(.84 - i * .18);
      canvas.drawOval(Rect.fromCenter(center: base.translate(0, i * 3.5),
        width: unit * (.70 - i * .15), height: unit * (.18 - i * .035)), line);
    }

    final vertices = List.generate(8, (i) {
      final x = (i & 1) == 0 ? -1.0 : 1.0;
      final y = (i & 2) == 0 ? -1.0 : 1.0;
      final z = (i & 4) == 0 ? -1.0 : 1.0;
      final rx = x * math.cos(angle) + z * math.sin(angle);
      final rz = z * math.cos(angle) - x * math.sin(angle);
      final depth = rz * .92 + y * .39;
      final scale = unit * .15 / (1 + depth * .16);
      return core.translate(rx * scale, (y * .92 - rz * .39) * scale);
    });
    for (final edge in edges) {
      final a = vertices[edge.first];
      final b = vertices[edge.last];
      line.color = theme.primary.withOpacity(.30);
      line.strokeWidth = 4;
      canvas.drawLine(a, b, line);
      line.color = theme.secondary.withOpacity(.87);
      line.strokeWidth = 1.25;
      canvas.drawLine(a, b, line);
    }
    final scan = core.dy + (phase.value * 2 % 1 - .5) * unit * .52;
    line.color = theme.secondary.withOpacity(.60);
    canvas.drawLine(Offset(core.dx - unit * .25, scan),
      Offset(core.dx + unit * .25, scan), line);
  }

  @override
  bool shouldRepaint(covariant _ProjectionPainter old) =>
      old.theme != theme || old.phase != phase;
}

class NebulaModuleHeader extends StatelessWidget {
  const NebulaModuleHeader({super.key, required this.code, required this.title,
    required this.detail, this.projectionSize = 106});

  final String code;
  final String title;
  final String detail;
  final double projectionSize;

  @override
  Widget build(BuildContext context) {
    final t = NebulaMotion.themeOf(context);
    return Container(
      decoration: NebulaHoloDecor.panel(radius: 19, vivid: true, dark: true),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(code, style: TextStyle(color: t.secondary,
              fontFamily: 'monospace', fontSize: 10, letterSpacing: 1.15)),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 24,
              height: 1.05, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            Text(detail, style: const TextStyle(color: Color(0xFFB8C9E8), fontSize: 12)),
          ],
        )),
        NebulaProjection(size: projectionSize),
      ]),
    );
  }
}
