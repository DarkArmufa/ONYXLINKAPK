import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Item navigasi untuk [XonxyLiquidGlassNav].
class LiquidNavItem {
  final IconData icon;
  final String label;
  const LiquidNavItem({required this.icon, required this.label});
}

/// Navigasi bawah bergaya Liquid Glass.
///
/// - Indikator kapsul meluncur + memantul (spring) ke tab tujuan.
/// - Menekan lalu menggeser (drag) sepanjang bar memindahkan pilihan mengikuti
///   jari, jadi tab besar/kecil tetap mudah ditekan.
/// - Blur (backdrop filter), highlight kaca, dan tepi bercahaya.
class XonxyLiquidGlassNav extends StatefulWidget {
  final List<LiquidNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const XonxyLiquidGlassNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  State<XonxyLiquidGlassNav> createState() => _XonxyLiquidGlassNavState();
}

class _XonxyLiquidGlassNavState extends State<XonxyLiquidGlassNav>
    with TickerProviderStateMixin {
  late final AnimationController _slide;
  late final AnimationController _glow;
  late final AnimationController _press;
  late double _from;
  late double _to;
  int? _dragIndex;

  /// Posisi kapsul mengikuti jari saat digeser (null = pakai _currentValue).
  double? _dragPos;

  static const double _radius = 30;
  static const double _barHeight = 80;

  @override
  void initState() {
    super.initState();
    _from = widget.selectedIndex.toDouble();
    _to = _from;
    _slide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1,
    );
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    );
  }

  @override
  void didUpdateWidget(covariant XonxyLiquidGlassNav old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) {
      _animateTo(widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    _glow.dispose();
    _press.dispose();
    super.dispose();
  }

  void _animateTo(int index) {
    _from = _currentValue;
    _to = index.toDouble();
    _slide
      ..reset()
      ..forward();
  }

  double get _currentValue {
    final t = Curves.easeOutBack.transform(_slide.value.clamp(0.0, 1.0));
    return _from + (_to - _from) * t;
  }

  int _indexFromDx(double dx, double width) {
    if (width <= 0) return widget.selectedIndex;
    final slot = width / widget.items.length;
    final i = (dx / slot).floor();
    return i.clamp(0, widget.items.length - 1);
  }

  /// Posisi kontinu (0..n-1) dari posisi horizontal jari.
  double _posFromDx(double dx, double slot) {
    if (slot <= 0) return widget.selectedIndex.toDouble();
    return (dx / slot - 0.5).clamp(0.0, (widget.items.length - 1).toDouble());
  }

  void _commit(int index) {
    if (index == widget.selectedIndex) return;
    HapticFeedback.selectionClick();
    widget.onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final accent = AppThemeHelper.isNebulaTheme
        ? theme.secondary
        : (AppThemeHelper.isRamadanTheme
              ? AppThemes.ramadanGold
              : theme.primary);
    final isDark =
        AppThemeHelper.isDarkComicTheme ||
        theme.background.computeLuminance() < 0.5;
    final modern = AppThemeHelper.isModernTheme;
    final glassTint = isDark
        ? Colors.white.withOpacity(.10)
        : Colors.white.withOpacity(.55);
    final borderTint = modern
        ? theme.border.withOpacity(isDark ? .95 : .8)
        : (isDark
              ? Colors.white.withOpacity(.22)
              : Colors.white.withOpacity(.85));
    final inactive = isDark
        ? Colors.white.withOpacity(.72)
        : theme.muted.withOpacity(.95);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: modern ? 10 : 18,
              sigmaY: modern ? 10 : 18,
            ),
            child: Container(
              height: _barHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                gradient: modern
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.card.withOpacity(isDark ? .96 : .98),
                          Color.lerp(
                            theme.card,
                            theme.primary,
                            isDark ? .10 : .05,
                          )!.withOpacity(isDark ? .96 : .98),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          glassTint.withOpacity(isDark ? .16 : .70),
                          glassTint.withOpacity(isDark ? .07 : .42),
                        ],
                      ),
                border: Border.all(color: borderTint, width: modern ? 1 : 1.2),
                boxShadow: [
                  BoxShadow(
                    color: modern
                        ? (isDark
                              ? Colors.black.withOpacity(.50)
                              : theme.primary.withOpacity(.16))
                        : Colors.black.withOpacity(isDark ? .34 : .14),
                    blurRadius: modern ? 30 : 26,
                    offset: Offset(0, modern ? 14 : 10),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final slot = width / widget.items.length;
                  final pillWidth = slot * .78;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      final i = _indexFromDx(d.localPosition.dx, width);
                      setState(() => _dragIndex = i);
                      _press.forward();
                    },
                    onTapCancel: () {
                      setState(() => _dragIndex = null);
                      _press.reverse();
                    },
                    onHorizontalDragStart: (d) {
                      _slide.stop();
                      final i = _indexFromDx(d.localPosition.dx, width);
                      setState(() {
                        _dragIndex = i;
                        _dragPos = _posFromDx(d.localPosition.dx, slot);
                      });
                      _press.forward();
                      HapticFeedback.selectionClick();
                    },
                    onHorizontalDragUpdate: (d) {
                      final i = _indexFromDx(d.localPosition.dx, width);
                      final pos = _posFromDx(d.localPosition.dx, slot);
                      final changed = i != _dragIndex;
                      setState(() {
                        _dragIndex = i;
                        _dragPos = pos;
                      });
                      if (changed) HapticFeedback.selectionClick();
                    },
                    onHorizontalDragEnd: (_) {
                      final i = _dragIndex ?? widget.selectedIndex;
                      final pos = _dragPos ?? _currentValue;
                      _press.reverse();
                      setState(() {
                        _dragIndex = null;
                        _dragPos = null;
                        _from = pos;
                        _to = i.toDouble();
                      });
                      _slide
                        ..reset()
                        ..forward();
                      if (i != widget.selectedIndex) {
                        HapticFeedback.mediumImpact();
                        widget.onSelected(i);
                      }
                    },
                    onHorizontalDragCancel: () {
                      _press.reverse();
                      setState(() {
                        _dragIndex = null;
                        _dragPos = null;
                      });
                    },
                    onTapUp: (d) {
                      final i = _indexFromDx(d.localPosition.dx, width);
                      _press.reverse();
                      setState(() => _dragIndex = null);
                      _commit(i);
                    },
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        // Kilau bergerak di permukaan kaca.
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _glow,
                              builder: (_, __) {
                                final shift =
                                    math.sin(_glow.value * math.pi * 2) * .35;
                                return DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment(-1 + shift, -1),
                                      end: Alignment(1 + shift, 1),
                                      colors: [
                                        Colors.white.withOpacity(.0),
                                        Colors.white.withOpacity(
                                          isDark ? .07 : .30,
                                        ),
                                        Colors.white.withOpacity(.0),
                                      ],
                                      stops: const [0.15, 0.5, 0.85],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        // Kapsul aktif yang meluncur.
                        AnimatedBuilder(
                          animation: Listenable.merge([_slide, _press]),
                          builder: (context, _) {
                            final dragPos = _dragPos;
                            final pos = dragPos ?? _currentValue;
                            final press = Curves.easeOutBack.transform(
                              _press.value.clamp(0.0, 1.0),
                            );
                            final w = pillWidth * (1 + 0.14 * press);
                            final left =
                                pos * slot +
                                (slot - pillWidth) / 2 -
                                (w - pillWidth) / 2;
                            final pop =
                                1 +
                                0.06 *
                                    math.sin(
                                      _slide.value.clamp(0.0, 1.0) * math.pi,
                                    ) +
                                0.18 * press;
                            return Positioned(
                              left: left,
                              width: w,
                              top: (_barHeight - 56) / 2,
                              height: 56,
                              child: Transform.scale(
                                scale: pop,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withOpacity(
                                          isDark ? .22 : .85,
                                        ),
                                        accent.withOpacity(isDark ? .30 : .18),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(
                                        isDark ? .35 : .9,
                                      ),
                                      width: 1.1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accent.withOpacity(.32),
                                        blurRadius: 16,
                                        offset: const Offset(0, 5),
                                      ),
                                      BoxShadow(
                                        color: Colors.white.withOpacity(.22),
                                        blurRadius: 6,
                                        offset: const Offset(0, -2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        // Ikon & label.
                        Row(
                          children: List.generate(widget.items.length, (i) {
                            final hovered = _dragIndex == i;
                            final active = widget.selectedIndex == i || hovered;
                            final color = active
                                ? (isDark ? Colors.white : accent)
                                : inactive;
                            return SizedBox(
                              width: slot,
                              height: _barHeight,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: active ? 1.12 : 1.0,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      widget.items[i].icon,
                                      size: 26,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 220),
                                    style: TextStyle(
                                      fontSize: 10,
                                      letterSpacing: .3,
                                      fontFamily: 'Astral',
                                      fontWeight: active
                                          ? FontWeight.w900
                                          : FontWeight.w600,
                                      color: color,
                                    ),
                                    child: Text(
                                      widget.items[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
