import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/xonxy_soundtrack_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/theme_backdrop.dart';

/// Halaman pemilih tema — tiga tema resmi:
/// 1) Ramadhan × Modern (hijau zamrud + emas, latar Ramadhan)
/// 2) Crimson Noir (merah menyala di atas arang, aurora merah)
/// 3) Konoha × Modern (oranye di atas arang, latar video Naruto)
///
/// Setiap kartu menampilkan pratinjau latar asli temanya.
class ThemePage extends StatefulWidget {
  const ThemePage({super.key});

  @override
  State<ThemePage> createState() => _ThemePageState();
}

class _ThemePageState extends State<ThemePage> {
  late AppThemePreset _selected;

  @override
  void initState() {
    super.initState();
    _selected = AppThemeController.current;
  }

  Future<void> _pick(AppThemePreset theme) async {
    if (_selected.id == theme.id) return;
    setState(() => _selected = theme);
    await AppThemeController.instance.setTheme(theme);
    _applySystemUI(theme);
    // Ganti BGM mengikuti tema: Ramadhan → Maher, Konoha → Naruto.
    unawaited(XonxySoundtrackService.instance.syncThemeAsset());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: theme.card,
        duration: const Duration(milliseconds: 1600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.primary.withOpacity(.55)),
        ),
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: theme.primary, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tema ${theme.name} aktif',
                style: TextStyle(
                  color: theme.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _applySystemUI(AppThemePreset t) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          t.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
      statusBarBrightness:
          t.brightness == Brightness.dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: t.card,
      systemNavigationBarIconBrightness:
          t.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = _selected;

    return DefaultTextStyle.merge(
      style: const TextStyle(
        fontFamily: 'Roboto',
        decoration: TextDecoration.none,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(t.background, t.primary, .10)!,
                t.background,
                Color.lerp(t.background, t.card, .55)!,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildTopBar(t),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                    children: [
                      _buildIntro(t),
                      const SizedBox(height: 18),
                      for (final preset in AppThemes.mainCollection) ...[
                        _ThemeOptionCard(
                          preset: preset,
                          active: preset.id == _selected.id,
                          onTap: () => _pick(preset),
                        ),
                        const SizedBox(height: 14),
                      ],
                      const SizedBox(height: 4),
                      _buildFooter(t),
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

  Widget _buildTopBar(AppThemePreset t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
      child: Row(
        children: [
          _iconButton(
            t: t,
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TEMA',
                  style: TextStyle(
                    color: t.text,
                    fontFamily: 'Astral',
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    letterSpacing: 2.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'TIGA GAYA RESMI',
                  style: TextStyle(
                    color: t.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 9.5,
                    letterSpacing: 2.2,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: t.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: t.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'AKTIF',
                  style: TextStyle(
                    color: t.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 9,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconButton({
    required AppThemePreset t,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.border),
          ),
          child: Icon(icon, color: t.text, size: 17),
        ),
      ),
    );
  }

  Widget _buildIntro(AppThemePreset t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(t.card, t.primary, .14)!, t.card],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: t.border.withOpacity(.9)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [t.primary, Color.lerp(t.primary, t.secondary, .75)!],
              ),
            ),
            child: Icon(Icons.palette_rounded, color: t.background, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih suasana aplikasi',
                  style: TextStyle(
                    color: t.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Hijau zamrud, merah gelap, atau oranye Konoha. Latar tiap '
                  'tema langsung terpasang di seluruh layar.',
                  style: TextStyle(
                    color: t.muted,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(AppThemePreset t) {
    return Row(
      children: [
        Icon(Icons.lock_outline_rounded, color: t.muted, size: 13),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            'Tema lama dihapus permanen. Pilihan tersimpan otomatis.',
            style: TextStyle(color: t.muted, fontSize: 10.5, height: 1.35),
          ),
        ),
      ],
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.preset,
    required this.active,
    required this.onTap,
  });

  final AppThemePreset preset;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = preset;
    final onSurface = t.text;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(t.card, t.primary, active ? .20 : .07)!,
                t.card,
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: active ? t.primary : t.border,
              width: active ? 1.8 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: active
                    ? t.primary.withOpacity(.26)
                    : Colors.black.withOpacity(.28),
                blurRadius: active ? 22 : 14,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _swatchStrip(t),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.name,
                          style: TextStyle(
                            color: onSurface,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                            letterSpacing: .4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          t.subtitle,
                          style: TextStyle(
                            color: t.muted,
                            fontSize: 10.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active ? t.primary : Colors.transparent,
                      border: Border.all(
                        color: active ? t.primary : t.border,
                        width: 1.6,
                      ),
                    ),
                    child: active
                        ? Icon(Icons.check_rounded,
                            color: t.background, size: 16)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _preview(t),
            ],
          ),
        ),
      ),
    );
  }

  Widget _swatchStrip(AppThemePreset t) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [t.primary, t.secondary, t.accentPink, t.primary],
        ),
      ),
      child: Center(
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: t.background,
          ),
        ),
      ),
    );
  }

  String _backdropLabel(String id) {
    switch (id) {
      case 'MODERN_RAMADHAN_2026':
        return 'Latar Ramadhan · langit malam + lentera';
      case 'MODERN_CRIMSON_2026':
        return 'Latar aurora merah';
      case 'MODERN_KONOHA_2026':
        return 'Latar video Naruto';
    }
    return 'Latar tema';
  }

  /// Pratinjau memakai latar asli tema (bukan sekadar kotak warna).
  Widget _preview(AppThemePreset t) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 124,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ThemeBackdrop(preset: t, withVideo: false),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    t.background.withOpacity(.24),
                    t.background.withOpacity(.68),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              t.primary,
                              Color.lerp(t.primary, t.secondary, .7)!,
                            ],
                          ),
                        ),
                        child: Icon(Icons.bolt_rounded,
                            color: t.background, size: 16),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 7,
                              width: 74,
                              decoration: BoxDecoration(
                                color: t.text.withOpacity(.85),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 6,
                              width: 118,
                              decoration: BoxDecoration(
                                color: t.muted.withOpacity(.60),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: t.primary,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          'PREVIEW',
                          style: TextStyle(
                            color: t.background,
                            fontWeight: FontWeight.w900,
                            fontSize: 8.5,
                            letterSpacing: .8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: t.card.withOpacity(.82),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: t.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wallpaper_rounded,
                            color: t.primary, size: 11),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _backdropLabel(t.id),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 8.5,
                              letterSpacing: .3,
                            ),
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
    );
  }
}
