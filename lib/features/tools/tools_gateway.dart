import '../../core/config/xonxy_role_labels.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/widgets/theme_backdrop.dart';
import 'package:flutter/material.dart';
import 'manage_server.dart';
import 'wifi_internal.dart';
import 'wifi_external.dart';
import 'ddos_panel.dart';
import 'nik_check.dart';
import '../media/tiktok_page.dart';
import '../media/instagram_page.dart';
import 'qr_gen.dart';
import 'domain_page.dart';
import 'spam_ngl.dart';
import 'phone_lookup.dart';
import 'email_osint.dart';
import 'ip_scanner.dart';
import 'port_scanner.dart';
import '../media/dracin_page.dart';
import '../media/anime.dart';
import '../media/hentai.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';
import '../accounts/info_page.dart';
import 'iqc_page.dart';
import '../media/am_prem_page.dart';

// ═══════════════════════════════════════════════════════════════
// ROLE COLOR
// ═══════════════════════════════════════════════════════════════
Color _getRoleColor(String role, AppThemePreset theme) {
  switch (role.toLowerCase()) {
    case 'developer':
    case 'moderator':
    case 'admin_atas':
    case 'high_admin':
    case 'staff':
    case 'founder':
    case 'kingz':
      return theme.accentPurple;
    case 'high owner':
    case 'owner':
      return theme.accentRed;
    case 'tk':
    case 'admin':
      return theme.accentBlue;
    case 'reseller':
      return theme.accentGreen;
    case 'vip':
      return theme.accentOrange;
    case 'member':
      return theme.muted;
    default:
      return theme.primary;
  }
}

// ═══════════════════════════════════════════════════════════════
// DATA MODEL
// ═══════════════════════════════════════════════════════════════
class _ToolCategory {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color topBarColor;
  final Color badgeColor;
  final String badgeText;
  final List<_ToolItem> Function() itemsBuilder;

  _ToolCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.topBarColor,
    required this.badgeColor,
    required this.badgeText,
    required this.itemsBuilder,
  });
}

class _ToolItem {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool comingSoon;

  _ToolItem({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.comingSoon = false,
  });
}

// ═══════════════════════════════════════════════════════════════
// TOOLS PAGE
// ═══════════════════════════════════════════════════════════════
class ToolsPage extends StatefulWidget {
  final String sessionKey;
  final String userRole;
  final List<Map<String, dynamic>> listDoos;

  ToolsPage({
    super.key,
    required this.sessionKey,
    required this.userRole,
    required this.listDoos,
  });

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  // ═══════════════════════════════════════════════════════════
  // KATEGORI — SESUAI TOOL ASLI (8 KATEGORI)
  // ═══════════════════════════════════════════════════════════
  late final List<_ToolCategory> _categories = [
    // 1. INFO
    _ToolCategory(
      id: 'info',
      title: 'INFO APP',
      subtitle: 'Tentang & Bantuan',
      icon: Icons.info_outline_rounded,
      topBarColor: kComicYellow,
      badgeColor: kComicYellow,
      badgeText: 'INFO',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.info_rounded,
            label: 'Info Aplikasi',
            accent: kComicYellow,
            onTap: () => _push(InfoPage(sessionKey: widget.sessionKey))),
      ],
    ),
    // 2. PANEL
    _ToolCategory(
      id: 'panel',
      title: 'PANEL',
      subtitle: 'Attack & Server',
      icon: Icons.flash_on_rounded,
      topBarColor: kComicRed,
      badgeColor: kComicRed,
      badgeText: 'FAST',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.flash_on_rounded,
            label: 'Attack Panel',
            accent: kComicRed,
            onTap: () => _push(AttackPanel(
                sessionKey: widget.sessionKey, listDoos: widget.listDoos))),
        _ToolItem(
            icon: Icons.gavel_rounded,
            label: 'Stress Test',
            accent: kComicRed,
            comingSoon: true,
            onTap: () {}),
      ],
    ),

    // 3. NETWORK
    _ToolCategory(
      id: 'network',
      title: 'NETWORK',
      subtitle: 'WiFi & Spam',
      icon: Icons.wifi_rounded,
      topBarColor: kComicBlue,
      badgeColor: kComicBlue,
      badgeText: 'WIFI',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.message_rounded,
            label: 'Spam NGL',
            accent: kComicRed,
            onTap: () => _push(NglPage())),
        _ToolItem(
            icon: Icons.wifi_off_rounded,
            label: 'WiFi Killer (Internal)',
            accent: kComicRed,
            onTap: () => _push(WifiKillerPage())),
        if (widget.userRole == 'vip' || widget.userRole == 'owner')
          _ToolItem(
              icon: Icons.router_rounded,
              label: 'WiFi Killer (External)',
              accent: kComicRed,
              onTap: () =>
                  _push(WifiInternalPage(sessionKey: widget.sessionKey))),
        _ToolItem(
            icon: Icons.sms_rounded,
            label: 'SMS Bomber',
            accent: kComicRed,
            comingSoon: true,
            onTap: () {}),
      ],
    ),

    // 4. OSINT
    _ToolCategory(
      id: 'osint',
      title: 'OSINT',
      subtitle: 'Investigation Tools',
      icon: Icons.search_rounded,
      topBarColor: kComicPurple,
      badgeColor: kComicPurple,
      badgeText: 'OSINT',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.badge_outlined,
            label: 'NIK Detail',
            accent: kComicPurple,
            onTap: () => _push(NikCheckerPage())),
        _ToolItem(
            icon: Icons.travel_explore_rounded,
            label: 'Domain OSINT',
            accent: kComicPurple,
            onTap: () => _push(DomainOsintPage())),
        _ToolItem(
            icon: Icons.person_search_rounded,
            label: 'Phone Lookup',
            accent: kComicPurple,
            onTap: () => _push(PhoneLookupPage())),
        _ToolItem(
            icon: Icons.alternate_email_rounded,
            label: 'Email OSINT',
            accent: kComicPurple,
            onTap: () => _push(EmailOsintPage())),
        _ToolItem(
            icon: Icons.fingerprint_rounded,
            label: 'Username Search',
            accent: kComicPurple,
            comingSoon: true,
            onTap: () {}),
      ],
    ),

    // 5. DOWNLOADER
    _ToolCategory(
      id: 'downloader',
      title: 'DOWNLOADER',
      subtitle: 'Social Media',
      icon: Icons.download_rounded,
      topBarColor: kComicBlue,
      badgeColor: kComicBlue,
      badgeText: 'DL',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.video_library_rounded,
            label: 'TikTok Video',
            accent: kComicBlue,
            onTap: () => _push(TiktokPage())),
        _ToolItem(
            icon: Icons.camera_alt_rounded,
            label: 'Instagram Downloader',
            accent: kComicBlue,
            onTap: () => _push(InstagramDownloaderPage())),
        _ToolItem(
            icon: Icons.music_note_rounded,
            label: 'YouTube Downloader',
            accent: kComicBlue,
            comingSoon: true,
            onTap: () {}),
      ],
    ),

    // 6. STREAMING
    _ToolCategory(
      id: 'streaming',
      title: 'STREAMING',
      subtitle: 'Motion & Telegram',
      icon: Icons.play_circle_rounded,
      topBarColor: kComicPurple,
      badgeColor: kComicPurple,
      badgeText: 'PLAY',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.animation_rounded,
            label: 'Anime',
            accent: kComicRed,
            onTap: () => _push(HomeAnimePage())),
        _ToolItem(
            icon: Icons.play_circle_rounded,
            label: 'Dracin',
            accent: kComicRed,
            onTap: () => _push(DracinPage())),
        _ToolItem(
            icon: Icons.telegram_rounded,
            label: 'Telegram Stream',
            accent: kComicRed,
            comingSoon: true,
            onTap: () {}),
      ],
    ),

    // 7. GENERATOR
    _ToolCategory(
      id: 'generator',
      title: 'GENERATOR',
      subtitle: 'Buat & Edit',
      icon: Icons.build_rounded,
      topBarColor: kComicRed,
      badgeColor: kComicRed,
      badgeText: 'GEN',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.qr_code_2_rounded,
            label: 'QR Generator',
            accent: kComicRed,
            onTap: () => _push(QrGeneratorPage())),
        _ToolItem(
            icon: Icons.movie_filter_rounded,
            label: 'AM PREM',
            accent: kComicBlue,
            onTap: () => _push(const AmPremPage())),
        _ToolItem(
          icon: Icons.chat_bubble_rounded,
          label: 'Iphone Quote',
          accent: kComicBlue,
          onTap: () => _push(IqcPage(role: widget.userRole)),
        ),
        _ToolItem(
            icon: Icons.text_fields_rounded,
            label: 'Text Generator',
            accent: kComicRed,
            comingSoon: true,
            onTap: () {}),
        _ToolItem(
            icon: Icons.image_rounded,
            label: 'Image Editor',
            accent: kComicRed,
            comingSoon: true,
            onTap: () {}),
      ],
    ),

    // 8. HOSTING
    _ToolCategory(
      id: 'hosting',
      title: 'HOSTING',
      subtitle: 'Panel & Ubot',
      icon: Icons.cloud_queue_rounded,
      topBarColor: kComicGreen,
      badgeColor: kComicGreen,
      badgeText: 'HOST',
      itemsBuilder: () => [
        _ToolItem(
            icon: Icons.dns_rounded,
            label: 'Manage Server',
            accent: kComicGreen,
            onTap: () => _push(ManageServerPage(keyToken: widget.sessionKey))),
        _ToolItem(
            icon: Icons.cloud_upload_rounded,
            label: 'Panel Hosting',
            accent: kComicGreen,
            comingSoon: true,
            onTap: () {}),
      ],
    ),
  ];

  void _push(Widget page) => Navigator.push(context, _slideRoute(page));

  void _openSheet(List<_ToolItem> items, AppThemePreset theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ToolSheet(items: items, theme: theme),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        final roleColor = _getRoleColor(widget.userRole, theme);
        final roleDisplay = xonxyRoleDisplay(widget.userRole).toUpperCase();

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              if (AppThemeHelper.isNebulaTheme)
                const Positioned.fill(child: ThemeBackdrop())
              else if (AppThemeHelper.isComicPopTheme)
                const Positioned.fill(child: ThemeBackdrop())
              else
                _buildAmbientBackground(theme),
              SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      if (AppThemeHelper.isNebulaTheme)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: NebulaModuleHeader(
                            code: 'X-ONXY  /  03',
                            title: 'Tools Gateway',
                            detail: 'Pilih modul untuk melihat kategori alat',
                          ),
                        )
                      else
                        _buildHeaderCard(theme),
                      const SizedBox(height: 20),
                      if (!AppThemeHelper.isNebulaTheme) ...[
                        _buildDividerLabel('TOOLS GATEWAY', theme),
                        const SizedBox(height: 14),
                      ],
                      _buildStatsBar(roleDisplay, roleColor, theme),
                      const SizedBox(height: 22),
                      _buildCategoriesHeader(theme),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _categories.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.89,
                          ),
                          itemBuilder: (ctx, i) =>
                              TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.95, end: 1),
                            duration: Duration(milliseconds: 350 + (i * 60)),
                            curve: Curves.easeOutBack,
                            builder: (_, value, child) => Transform.scale(
                              scale: value,
                              child: Opacity(
                                  opacity: value.clamp(0.0, 1.0), child: child),
                            ),
                            child: _buildCategoryCard(_categories[i], theme),
                          ),
                        ),
                      ),
                      const SizedBox(height: 110),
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

  Widget _buildAmbientBackground(AppThemePreset theme) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.94, end: 1.04),
              duration: const Duration(seconds: 4),
              curve: Curves.easeInOut,
              builder: (_, v, __) => Transform.scale(
                scale: v,
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        theme.primary.withOpacity(0.16),
                        Colors.transparent
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 180,
            left: -90,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1.03, end: 0.96),
              duration: const Duration(seconds: 5),
              curve: Curves.easeInOut,
              builder: (_, v, __) => Transform.scale(
                scale: v,
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        theme.secondary.withOpacity(0.14),
                        Colors.transparent
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── HEADER CARD ───
  Widget _buildHeaderCard(AppThemePreset theme) {
    final onPrimary =
        theme.brightness == Brightness.dark ? Colors.white : Colors.white;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.96, end: 1),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, value, child) => Transform.translate(
          offset: Offset(0, (1 - value) * 24),
          child: Opacity(opacity: value, child: child),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
                color: AppThemeHelper.isComicPopTheme
                    ? theme.border
                    : theme.border.withOpacity(.55),
                width: AppThemeHelper.isComicPopTheme ? 2.6 : 1.4),
            boxShadow: [
              BoxShadow(
                color: AppThemeHelper.isComicPopTheme
                    ? theme.border
                    : theme.primary.withOpacity(.18),
                blurRadius: AppThemeHelper.isComicPopTheme ? 0 : 24,
                offset: Offset(AppThemeHelper.isComicPopTheme ? 5 : 0,
                    AppThemeHelper.isComicPopTheme ? 5 : 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(27),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/banner.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [theme.primary, theme.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withOpacity(0.10),
                          theme.primary.withOpacity(0.28),
                          Colors.black.withOpacity(0.42),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.65),
                              width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: theme.primary.withOpacity(0.25),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: Image.asset(
                            'assets/images/logo.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppThemeController.current.card,
                              child: Icon(Icons.shield_rounded,
                                  color: theme.primary, size: 30),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.22)),
                              ),
                              child: Text(
                                'X-ONXY TOOLS',
                                style: TextStyle(
                                  color: onPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Astral',
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'TOOLS GATEWAY',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tools unik · Hosting · AI · OSINT · dan utilitas lainnya',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.84),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Astral',
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── DIVIDER ───
  Widget _buildDividerLabel(String label, AppThemePreset theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
              child: Container(
                  height: 1.2, color: theme.border.withOpacity(0.55))),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.card.withOpacity(0.9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: theme.border.withOpacity(0.6)),
              boxShadow: [
                BoxShadow(
                    color: theme.primary.withOpacity(0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.hub_rounded, color: theme.primary, size: 16),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Container(
                  height: 1.2, color: theme.border.withOpacity(0.55))),
        ],
      ),
    );
  }

  // ─── STATS BAR ───
  // ─── STATS BAR ───
  Widget _buildStatsBar(
      String roleDisplay, Color roleColor, AppThemePreset theme) {
    int totalTools = 0;
    for (final cat in _categories) {
      totalTools += cat.itemsBuilder().length;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        decoration: BoxDecoration(
          color: theme.card.withOpacity(0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.border.withOpacity(0.65), width: 1.2),
          boxShadow: [
            BoxShadow(
                color: theme.primary.withOpacity(0.14),
                blurRadius: 18,
                offset: const Offset(0, 12)),
          ],
        ),
        child: Row(
          children: [
            _buildStatItem('ROLE', roleDisplay, theme, valueColor: roleColor),
            _buildStatDivider(theme),
            _buildStatItem('JUMLAH\nMENU', '$totalTools TOOLS', theme),
            _buildStatDivider(theme),
            _buildStatItem('SESSION', 'READY', theme,
                valueColor: theme.accentGreen, showIcon: true),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, AppThemePreset theme,
      {Color? valueColor, bool showIcon = false}) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              fontFamily: 'Astral',
              letterSpacing: 0.4,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: valueColor ?? theme.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Astral',
                  height: 1.2,
                ),
              ),
              if (showIcon) ...[
                const SizedBox(width: 4),
                Icon(Icons.phone_android_rounded,
                    color: valueColor ?? theme.text, size: 14),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider(AppThemePreset theme) {
    return Container(
      width: 1.2,
      height: 36,
      color: theme.border.withOpacity(0.55),
    );
  }

  // ─── KATEGORI HEADER ───
  // ─── KATEGORI HEADER ───
  Widget _buildCategoriesHeader(AppThemePreset theme) {
    int totalTools = 0;
    for (final cat in _categories) {
      totalTools += cat.itemsBuilder().length;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KATEGORI MENU',
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih kategori menu yang Anda butuhkan.',
                  style: TextStyle(
                    color: theme.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Astral',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient:
                  LinearGradient(colors: [theme.primary, theme.secondary]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: theme.primary.withOpacity(0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: Text(
              '$totalTools MODULES',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── CATEGORY CARD ───
  // ─── CATEGORY CARD ───
  Widget _buildCategoryCard(_ToolCategory cat, AppThemePreset theme) {
    final accent =
        Color.lerp(cat.topBarColor, theme.primary, 0.28) ?? cat.topBarColor;
    return GestureDetector(
      onTap: () => _openSheet(cat.itemsBuilder(), theme),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: AppThemeHelper.isNebulaTheme
            ? NebulaHoloDecor.panel(radius: 24, vivid: true)
            : BoxDecoration(
                color: theme.card.withOpacity(0.97),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: theme.border.withOpacity(0.58), width: 1.2),
                boxShadow: [
                  BoxShadow(
                      color: accent.withOpacity(0.14),
                      blurRadius: 16,
                      offset: const Offset(0, 10)),
                ],
              ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 7,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [accent, theme.secondary]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            gradient:
                                LinearGradient(colors: [accent, theme.primary]),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                  color: accent.withOpacity(0.24),
                                  blurRadius: 12,
                                  offset: const Offset(0, 8)),
                            ],
                          ),
                          child: Icon(cat.icon, color: Colors.white, size: 26),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: theme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: theme.border.withOpacity(0.55)),
                          ),
                          child: Text(
                            cat.badgeText,
                            style: TextStyle(
                              color: theme.text,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral',
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      cat.title,
                      style: TextStyle(
                        color: theme.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                        letterSpacing: 0.2,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat.subtitle,
                      style: TextStyle(
                        color: theme.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Astral',
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TOOL SHEET
// ═══════════════════════════════════════════════════════════════
class _ToolSheet extends StatelessWidget {
  final List<_ToolItem> items;
  final AppThemePreset theme;
  const _ToolSheet({required this.items, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(kRadius2Xl)),
        border: Border.all(color: theme.border.withOpacity(0.65), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: theme.primary.withOpacity(0.18),
              blurRadius: 18,
              offset: const Offset(0, -4)),
        ],
      ),
      child: ClipRRect(
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(kRadius2Xl)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [theme.primary, theme.secondary]),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.grid_view_rounded,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daftar Tools',
                            style: TextStyle(
                                color: theme.text,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral')),
                        const SizedBox(height: 2),
                        Text('Pilih tool yang ingin dibuka',
                            style: TextStyle(
                                color: theme.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Astral')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) => _HDToolRow(
                  item: items[i],
                  theme: theme,
                  onTap: () {
                    Navigator.pop(ctx);
                    items[i].onTap();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TOOL ROW
// ═══════════════════════════════════════════════════════════════
class _HDToolRow extends StatefulWidget {
  final _ToolItem item;
  final AppThemePreset theme;
  final VoidCallback onTap;
  const _HDToolRow(
      {required this.item, required this.theme, required this.onTap});

  @override
  State<_HDToolRow> createState() => _HDToolRowState();
}

class _HDToolRowState extends State<_HDToolRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = widget.theme;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        transform: Matrix4.identity()..scale(_pressed ? 0.985 : 1.0),
        decoration: BoxDecoration(
          color: _pressed ? item.accent.withOpacity(0.12) : theme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: (_pressed ? item.accent : theme.border).withOpacity(0.6),
              width: 1.2),
          boxShadow: [
            BoxShadow(
              color: (_pressed ? item.accent : theme.primary).withOpacity(0.10),
              blurRadius: 12,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                item.accent,
                Color.lerp(item.accent, theme.secondary, 0.3) ?? item.accent
              ]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: item.accent.withOpacity(0.20),
                    blurRadius: 12,
                    offset: const Offset(0, 6)),
              ],
            ),
            child: Icon(item.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                  ),
                ),
                if (item.comingSoon)
                  Text(
                    'Coming Soon',
                    style: TextStyle(
                      color: theme.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Astral',
                    ),
                  ),
              ],
            ),
          ),
          item.comingSoon
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                        color: item.accent.withOpacity(0.35), width: 1),
                  ),
                  child: Text(
                    'SOON',
                    style: TextStyle(
                      color: item.accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                    ),
                  ),
                )
              : Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: theme.muted,
                  size: 14,
                ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// PAGE TRANSITION
// ═══════════════════════════════════════════════════════════════
PageRoute _slideRoute(Widget page) => PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: const Duration(milliseconds: 300),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position:
            Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
        ),
        child: child,
      ),
    );
