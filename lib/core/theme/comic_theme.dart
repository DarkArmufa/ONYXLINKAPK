// ═══════════════════════════════════════════════════════════════════════════
// COMIC_THEME.DART — Dynamic Border & Shadow
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'app_theme.dart';
import '../widgets/nebula_holo_ui.dart';

// ─── FIXED BLACK (buat text shadow & border komik) ───────────────────
const Color kComicBlack  = Color(0xFF171717);
const Color kComicWhite  = Color(0xFFFFFFFF);

// Fixed ink for legacy widgets that still assumed a light comic surface.
// Keep the old black ink for ALL other theme presets.
Color get kComicReadableInk => AppThemeHelper.isDarkComicTheme ? kComicWhite : kComicBlack;

// Naruto uses bright yellow and violet as accents, but white labels must sit
// on a sufficiently dark version of those colors to remain legible.
Color _narutoReadableFill(Color raw) {
  if (!AppThemeHelper.isDarkComicTheme) return raw;
  final theme = AppThemeController.current;
  if (AppThemeHelper.isRamadanTheme &&
      (raw == theme.accentRed || raw == theme.accentGreen)) {
    return Color.lerp(theme.card, raw, .55)!;
  }
  if (raw == theme.primary || raw == theme.secondary ||
      raw == theme.accentBlue || raw == theme.accentOrange ||
      raw == theme.accentPink || raw == theme.accentPurple) {
    return Color.lerp(theme.card, raw, .36)!;
  }
  return raw;
}

// ─── BASE COLORS (DYNAMIC) ──────────────────────────────────────────
Color get kComicCream  => AppThemeController.current.card;
Color get kComicCream2 => AppThemeController.current.background;

// ─── ACCENT COLORS (DYNAMIC) ────────────────────────────────────────
// ✅ Semua accent di-map ke primary supaya MONOKROM konsisten
Color get kComicRed    => AppThemeHelper.isRamadanTheme
    ? AppThemeController.current.accentRed : AppThemeController.current.primary;
Color get kComicYellow => AppThemeController.current.secondary;
Color get kComicGreen  => AppThemeController.current.accentGreen;
Color get kComicBlue   => AppThemeController.current.accentBlue;
Color get kComicOrange => AppThemeController.current.accentOrange;
Color get kComicPurple => AppThemeController.current.accentPurple;
Color get kComicPink   => AppThemeController.current.accentPink;
Color get kComicCyan   => AppThemeController.current.accentBlue;
Color get kComicTeal   => AppThemeController.current.accentGreen;

// ─── BORDER & SHADOW — DINAMIS ──────────────────────────────────────
Color get kComicBorder {
  final t = AppThemeController.current;
  return AppThemeHelper.isDarkComicTheme ? t.border : (AppThemeHelper.isNebulaTheme ? t.primary.withOpacity(.62) : (t.isComic ? kComicBlack : t.border));
}

Color get kComicShadow {
  final t = AppThemeController.current;
  return AppThemeHelper.isNebulaTheme ? t.primary.withOpacity(.20) : (t.isComic ? kComicBlack : t.border.withOpacity(.3));
}

// ═══════════════════════════════════════════════════════════════════════════
// BORDER RADIUS PRESETS
// ═══════════════════════════════════════════════════════════════════════════
const double kRadiusSm   = 10.0;
const double kRadiusMd   = 14.0;
const double kRadiusLg   = 18.0;
const double kRadiusXl   = 22.0;
const double kRadius2Xl  = 28.0;
const double kRadiusPill = 999.0;

// ═══════════════════════════════════════════════════════════════════════════
// BORDER WIDTH — DINAMIS
// ═══════════════════════════════════════════════════════════════════════════
double get kBorderThin   => AppThemeController.current.isComic ? 2.0  : 1.0;
double get kBorderMd     => AppThemeController.current.isComic ? 3.0  : 1.2;
double get kBorderThick  => AppThemeController.current.isComic ? 3.5  : 1.5;
double get kBorderHeavy  => AppThemeController.current.isComic ? 4.5  : 1.8;
double get kBorderUltra  => AppThemeController.current.isComic ? 5.5  : 2.0;

// ═══════════════════════════════════════════════════════════════════════════
// SHADOW OFFSET — DINAMIS
// ═══════════════════════════════════════════════════════════════════════════
double get kShadowSm => AppThemeController.current.isComic ? 3.0 : 1.0;
double get kShadowMd => AppThemeController.current.isComic ? 5.0 : 2.0;
double get kShadowLg => AppThemeController.current.isComic ? 7.0 : 3.0;
double get kShadowXl => AppThemeController.current.isComic ? 9.0 : 4.0;

// ═══════════════════════════════════════════════════════════════════════════
// CORE HELPER — comicBox() (DINAMIS)
// ═══════════════════════════════════════════════════════════════════════════

/// Permukaan netral yang mengikuti tema aktif.
/// Tema modern memakai kartu navy, tema lain tetap krem komik.
Color get comicSurface => AppThemeHelper.isModernTheme
    ? AppThemeController.current.card
    : kComicCream;

/// Kanvas/latar netral yang mengikuti tema aktif.
Color get comicCanvas => AppThemeHelper.isModernTheme
    ? AppThemeController.current.background
    : kComicCream2;

/// Tinta untuk permukaan netral (kartu). Tema modern memakai warna teks
/// tema, tema lama tetap hitam komik.
Color get inkOnNeutral => AppThemeHelper.isModernTheme
    ? AppThemeController.current.text
    : kComicBlack;

/// Tinta putih (mis. teks di atas aksen/permukaan gelap).
/// Pada tema modern terang nilainya menjadi tinta gelap agar terbaca.
Color get inkOnCard => AppThemeHelper.isModernLight
    ? AppThemeController.current.text
    : Colors.white;

BoxDecoration comicBox({
  Color? bg,
  Color? border,
  double? borderWidth,
  double? shadowOffset,
  double radius = kRadiusLg,
}) {
  final isComic = AppThemeController.current.isComic;
  final realBorder = AppThemeHelper.isDarkComicTheme && border == kComicBlack
      ? AppThemeHelper.border
      : (border ?? (AppThemeHelper.isDarkComicTheme ? AppThemeHelper.border : (isComic ? kComicBlack : kComicBorder)));
  final isPop = AppThemeHelper.isComicPopTheme;
  final realBorderW = borderWidth ?? (isPop ? 2.4 : kBorderThick);
  final realShadow = shadowOffset ?? (isPop ? 4.0 : kShadowMd);

  if (AppThemeHelper.isNebulaTheme) {
    return NebulaHoloDecor.panel(color: bg, radius: radius, vivid: false);
  }
  if (AppThemeHelper.isModernTheme) {
    final t = AppThemeController.current;
    final dark = t.brightness == Brightness.dark;
    final fill = bg == null
        ? t.card
        : (bg == kComicCream
            ? t.card
            : (bg == kComicCream2
                ? t.surface
                : (bg == kComicBlue
                    ? t.primary
                    : (bg == kComicGreen
                        ? t.accentGreen
                        : (bg == kComicRed
                            ? t.accentRed
                            : (bg == kComicYellow
                                ? t.accentOrange
                                : bg))))));
    final onAccent = fill == t.primary ||
        fill == t.accentGreen ||
        fill == t.accentRed ||
        fill == t.accentOrange;
    return BoxDecoration(
      gradient: onAccent
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [fill, Color.lerp(fill, Colors.white, .14)!],
            )
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? [fill, Color.lerp(fill, t.primary, .06)!]
                  : [Colors.white, fill],
            ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: onAccent
            ? fill.withOpacity(.0)
            : t.border.withOpacity(dark ? .9 : .75),
      ),
      boxShadow: [
        BoxShadow(
          color: onAccent
              ? fill.withOpacity(.32)
              : (dark
                  ? Colors.black.withOpacity(.40)
                  : t.primary.withOpacity(.09)),
          offset: Offset(0, (shadowOffset ?? 8).clamp(2.0, 14.0)),
          blurRadius: onAccent ? 18 : 22,
        ),
      ],
    );
  }
  return BoxDecoration(
    color: _narutoReadableFill(bg ?? kComicCream),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: realBorder, width: realBorderW),
    boxShadow: isComic
        ? [
            BoxShadow(
              color: realBorder,
              offset: Offset(realShadow, realShadow),
              blurRadius: 0,
              spreadRadius: 0,
            ),
          ]
        : [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: Offset(0, realShadow),
              blurRadius: 8,
              spreadRadius: 0,
            ),
          ],
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// HELPER — comicCircle() (DINAMIS)
// ═══════════════════════════════════════════════════════════════════════════
BoxDecoration comicCircle({
  Color? bg,
  Color? border,
  double? borderWidth,
  double? shadowOffset,
}) {
  final isComic = AppThemeController.current.isComic;
  final realBorder = AppThemeHelper.isDarkComicTheme && border == kComicBlack
      ? AppThemeHelper.border
      : (border ?? (AppThemeHelper.isDarkComicTheme ? AppThemeHelper.border : (isComic ? kComicBlack : kComicBorder)));
  final realBorderW = borderWidth ?? kBorderThick;
  final realShadow = shadowOffset ?? kShadowSm;

  if (AppThemeHelper.isNebulaTheme) {
    return NebulaHoloDecor.panel(color: bg, circle: true, vivid: true);
  }
  if (AppThemeHelper.isModernTheme) {
    final t = AppThemeController.current;
    final dark = t.brightness == Brightness.dark;
    final fill = bg == null
        ? t.card
        : (bg == kComicCream
            ? t.card
            : (bg == kComicCream2 ? t.surface : bg));
    return BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: Border.all(color: t.border.withOpacity(dark ? .9 : .7)),
      boxShadow: [
        BoxShadow(
          color: dark
              ? Colors.black.withOpacity(.38)
              : t.primary.withOpacity(.10),
          offset: Offset(0, (shadowOffset ?? 6).clamp(1.0, 10.0)),
          blurRadius: 16,
        ),
      ],
    );
  }
  return BoxDecoration(
    color: _narutoReadableFill(bg ?? kComicCream),
    shape: BoxShape.circle,
    border: Border.all(color: realBorder, width: realBorderW),
    boxShadow: isComic
        ? [
            BoxShadow(
              color: realBorder,
              offset: Offset(realShadow, realShadow),
              blurRadius: 0,
            ),
          ]
        : [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: Offset(0, realShadow),
              blurRadius: 6,
            ),
          ],
  );
}

// ─── HELPER — comicGradientBox() ──────────────────────────────────────
BoxDecoration comicGradientBox({
  required List<Color> colors,
  Color? border,
  double? borderWidth,
  double? shadowOffset,
  double radius = kRadiusLg,
  Alignment begin = Alignment.topLeft,
  Alignment end = Alignment.bottomRight,
}) {
  final isComic = AppThemeController.current.isComic;
  final realBorder = AppThemeHelper.isDarkComicTheme && border == kComicBlack
      ? AppThemeHelper.border
      : (border ?? (AppThemeHelper.isDarkComicTheme ? AppThemeHelper.border : (isComic ? kComicBlack : kComicBorder)));
  final realBorderW = borderWidth ?? kBorderThick;
  final realShadow = shadowOffset ?? kShadowMd;

  if (AppThemeHelper.isNebulaTheme) {
    final t = AppThemeController.current;
    return BoxDecoration(
      gradient: LinearGradient(colors: [colors.first,
        Color.lerp(colors.first, t.secondary, .22)!, colors.last], begin: begin, end: end),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: t.primary.withOpacity(.70), width: 1.4),
      boxShadow: [BoxShadow(color: t.primary.withOpacity(.23), blurRadius: 21, offset: const Offset(0, 7))],
    );
  }
  return BoxDecoration(
    gradient: LinearGradient(
      colors: AppThemeHelper.isDarkComicTheme ? colors.map(_narutoReadableFill).toList() : colors,
      begin: begin, end: end,
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: realBorder, width: realBorderW),
    boxShadow: isComic
        ? [
            BoxShadow(
              color: realBorder,
              offset: Offset(realShadow, realShadow),
              blurRadius: 0,
            ),
          ]
        : [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: Offset(0, realShadow),
              blurRadius: 8,
            ),
          ],
  );
}

// ─── HELPER — comicBoxWithImage() ─────────────────────────────────────
BoxDecoration comicBoxWithImage({
  required String imagePath,
  Color? overlayColor,
  double overlayOpacity = 0.45,
  Color? border,
  double? borderWidth,
  double? shadowOffset,
  double radius = kRadiusLg,
  BoxFit fit = BoxFit.cover,
}) {
  final isComic = AppThemeController.current.isComic;
  final realBorder = AppThemeHelper.isDarkComicTheme && border == kComicBlack
      ? AppThemeHelper.border
      : (border ?? (AppThemeHelper.isDarkComicTheme ? AppThemeHelper.border : (isComic ? kComicBlack : kComicBorder)));
  final realBorderW = borderWidth ?? kBorderThick;
  final realShadow = shadowOffset ?? kShadowMd;

  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    image: DecorationImage(
      image: AssetImage(imagePath),
      fit: fit,
      opacity: 0.95,
      colorFilter: ColorFilter.mode(
        (overlayColor ?? kComicBlack).withOpacity(overlayOpacity),
        BlendMode.darken,
      ),
    ),
    border: Border.all(color: realBorder, width: realBorderW),
    boxShadow: isComic
        ? [
            BoxShadow(
              color: realBorder,
              offset: Offset(realShadow, realShadow),
              blurRadius: 0,
            ),
          ]
        : [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: Offset(0, realShadow),
              blurRadius: 8,
            ),
          ],
  );
}

// ─── HELPER — comicTextShadow() ──────────────────────────────────────
List<Shadow> comicTextShadow({
  Color color = kComicBlack,
  double offset = 2.0,
}) {
  final isComic = AppThemeController.current.isComic;
  if (!isComic) return const [];
  return [
    Shadow(color: color, offset: Offset(offset, offset), blurRadius: 0),
  ];
}

// ─── HELPER — comicTextStyle() ───────────────────────────────────────
TextStyle comicTextStyle({
  double fontSize = 14.0,
  Color color = Colors.white,
  FontWeight fontWeight = FontWeight.w900,
  String? fontFamily = 'Astral',
  double letterSpacing = 0.5,
  List<Shadow>? shadows,
  double? height,
}) {
  return TextStyle(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    fontFamily: fontFamily,
    letterSpacing: letterSpacing,
    height: height,
    shadows: shadows,
  );
}

// ─── WRAPPER — ComicCard ─────────────────────────────────────────────
class ComicCard extends StatelessWidget {
  final Widget child;
  final Color? bg;
  final Color? border;
  final double? borderWidth;
  final double? shadowOffset;
  final double radius;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;

  const ComicCard({
    super.key,
    required this.child,
    this.bg,
    this.border,
    this.borderWidth,
    this.shadowOffset,
    this.radius = kRadiusLg,
    this.padding,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: comicBox(
        bg: bg ?? kComicCream,
        border: border,
        borderWidth: borderWidth,
        shadowOffset: shadowOffset,
        radius: radius,
      ),
      padding: padding,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 2),
        child: child,
      ),
    );

    final wrapped = margin != null ? Padding(padding: margin!, child: content) : content;
    if (onTap != null) return GestureDetector(onTap: onTap, child: wrapped);
    return wrapped;
  }
}

// ─── WRAPPER — ComicBadge ────────────────────────────────────────────
class ComicBadge extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? bg;
  final Color textColor;
  final Color? border;
  final double? borderWidth;
  final double? shadowOffset;
  final double radius;
  final EdgeInsets padding;

  const ComicBadge({
    super.key,
    required this.text,
    this.icon,
    this.bg,
    this.textColor = Colors.white,
    this.border,
    this.borderWidth,
    this.shadowOffset,
    this.radius = kRadiusSm,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: comicBox(
        bg: bg ?? kComicRed,
        border: border,
        borderWidth: borderWidth,
        shadowOffset: shadowOffset,
        radius: radius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: textColor, size: 14),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
              letterSpacing: 0.8,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// MUSIC THEME
// ═══════════════════════════════════════════════════════════════════════
class MusicTheme {
  static Color get bg          => kComicCream2;
  static Color get card        => kComicCream;
  static Color get cardInner   => kComicCream2;
  static Color get primary     => kComicBlue;
  static Color get secondary   => kComicRed;
  static Color get accent      => kComicBlue;
  static Color get text        => AppThemeController.current.text;
  static Color get textMuted   => AppThemeController.current.muted;
  static Color get textSub     => AppThemeController.current.muted;
  static Color get border      => kComicBorder;
  static Color get divider     => kComicBorder.withOpacity(0.15);
  static Color get sliderTrack => kComicBorder.withOpacity(0.15);
  static Color get sliderThumb => kComicBlue;
  static Color get iconDefault => kComicBlack;
}

// ═══════════════════════════════════════════════════════════════════════
// TOOLS THEME
// ═══════════════════════════════════════════════════════════════════════
class ToolsTheme {
  static Color get bgPage       => kComicCream2;
  static Color get bgCard       => kComicCream;
  static Color get bgCardInner  => kComicCream2;
  static Color get headerBlue   => AppThemeController.current.primary;
  static Color get headerSky    => AppThemeController.current.secondary;
  static Color get headerRed    => kComicRed;
  static Color get headerText   => AppThemeController.current.text;
  static Color get statsBg      => kComicCream;
  static Color get statsDivider => kComicBorder.withOpacity(0.15);
  static Color get sessionRed   => kComicRed;
  static Color get catBorder    => kComicBorder;
  static Color get catTitle     => AppThemeController.current.text;
  static Color get catSubtitle  => AppThemeController.current.muted;
  static Color get catTopBar    => kComicBorder;
  static Color get badgeFast    => kComicRed;
  static Color get badgeIbadah  => kComicGreen;
  static Color get badgeIncome  => kComicYellow;
  static Color get badgeSocial  => kComicBlue;
  static Color get badgeDeploy  => kComicRed;
  static Color get badgeStrike  => kComicRed;
  static Color get iconFast     => kComicRed;
  static Color get iconIbadah   => kComicGreen;
  static Color get iconIncome   => kComicYellow;
  static Color get iconSocial   => kComicBlue;
  static Color get iconDeploy   => kComicRed;
  static Color get iconStrike   => kComicRed;
  static Color get iconDefault  => kComicBlue;
  static Color get moduleBadge  => kComicYellow;
  static Color get fabBg        => kComicBlue;
  static Color get fabIcon      => Colors.white;
  static Color get fabBorder    => kComicBorder;
}

// ─── WRAPPER — ComicButton ───────────────────────────────────────────
class ComicButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Color? bg;
  final Color textColor;
  final Color? border;
  final double? borderWidth;
  final double? shadowOffset;
  final double radius;
  final VoidCallback onTap;
  final EdgeInsets padding;

  const ComicButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.bg,
    this.textColor = Colors.white,
    this.border,
    this.borderWidth,
    this.shadowOffset,
    this.radius = kRadiusMd,
    this.padding = const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
  });

  @override
  State<ComicButton> createState() => _ComicButtonState();
}

class _ComicButtonState extends State<ComicButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final offset = _pressed ? 0.0 : (widget.shadowOffset ?? kShadowMd);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(
          _pressed ? (widget.shadowOffset ?? kShadowMd) : 0,
          _pressed ? (widget.shadowOffset ?? kShadowMd) : 0,
          0,
        ),
        decoration: comicBox(
          bg: widget.bg ?? kComicRed,
          border: widget.border,
          borderWidth: widget.borderWidth,
          shadowOffset: offset,
          radius: widget.radius,
        ),
        padding: widget.padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: widget.textColor, size: 16),
              const SizedBox(width: 8),
            ],
            Text(
              widget.label,
              style: TextStyle(
                color: widget.textColor,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
                letterSpacing: 1.2,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── PRESET DECORATIONS ─────────────────────────────────────────────
BoxDecoration get comicCardDefault => comicBox(bg: kComicCream);
BoxDecoration get comicPageBg      => BoxDecoration(color: kComicCream2);
BoxDecoration get comicCardRed     => comicBox(bg: kComicRed, radius: kRadiusMd);
BoxDecoration get comicCardYellow  => comicBox(bg: kComicYellow, radius: kRadiusMd);
BoxDecoration get comicCardGreen   => comicBox(bg: kComicGreen, radius: kRadiusMd);
BoxDecoration get comicBadgeBlack  => comicBox(bg: kComicBlack, radius: kRadiusSm);