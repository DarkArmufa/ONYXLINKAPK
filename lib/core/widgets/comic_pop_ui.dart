import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Static comic print texture. Pointer-transparent and cheap to repaint.
/// It is rendered ONLY for Comic Pop; other user themes remain untouched.
class ComicPopBackdrop extends StatelessWidget {
  const ComicPopBackdrop({super.key});
  @override
  Widget build(BuildContext context) {
    // The video is rendered once underneath the app, not once per page.
    // Keep a translucent wash so Naruto's animated background remains visible.
    if (AppThemeHelper.isRamadanTheme) {
      // The animated Ramadan backdrop is already mounted under Navigator.
      return const SizedBox.expand();
    }
    if (AppThemeHelper.isNarutoTheme) {
      return const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x22070A11), Color(0x330B1020)],
            ),
          ),
        ),
      );
    }
    final isV2 = AppThemeHelper.isComicV2;
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xFFF8F7F1)),
          if (isV2)
            const CustomPaint(painter: _ComicPopPainter()),
          if (isV2)
            const CustomPaint(painter: _ComicV2InkPainter()),
        ]),
      ),
    );
  }
}

Widget _comicImageFallback(BuildContext context, Object error, StackTrace? stackTrace) {
  return const ColoredBox(color: Color(0xFFF8F7F1));
}

/// Cheap halftone texture clipped inside comic cards, away from text.
class ComicPopCornerPainter extends CustomPainter {
  const ComicPopCornerPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = const Color(0xFF191919).withOpacity(.13);
    for (double y = 0; y <= size.height; y += 10) {
      for (double x = 0; x <= size.width; x += 10) {
        if (x > size.width * .60 && y < size.height * .48) {
          final near = (x - size.width * .60) / (size.width * .40);
          canvas.drawCircle(Offset(x, y), .45 + near * 1.4, ink);
        }
      }
    }
    final yellow = Paint()..color = const Color(0xFFFFD536);
    final border = Paint()..color = const Color(0xFF191919)..style = PaintingStyle.stroke..strokeWidth = 1.6;
    final r = Path()
      ..moveTo(size.width - 54, size.height)
      ..lineTo(size.width, size.height - 34)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(r, yellow);
    canvas.drawPath(r, border);
  }
  @override
  bool shouldRepaint(covariant ComicPopCornerPainter oldDelegate) => false;
}

class _ComicPopPainter extends CustomPainter {
  const _ComicPopPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = const Color(0xFF191919).withOpacity(.055);
    // Sparse dots around edges; central content stays readable.
    for (double y = 13; y < size.height; y += 23) {
      for (double x = 13; x < size.width; x += 23) {
        if (x < 65 || x > size.width - 65 || y < 82) {
          canvas.drawCircle(Offset(x, y), 1.25, ink);
        }
      }
    }
    final red = Paint()..color = const Color(0xFF2D7CFF).withOpacity(.085);
    final yellow = Paint()..color = const Color(0xFFFFD536).withOpacity(.20);
    canvas.drawCircle(Offset(size.width + 48, 65), 136, yellow);
    canvas.drawCircle(Offset(-70, size.height * .64), 115, red);
    final line = Paint()..color = const Color(0xFF191919).withOpacity(.04)..strokeWidth = 1.4;
    for (double i = -size.height; i < size.width; i += 65) {
      canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), line);
    }
    // Small comic burst behind top corner.
    final burst = Paint()..color = const Color(0xFFFFD536).withOpacity(.24)
      ..strokeWidth = 2.8..strokeCap = StrokeCap.round;
    for (int i = 0; i < 7; ++i) {
      final a = (i / 7) * math.pi * 2;
      final cx = size.width - 30.0;
      canvas.drawLine(Offset(cx + math.cos(a) * 30, 35 + math.sin(a) * 30),
        Offset(cx + math.cos(a) * 44, 35 + math.sin(a) * 44), burst);
    }
  }
  @override
  bool shouldRepaint(covariant _ComicPopPainter oldDelegate) => false;
}


/// Comic V2 adds stronger halftone bursts near edges without covering text.
class _ComicV2InkPainter extends CustomPainter {
  const _ComicV2InkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final red = Paint()..color = const Color(0xFF2D7CFF).withOpacity(.16);
    final yellow = Paint()..color = const Color(0xFFFFDE2E).withOpacity(.40);
    final ink = Paint()..color = const Color(0xFF111111).withOpacity(.10);
    final corner = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width - 115, 0)
      ..lineTo(size.width, 160)
      ..close();
    canvas.drawPath(corner, yellow);
    for (double y = 14; y < size.height * .24; y += 12) {
      for (double x = size.width * .69; x < size.width; x += 12) {
        canvas.drawCircle(Offset(x, y), 1.5, ink);
      }
    }
    for (double i = 0; i < 5; i++) {
      final double a = (i - 2) * .17;
      final origin = Offset(size.width - 15, 42);
      canvas.drawLine(origin + Offset(-30, 0),
        origin + Offset(-72 - 16 * (i % 2), (i - 2) * 14 + a * 15),
        Paint()..color = red.color..strokeWidth = 3.0..strokeCap = StrokeCap.round);
    }
  }
  @override
  bool shouldRepaint(covariant _ComicV2InkPainter oldDelegate) => false;
}

/// Section title with comic stripe, used on the main dashboard pages.
class ComicPopHeading extends StatelessWidget {
  const ComicPopHeading({super.key, required this.title, this.subtitle, this.icon = Icons.bolt_rounded});
  final String title;
  final String? subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    final pop = AppThemeHelper.isComicPopTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Container(width: 42, height: 42,
          decoration: BoxDecoration(color: AppThemeHelper.isNarutoTheme ? t.surface : (pop ? t.secondary : t.primary),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: pop ? t.border : t.primary.withOpacity(.4), width: pop ? 2.3 : 1),
            boxShadow: pop ? [const BoxShadow(color: Color(0xFF191919), offset: Offset(3, 3))] : null),
          child: Icon(icon, size: 21, color: pop ? t.text : Colors.white)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w900, fontSize: 19, color: t.text)),
          if (subtitle != null) Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w500, fontSize: 11, color: t.muted)),
        ])),
      ]),
    );
  }
}
