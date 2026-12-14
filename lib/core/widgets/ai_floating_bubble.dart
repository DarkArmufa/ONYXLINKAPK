import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/media/ai_gelombang_page.dart';
import '../theme/app_theme.dart';

/// Navigator root untuk bubble AI di atas halaman, bukan bagian navigasi.
final GlobalKey<NavigatorState> xonxyFloatingNavigatorKey =
    GlobalKey<NavigatorState>();

/// Status gelembung hanya berlaku selama sesi login saat ini.
/// Setelah digeser ke area bawah, gelembung hilang sampai login berikutnya.
class XonxyFloatingAiSession {
  XonxyFloatingAiSession._();

  static final ValueNotifier<String?> activeSession = ValueNotifier<String?>(
    null,
  );
  static final ValueNotifier<bool> dismissed = ValueNotifier<bool>(false);

  static void startSession(String sessionKey) {
    dismissed.value = false;
    activeSession.value = sessionKey;
  }

  static void hideBubble() => dismissed.value = true;

  static void endSession() {
    activeSession.value = null;
    dismissed.value = false;
  }
}

/// Gelembung avatar melayang: drag mengikuti jari, ketuk membuka pop-up.
/// Seret ke area bawah layar untuk menyembunyikan selama sesi login.
class XonxyFloatingAiBubble extends StatefulWidget {
  const XonxyFloatingAiBubble({super.key});

  @override
  State<XonxyFloatingAiBubble> createState() => _XonxyFloatingAiBubbleState();
}

// ─── Mini Wave Painter (sama dengan ai_gelombang_page) ─────────────────────
class _BubbleWavePainter extends CustomPainter {
  final double phase;
  final Color color;
  _BubbleWavePainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 2; i++) {
      final path = Path();
      for (double x = 0; x <= size.width; x += 2) {
        final y =
            size.height / 2 + math.sin((x / 9) + phase + (i * 1.6)) * (3.5 - i);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint..color = color.withOpacity(1 - (i * .30)));
    }
  }

  @override
  bool shouldRepaint(covariant _BubbleWavePainter old) =>
      old.phase != phase || old.color != color;
}

class _XonxyFloatingAiBubbleState extends State<XonxyFloatingAiBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  static const double _size = 54;
  static const double _margin = 8;
  static const double _dropZoneHeight = 76;
  Offset? _position;
  // Listener menerima satu pointer secara langsung tanpa menunggu pan/tap
  // memenangkan gesture arena (yang sebelumnya terasa perlu dua kali sentuh).
  final GlobalKey _bubbleSurfaceKey = GlobalKey();
  int? _activePointer;
  Offset? _fingerOffset;
  Offset? _touchStart;
  double _dragStartY = 0;
  bool _isDragging = false;
  bool _popupOpen = false;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  Future<void> _openChat(String sessionKey) async {
    if (_popupOpen || sessionKey.isEmpty) return;
    final navigatorContext = xonxyFloatingNavigatorKey.currentContext;
    if (navigatorContext == null) return;
    setState(() => _popupOpen = true);
    try {
      await showDialog<void>(
        context: navigatorContext,
        barrierDismissible: true,
        builder: (_) =>
            AiGelombangPage(sessionKey: sessionKey, popupOnly: true),
      );
    } finally {
      if (mounted) setState(() => _popupOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: XonxyFloatingAiSession.activeSession,
      builder: (context, sessionKey, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: XonxyFloatingAiSession.dismissed,
          builder: (context, hidden, _) {
            if (hidden ||
                sessionKey == null ||
                sessionKey.isEmpty ||
                _popupOpen) {
              return const SizedBox.shrink();
            }
            return SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final maxX = math.max(
                    _margin,
                    bounds.maxWidth - _size - _margin,
                  );
                  final maxY = math.max(
                    _margin,
                    bounds.maxHeight - _size - _margin - 86,
                  );
                  final startX = math.max(_margin, maxX - 8);
                  final startY = math.max(_margin, maxY - 95);
                  final offset = _position ?? Offset(startX, startY);
                  final x = offset.dx.clamp(_margin, maxX).toDouble();
                  final y = offset.dy.clamp(_margin, maxY).toDouble();
                  final royal =
                      AppThemeController.instance.value.mode ==
                      DisplayMode.kerajaan;
                  final accent = royal
                      ? const Color(0xFFD4A73C)
                      : const Color(0xFF4396EA);
                  final inDropZone = _isDragging && y >= maxY - _dropZoneHeight;

                  return Stack(
                    key: _bubbleSurfaceKey,
                    clipBehavior: Clip.none,
                    children: [
                      if (_isDragging)
                        Positioned(
                          bottom: 10,
                          left: (bounds.maxWidth - 110) / 2,
                          width: 110,
                          child: IgnorePointer(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 90),
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: inDropZone
                                    ? const Color(0xFFD94040)
                                    : const Color(0xC8212935),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Hapus',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: x,
                        top: y,
                        width: _size,
                        height: _size,
                        child: Listener(
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: (event) {
                            if (_activePointer != null) return;
                            final surface =
                                _bubbleSurfaceKey.currentContext
                                        ?.findRenderObject()
                                    as RenderBox?;
                            if (surface == null) return;
                            final local = surface.globalToLocal(event.position);
                            _activePointer = event.pointer;
                            _touchStart = local;
                            _fingerOffset = Offset(local.dx - x, local.dy - y);
                            _dragStartY = y;
                            // Gerakan pertama pada sentuhan INI sudah diterima.
                          },
                          onPointerMove: (event) {
                            if (event.pointer != _activePointer ||
                                _fingerOffset == null ||
                                _touchStart == null)
                              return;
                            final surface =
                                _bubbleSurfaceKey.currentContext
                                        ?.findRenderObject()
                                    as RenderBox?;
                            if (surface == null) return;
                            final local = surface.globalToLocal(event.position);
                            final movedEnough =
                                (local - _touchStart!).distance >= 3;
                            if (!_isDragging && !movedEnough) return;
                            setState(() {
                              _isDragging = true;
                              _position = Offset(
                                (local.dx - _fingerOffset!.dx)
                                    .clamp(_margin, maxX)
                                    .toDouble(),
                                (local.dy - _fingerOffset!.dy)
                                    .clamp(_margin, maxY)
                                    .toDouble(),
                              );
                            });
                          },
                          onPointerUp: (event) {
                            if (event.pointer != _activePointer) return;
                            final wasDragging = _isDragging;
                            final finalY = _position?.dy ?? y;
                            // Drag hanya memindahkan bubble. Jangan menganggap
                            // geser ke bawah sebagai perintah hapus.
                            const shouldDismiss = false;
                            _activePointer = null;
                            _fingerOffset = null;
                            _touchStart = null;
                            if (mounted) setState(() => _isDragging = false);
                            if (shouldDismiss) {
                              XonxyFloatingAiSession.hideBubble();
                            } else if (!wasDragging) {
                              // Ketuk singkat: buka popup, bukan saat drag.
                              _openChat(sessionKey);
                            }
                          },
                          onPointerCancel: (event) {
                            if (event.pointer != _activePointer) return;
                            _activePointer = null;
                            _fingerOffset = null;
                            _touchStart = null;
                            if (mounted) setState(() => _isDragging = false);
                          },
                          child: Tooltip(
                            message:
                                'Ketuk untuk chat, geser ke bawah untuk sembunyikan',
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: accent, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(.22),
                                    blurRadius: 9,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  // Avatar foto AI sebagai background bubble
                                  ClipOval(
                                    child: Image.asset(
                                      'assets/images/ai_bubble_avatar.jpg',
                                      width: _size,
                                      height: _size,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: [
                                              accent,
                                              accent.withOpacity(.62),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Animasi gelombang di atas avatar
                                  AnimatedBuilder(
                                    animation: _waveCtrl,
                                    builder: (_, __) => CustomPaint(
                                      size: Size(_size * .68, _size * .38),
                                      painter: _BubbleWavePainter(
                                        phase: _waveCtrl.value * math.pi * 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  // Dot online
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2DC879),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
