import 'dart:convert';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/widgets/theme_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../../api_config.dart';
import '../benefits/buy_akses_sheet.dart' as buy_access;
import 'login_page.dart';
import 'fingerprint_intro_page.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ramadan_backdrop.dart';
import '../accounts/theme_page.dart';
import '../../core/widgets/nebula_backdrop.dart';
import '../../core/widgets/comic_pop_ui.dart';   // ✅ TAMBAHAN — buat AppThemeHelper
import '../../app_version.dart';

// ─── ROLE HELPERS ─────────────────────────────────────────────────
const List<String> allRoles = [
  'developer', 'staff', 'mafia', 'high_admin', 'admin_atas', 'moderator', 'founder', 'kingz', 'high owner', 'owner', 'tk', 'admin', 'reseller', 'vip', 'member'
];

const Map<String, int> roleLevel = {
  'member': 1,
  'vip': 2,
  'reseller': 3,
  'admin': 4,
  'tk': 5,
  'owner': 6,
  'high owner': 7,
  'kingz': 8,
  'founder': 9,
  'moderator': 10,
  'admin_atas': 11,
  'high_admin': 12,
  'mafia': 13,
  'staff': 14,
  'developer': 15,
};

const Map<String, String> roleDisplayName = {
  'developer': 'Developer',
  'founder': 'Founder',
  'moderator': 'Moderator',
  'admin_atas': 'Admin',
  'high_admin': 'High Admin',
  'mafia': 'Mafia',
  'staff': 'Staff',

  'kingz': 'Kingz',
  'high owner': 'High Owner',
  'owner': 'Owner',
  'tk': 'TK',
  'admin': 'Partner',
  'reseller': 'Reseller',
  'vip': 'VIP',
  'member': 'Member',
};

const Map<String, IconData> roleIcon = {
  'developer': Icons.code_rounded,
  'founder': Icons.workspace_premium_rounded,
  'moderator': Icons.shield_rounded,
  'admin_atas': Icons.admin_panel_settings_rounded,
  'high_admin': Icons.verified_user_rounded,
  'mafia': Icons.local_police_rounded,
  'staff': Icons.military_tech_rounded,

  'kingz': Icons.emoji_events,
  'high owner': Icons.stars_rounded,
  'owner': Icons.workspace_premium_rounded,
  'tk': Icons.security_rounded,
  'admin': Icons.admin_panel_settings_rounded,
  'reseller': Icons.storefront_rounded,
  'vip': Icons.star_rounded,
  'member': Icons.person_rounded,
};

final Map<String, Color> roleColor = {
  'developer': kComicRed,
  'founder': kComicRed,
  'moderator': kComicRed,
  'admin_atas': kComicRed,
  'high_admin': kComicRed,
  'mafia': kComicRed,
  'staff': kComicRed,

  'kingz': kComicRed,
  'high owner': kComicRed,
  'owner': kComicRed,
  'tk': kComicRed,
  'admin': kComicRed,
  'reseller': kComicRed,
  'vip': kComicRed,
  'member': kComicRed,
};

String getRoleDisplayName(String role) {
  return roleDisplayName[role.toLowerCase()] ?? role.toUpperCase();
}

IconData getRoleIcon(String role) {
  return roleIcon[role.toLowerCase()] ?? Icons.person_rounded;
}

Color getRoleColor(String role) {
  return roleColor[role.toLowerCase()] ?? kComicRed;
}

int getRoleLevel(String role) {
  return roleLevel[role.toLowerCase()] ?? 0;
}

bool isHighRole(String role) {
  final level = getRoleLevel(role);
  return level >= 6;
}

bool isOwnerRole(String role) {
  final highRoles = ['developer', 'staff', 'mafia', 'high_admin', 'admin_atas', 'moderator', 'founder', 'kingz', 'high owner', 'owner'];
  return highRoles.contains(role.toLowerCase());
}

bool isAdminRole(String role) {
  final adminRoles = ['developer', 'staff', 'mafia', 'high_admin', 'admin_atas', 'moderator', 'founder', 'kingz', 'high owner', 'owner', 'tk', 'admin'];
  return adminRoles.contains(role.toLowerCase());
}

// ============================================================================
// COMIC THEME ALIAS (DEFAULT THEME — anti crash)
// ============================================================================
// ✅ Pakai AppThemeHelper (default theme), bukan kComic* (user theme)
class _C {
  static Color get bgTop       => AppThemeHelper.defaultBackground;
  static Color get bgBottom    => AppThemeHelper.defaultBackground;
  static Color get cardBg      => AppThemeHelper.defaultCard;
  static Color get cardBorder  => kComicBlack;
  static Color get primaryBlue => AppThemeHelper.defaultPrimary;
  static Color get cyanAccent  => AppThemeHelper.defaultPrimary;
  static Color get textMain    => AppThemeHelper.defaultText;
  static Color get textSub     => AppThemeHelper.defaultMuted;
  static Color get textDim     => AppThemeHelper.defaultMuted;
}

// ============================================================================
// LANDING PAGE
// ============================================================================
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _intro.dispose();
    _float.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tautan tidak dapat dibuka saat ini.')),
        );
      }
    } catch (e) {
      debugPrint('Landing external link error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka tautan.')),
        );
      }
    }
  }

  /// Latar memakai backdrop tema global (tanpa video legacy).
  Widget _videoTexture() => const SizedBox.expand();

  Widget _enter(Widget child, double start) {
    final animation = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, content) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - animation.value)),
          child: content,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        final accent = theme.primary;
        if (AppThemeHelper.isComicPopTheme) return _buildComicLanding(theme);
        if (AppThemeHelper.isNebulaTheme) return _buildNebulaLanding(theme);
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              Positioned.fill(child: _videoTexture()),
              Positioned.fill(
                child: Container(color: const Color(0xFF080E1E).withOpacity(.95)),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.85, -.85),
                      radius: 1.45,
                      colors: [accent.withOpacity(.30), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, const Color(0xFF080E1E).withOpacity(.75)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _float,
                    builder: (context, _) => Stack(
                      children: [
                        Positioned(
                          top: -125 + _float.value * 26,
                          right: -110,
                          child: _ambientOrb(accent, 270),
                        ),
                        Positioned(
                          bottom: 95 + _float.value * 28,
                          left: -130,
                          child: _ambientOrb(theme.secondary, 240),
                        ),
                        Positioned(
                          top: 148 + _float.value * 16,
                          left: 25,
                          child: Icon(Icons.add_rounded, color: Colors.white.withOpacity(.16), size: 17),
                        ),
                        Positioned(
                          top: 315 - _float.value * 16,
                          right: 24,
                          child: Icon(Icons.add_rounded, color: Colors.white.withOpacity(.13), size: 24),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 470),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _enter(_topLine(accent), 0.00),
                          const SizedBox(height: 32),
                          _enter(_logoHero(accent), 0.07),
                          const SizedBox(height: 21),
                          _enter(_heroHeading(theme), 0.12),
                          const SizedBox(height: 28),
                          _enter(_featurePanel(theme), 0.23),
                          const SizedBox(height: 26),
                          _enter(_primaryAction(accent), 0.32),
                          const SizedBox(height: 12),
                          _enter(_secondaryActions(theme), 0.40),
                          const SizedBox(height: 24),
                          _enter(_socialPanel(theme), 0.47),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }


  Widget _buildNebulaLanding(AppThemePreset theme) {
    return Scaffold(
      backgroundColor: NebulaBackdrop.voidColor,
      body: Stack(fit: StackFit.expand, children: [
        const ThemeBackdrop(),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _topLine(theme.secondary, showBrandImage: true),
                  const SizedBox(height: 20),
                  Center(child: NebulaProjection(
                    size: (MediaQuery.sizeOf(context).width * .64).clamp(160.0, 255.0).toDouble(),
                  )),
                  Text('STASIUN MASUK • V${XonxyAppVersion.current}', textAlign: TextAlign.center,
                    style: TextStyle(color: theme.secondary, fontSize: 11,
                      fontFamily: 'monospace', letterSpacing: 1.8)),
                  const SizedBox(height: 9),
                  const Text('X-ONXY', textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 45,
                      fontWeight: FontWeight.w900, letterSpacing: 3)),
                  const SizedBox(height: 22),
                  _primaryAction(theme.primary),
                  const SizedBox(height: 10),
                  _secondaryActions(theme),
                  const SizedBox(height: 18),
                  _featurePanel(theme),
                  const SizedBox(height: 18),
                  _socialPanel(theme),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // Comic Pop welcome screen — responsive phone-first, no external art needed.
  // Existing login and purchase callbacks are reused; only UI is replaced.
  Widget _buildComicLanding(AppThemePreset theme) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(children: [
        const Positioned.fill(child: ThemeBackdrop()),
        SafeArea(child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 490),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(width: 44, height: 44,
                  decoration: BoxDecoration(color: theme.secondary,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: theme.border, width: 2.5),
                    boxShadow: [BoxShadow(color: theme.border, offset: const Offset(3, 3))]),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/images/logo.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.apps_rounded, color: theme.text, size: 27),
                  )),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('X-ONXY', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21,
                    color: theme.text, letterSpacing: 1.2)),
                  Text(AppThemeHelper.isRamadanTheme ? 'RAMADAN • EMERALD NIGHT' : AppThemeHelper.isNarutoTheme ? 'NARUTO • SHINOBI GOLD' : 'COMIC EDITION • 2026', style: TextStyle(color: theme.muted,
                    fontWeight: FontWeight.w800, letterSpacing: .9, fontSize: 10)),
                ])),
                Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(color: theme.card,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: theme.border, width: 1.9)),
                  child: Text(
                  theme.id == 'MODERN_CRIMSON_2026'
                      ? 'CRIMSON'
                      : theme.id == 'MODERN_KONOHA_2026'
                          ? 'KONOHA'
                          : 'EMERALD',
                  style: TextStyle(color: theme.primary,
                    fontWeight: FontWeight.w900, fontSize: 10))),
              ]),
              const SizedBox(height: 28),
              if (AppThemeHelper.isRamadanTheme) ...[
                const RamadanBanner(horizontalMargin: 0),
                const SizedBox(height: 16),
              ],
              Container(
                padding: const EdgeInsets.fromLTRB(22, 25, 22, 24),
                decoration: BoxDecoration(
                  color: AppThemeHelper.isRamadanTheme ? theme.card : theme.secondary,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: theme.border, width: 3.3),
                  boxShadow: [BoxShadow(color: theme.border, offset: const Offset(8, 8))],
                ),
                child: Column(children: [
                  Row(children: [
                    Container(width: 58, height: 58, padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: theme.card,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: theme.border, width: 2.2)),
                      child: ClipRRect(borderRadius: BorderRadius.circular(12),
                        child: Image.asset('assets/images/logo.jpg', fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(Icons.flash_on_rounded,
                            color: theme.primary, size: 35)))),
                    const Spacer(),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(color: AppThemeHelper.isDarkComicTheme ? theme.surface : theme.primary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.border, width: 2)),
                      child: Text(AppThemeHelper.isRamadanTheme ? 'KAREEM' : AppThemeHelper.isNarutoTheme ? 'NINJA!' : (AppThemeHelper.isComicV2 ? 'POW!' : 'GO!'),
                          style: TextStyle(color: AppThemeHelper.isDarkComicTheme ? theme.text : Colors.white,
                        fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
                  ]),
                  const SizedBox(height: 20),
                  Text('WELCOME TO\nX-ONXY!', textAlign: TextAlign.left,
                    style: TextStyle(color: theme.text, fontWeight: FontWeight.w900,
                      fontSize: 39, height: 1.04, letterSpacing: -1.3)),
                  const SizedBox(height: 11),
                  Text('Satu aplikasi, berbagai fitur. Tampilan baru lebih berani, rapi, dan nyaman di layar ponsel.',
                    style: TextStyle(color: theme.text, height: 1.5,
                      fontSize: 13, fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: _comicQuickTile(theme, Icons.dashboard_customize_rounded,
                  'DASHBOARD', 'Satu tempat untuk fitur utama', theme.card)),
                const SizedBox(width: 12),
                Expanded(child: _comicQuickTile(theme, Icons.auto_awesome_rounded,
                  'TOOLS', 'Akses cepat dari halaman utama', theme.card)),
              ]),
              const SizedBox(height: 12),
              _comicFeatureWide(theme),
              const SizedBox(height: 12),
              Material(
                color: theme.card,
                borderRadius: BorderRadius.circular(17),
                child: InkWell(
                  borderRadius: BorderRadius.circular(17),
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ThemePage())),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.border, width: 2.5),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(children: [
                      Icon(Icons.palette_rounded, color: theme.primary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(AppThemeHelper.isRamadanTheme ? 'TEMA • RAMADAN DEFAULT' : AppThemeHelper.isNarutoTheme ? 'TEMA • NARUTO' : 'TEMA • KOMIK V1 / V2',
                        style: TextStyle(color: theme.text,
                          fontWeight: FontWeight.w900, fontSize: 13))),
                      Icon(Icons.arrow_forward_rounded, color: theme.text),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 27),
              Material(color: AppThemeHelper.isDarkComicTheme ? theme.surface : theme.primary, borderRadius: BorderRadius.circular(17),
                child: InkWell(
                  borderRadius: BorderRadius.circular(17),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pushReplacement(context, MaterialPageRoute(
                      builder: (_) => const FingerprintIntroPage(
                        nextPage: LoginPage(), phase: 'before_login')));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: theme.border, width: 2.7)),
                    child: Row(children: [
                      Icon(Icons.login_rounded, color: AppThemeHelper.isDarkComicTheme ? theme.text : Colors.white),
                      SizedBox(width: 13),
                      Expanded(child: Text('MASUK SEKARANG', style: TextStyle(
                        color: AppThemeHelper.isDarkComicTheme ? theme.text : Colors.white,
                        fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: .5))),
                      Icon(Icons.arrow_forward_rounded, color: AppThemeHelper.isDarkComicTheme ? theme.text : Colors.white),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Tombol komik memakai isian solid: tetap terbaca di atas foto/background apa pun.
              Column(children: [
                _comicSolidAction(
                  theme: theme,
                  icon: Icons.shopping_bag_rounded,
                  title: 'BUY ACCESS',
                  fill: theme.secondary,
                  onTap: _showBuyAksesSheet,
                ),
                const SizedBox(height: 12),
                _comicSolidAction(
                  theme: theme,
                  icon: Icons.support_agent_rounded,
                  title: 'BANTUAN',
                  fill: theme.card,
                  onTap: () => _openUrl('https://t.me/DarkArmufa'),
                ),
              ]),
            ]),
          ),
        ))),
      ]),
    );
  }

  // Tombol komik dengan background nyata, bukan OutlinedButton transparan.
  // Ink dan InkWell mempertahankan ripple/area sentuh, serta aksi yang sudah ada.
  Widget _comicSolidAction({
    required AppThemePreset theme,
    required IconData icon,
    required String title,
    required Color fill,
    required VoidCallback onTap,
  }) {
    final radius = BorderRadius.circular(17);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: radius,
        child: Ink(
          height: 66,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppThemeHelper.isDarkComicTheme ? theme.surface : fill,
            borderRadius: radius,
            border: Border.all(color: theme.border, width: 2.8),
            boxShadow: [BoxShadow(color: theme.border, offset: const Offset(4, 5))],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Icon(icon, color: theme.text, size: 23),
                const SizedBox(width: 13),
                Expanded(child: Text(title,
                    style: TextStyle(color: theme.text, fontSize: 16,
                      fontWeight: FontWeight.w900, letterSpacing: .55))),
                Icon(Icons.arrow_forward_rounded, color: theme.text, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _comicQuickTile(AppThemePreset t, IconData icon,
    String title, String subtitle, Color fill) {
    return Container(
      constraints: const BoxConstraints(minHeight: 145),
      decoration: BoxDecoration(color: fill,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: t.border, width: 2.6),
        boxShadow: [BoxShadow(color: t.border, offset: const Offset(4, 5))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
          const Positioned.fill(child: IgnorePointer(child: CustomPaint(
            painter: ComicPopCornerPainter()))),
          Padding(padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 39, height: 39,
                decoration: BoxDecoration(color: AppThemeHelper.isDarkComicTheme ? t.surface : t.secondary,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: t.border, width: 2.0)),
                child: Icon(icon, color: t.text, size: 22)),
              const SizedBox(height: 13),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.text, fontSize: 14, letterSpacing: .3,
                  fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.muted, fontSize: 10.4, height: 1.3,
                  fontWeight: FontWeight.w600)),
            ])),
        ]),
      ),
    );
  }

  Widget _comicFeatureWide(AppThemePreset t) {
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: t.border, width: 2.6),
        boxShadow: [BoxShadow(color: t.border, offset: const Offset(4, 5))],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
          const Positioned.fill(child: IgnorePointer(
            child: CustomPaint(painter: ComicPopCornerPainter()))),
          Padding(padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
            child: Row(children: [
              Container(width: 42, height: 42,
                decoration: BoxDecoration(color: AppThemeHelper.isDarkComicTheme ? t.surface : t.secondary,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: t.border, width: 2)),
                child: Icon(Icons.sports_esports_rounded, color: t.text, size: 24)),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PLAYGROUND', style: TextStyle(color: t.text,
                    fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('Eksplorasi fitur seru dalam satu aplikasi',
                    style: TextStyle(color: t.muted, fontSize: 10.5,
                      height: 1.35, fontWeight: FontWeight.w600)),
                ])),
              Icon(Icons.sports_esports_rounded, color: t.primary, size: 31),
            ])),
        ]),
      ),
    );
  }

  Widget _ambientOrb(Color accent, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [accent.withOpacity(.13), accent.withOpacity(.025), Colors.transparent],
        ),
      ),
    );
  }

  Widget _topLine(Color accent, {bool showBrandImage = false}) {
    return Row(
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, Color.lerp(accent, Colors.white, .28)!],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: showBrandImage
              ? Image.asset(
                  'assets/images/logo.jpg',
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.bolt_rounded, color: Colors.white, size: 21,
                  ),
                )
              : const Icon(Icons.bolt_rounded, color: Colors.white, size: 21),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('X-ONXY', style: TextStyle(color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              Text('YOUR FUTURE STARTS HERE', style: TextStyle(
                  color: Color(0xFF9EACCB), fontSize: 8, letterSpacing: 1.35,
                  fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        // Ganti tema sebelum login: chip tema aktif yang membuka ThemePage.
        ValueListenableBuilder<AppThemePreset>(
          valueListenable: AppThemeController.instance,
          builder: (context, active, _) {
            final shortName = active.name.split(' ').first.toUpperCase();
            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ThemePage()));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: active.card,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: active.primary.withOpacity(.75)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.palette_rounded, color: active.primary, size: 14),
                      const SizedBox(width: 6),
                      Text(shortName, style: TextStyle(color: active.text, fontSize: 9,
                          fontWeight: FontWeight.w900, letterSpacing: .8)),
                      const SizedBox(width: 3),
                      Icon(Icons.expand_more_rounded, color: active.muted, size: 13),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _logoHero(Color accent) {
    return AnimatedBuilder(
      animation: _float,
      builder: (context, _) => Transform.translate(
        offset: Offset(0, 5 - _float.value * 10),
        child: Center(
          child: Container(
            width: 170,
            height: 170,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [accent.withOpacity(.18), accent.withOpacity(.07), Colors.transparent],
              ),
            ),
            child: Container(
              width: 142,
              height: 142,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accent.withOpacity(.60), width: 1.5),
                boxShadow: [BoxShadow(color: accent.withOpacity(.26), blurRadius: 38, spreadRadius: 3)],
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(.20), width: 2),
                  color: const Color(0xFF0D1630),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/logo.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(Icons.bolt_rounded,
                      color: accent, size: 52),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroHeading(AppThemePreset theme) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [Colors.white, Color.lerp(Colors.white, theme.primary, .55)!],
          ).createShader(bounds),
          child: const Text('X-ONXY', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 46,
                  fontWeight: FontWeight.w900, letterSpacing: 3.5, height: 1.05)),
        ),
        const SizedBox(height: 9),
        const Text('ONE PLATFORM. MORE POSSIBILITIES.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFFA7E4FF), fontSize: 10,
              fontWeight: FontWeight.w900, letterSpacing: 1.6)),
        const SizedBox(height: 13),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Selamat datang di X-ONXY. Nikmati pengalaman aplikasi yang lebih modern, cepat, dan nyaman.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFC0CBE0), fontSize: 12, height: 1.55),
          ),
        ),
      ],
    );
  }

  Widget _featurePanel(AppThemePreset theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 17, 13, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF14203A).withOpacity(.90),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.primary.withOpacity(.32)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.13),
            blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.grid_view_rounded, color: theme.primary, size: 16),
              const SizedBox(width: 8),
              const Text('FEATURE HIGHLIGHTS', style: TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900,
                letterSpacing: 1)),
              const Spacer(),
              const Text('03 / 03', style: TextStyle(color: Color(0xFF93A6C7),
                  fontSize: 10, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _featureTile(
                accent: theme.primary,
                icon: Icons.phone_android_rounded,
                label: 'RAT',
                sub: 'Device tools',
              )),
              const SizedBox(width: 8),
              Expanded(child: _featureTile(
                accent: const Color(0xFF73DCBC),
                icon: Icons.verified_rounded,
                label: 'UPDATE',
                sub: 'Server optimal',
              )),
              const SizedBox(width: 8),
              Expanded(child: _featureTile(
                accent: const Color(0xFFFFB970),
                icon: FontAwesomeIcons.whatsapp,
                label: 'BUG',
                sub: 'WhatsApp tools',
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _featureTile({
    required Color accent,
    required IconData icon,
    required String label,
    required String sub,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 113),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.055),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(.09)),
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withOpacity(.15),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: accent.withOpacity(.35)),
            ),
            child: Center(child: Icon(icon, color: accent, size: 20)),
          ),
          const SizedBox(height: 9),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 11,
                fontWeight: FontWeight.w900, letterSpacing: .25)),
          const SizedBox(height: 3),
          Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFA3B2CE), fontSize: 9, height: 1.3)),
        ],
      ),
    );
  }

  Widget _primaryAction(Color accent) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const FingerprintIntroPage(nextPage: LoginPage(), phase: 'before_login')));
        },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          height: 66,
          decoration: AppThemeHelper.isNebulaTheme
              ? NebulaHoloDecor.panel(radius: 20, vivid: true, dark: true)
              : BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, Color.lerp(accent, const Color(0xFF2747A0), .40)!],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(.30)),
            boxShadow: [BoxShadow(color: accent.withOpacity(.32),
                blurRadius: 21, offset: const Offset(0, 9))],
          ),
          child: const Row(
            children: [
              SizedBox(width: 21),
              Icon(Icons.login_rounded, color: Colors.white, size: 25),
              SizedBox(width: 14),
              Expanded(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MASUK SEKARANG', style: TextStyle(
                    color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.w900, letterSpacing: .65)),
                  SizedBox(height: 3),
                  Text('Lanjutkan ke akun X-ONXY', style: TextStyle(
                      color: Color(0xFFEDF5FF), fontSize: 10)),
                ],
              )),
              Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 22),
              SizedBox(width: 21),
            ],
          ),
        ),
      ),
    );
  }

  Widget _secondaryActions(AppThemePreset theme) {
    return Row(
      children: [
        Expanded(child: _smallAction(
          icon: Icons.shopping_bag_outlined,
          title: 'BUY ACCESS',
          accent: theme.primary,
          onTap: _showBuyAksesSheet,
        )),
        const SizedBox(width: 12),
        Expanded(child: _smallAction(
          icon: Icons.headset_mic_rounded,
          title: 'BANTUAN',
          accent: const Color(0xFF87DFFA),
          onTap: () => _openUrl('https://t.me/DarkArmufa'),
        )),
      ],
    );
  }

  Widget _smallAction({
    required IconData icon,
    required String title,
    required Color accent,
    required VoidCallback onTap,
  }) {
    final t = AppThemeController.current;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(17),
        child: Ink(
          height: 59,
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: t.primary.withOpacity(.45)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 19),
              const SizedBox(width: 9),
              Flexible(child: Text(title, maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11,
                      fontWeight: FontWeight.w800, letterSpacing: .4))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _socialPanel(AppThemePreset theme) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Container(height: 1, color: Colors.white.withOpacity(.10))),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Text('CONNECT WITH US', style: TextStyle(
                  color: Color(0xFF94A4C3), fontSize: 9,
                  fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            ),
            Expanded(child: Container(height: 1, color: Colors.white.withOpacity(.10))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _socialButton(FontAwesomeIcons.telegram, 'Telegram', theme.primary,
                () => _openUrl('https://t.me/DarkArmufa')),
            const SizedBox(width: 12),
            _socialButton(FontAwesomeIcons.tiktok, 'TikTok', const Color(0xFFFF8BAC),
                () => _openUrl('https://tiktok.com/@manuver.xx')),
          ],
        ),
        const SizedBox(height: 23),
        const Text('POWERED BY @DARKARMUFA', textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8799B9), fontSize: 10,
                fontWeight: FontWeight.w800, letterSpacing: 1.4)),
      ],
    );
  }

  Widget _socialButton(IconData icon, String text, Color accent, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          decoration: BoxDecoration(
            color: const Color(0xFF152139),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withOpacity(.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FaIcon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(text, style: const TextStyle(color: Colors.white,
                  fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  // Pembelian tetap memakai flow QRIS dan katalog asli aplikasi.
  void _showBuyAksesSheet() => buy_access.showBuyAksesSheet(context);
}
