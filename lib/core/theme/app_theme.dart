import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ═══════════════════════════════════════════════════════════════════
// MODE TAMPILAN
// ═══════════════════════════════════════════════════════════════════
enum DisplayMode { original, comic3d, kerajaan }

class AppThemePreset {
  final String id;
  final String name;
  final String subtitle;
  final Color primary;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color card;
  final Color border;
  final Color text;
  final Color muted;
  final Brightness brightness;
  final DisplayMode mode;
  final bool isComic;

  final Color accentRed;
  final Color accentGreen;
  final Color accentBlue;
  final Color accentOrange;
  final Color accentPurple;
  final Color accentPink;

  const AppThemePreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.card,
    required this.border,
    required this.text,
    required this.muted,
    this.brightness = Brightness.light,
    required this.mode,
    this.isComic = false,
    Color? accentRed,
    Color? accentGreen,
    Color? accentBlue,
    Color? accentOrange,
    Color? accentPurple,
    Color? accentPink,
  })  : accentRed = accentRed ?? primary,
        accentGreen = accentGreen ?? primary,
        accentBlue = accentBlue ?? primary,
        accentOrange = accentOrange ?? primary,
        accentPurple = accentPurple ?? primary,
        accentPink = accentPink ?? primary;

  String get primaryHex    => _hex(primary);
  String get secondaryHex  => _hex(secondary);
  String get backgroundHex => _hex(background);
  String get surfaceHex    => _hex(surface);
  String get cardHex       => _hex(card);
  String get borderHex     => _hex(border);
  String get textHex       => _hex(text);

  static String _hex(Color c) =>
      '#${c.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
}

class AppThemes {
  // Emerald Ramadan: solid panels, separate semantic accents and warm gold.

  static const ramadanGold = Color(0xFFFFD675);
  static const ramadanMint = Color(0xFF9CE9BD);

  // TEMA NARUTO OPSIONAL: dasar hitam gelap, teks putih,
  // aksen kuning + ungu agar terasa lebih hidup dan tetap bergaya ninja.
  // Video diputar oleh NarutoVideoBackdrop di level MaterialApp.


  // Theme baru untuk instalasi baru. Tema X-ONXY Original di atas TIDAK diubah.
  // Putih + hitam sebagai fondasi; kuning dan merah sebagai aksen komik.


  // ═══════════════════════════════════════════════════════════════
  // MODERN 2026 — Aurora Glass (gelap) & Soft Light (terang)
  // Fondasi desain baru: permukaan kaca lembut, radius besar,
  // aksen indigo/mint, kontras tinggi tanpa garis komik tebal.
  // ═══════════════════════════════════════════════════════════════




  // ═══════════════════════════════════════════════════════════════
  // TIGA TEMA RESMI 2026 — pilihan tema aplikasi hanya ini.
  // 1) Ramadhan × Modern : hijau zamrud + emas di atas kaca modern.
  // 2) Crimson Noir      : merah menyala di atas arang gelap.
  // ═══════════════════════════════════════════════════════════════




  // ── Trek BGM per tema (satu trek untuk tiap tema) ─────────────────
  static const String ramadhanTrack = 'music/maher.mp3';
  static const String konohaTrack = 'music/naruto.mp3';

  /// Ramadhan → Maher, Konoha → Naruto, tema lain → Maher (trek netral).
  static String soundtrackFor(String themeId) =>
      themeId == konohaModern.id ? konohaTrack : ramadhanTrack;

  static const ramadhanModern = AppThemePreset(
    id: 'MODERN_RAMADHAN_2026',
    name: 'Ramadhan × Modern • Emerald',
    subtitle: 'Hijau zamrud · Emas · Kaca modern',
    primary: Color(0xFF2FD98B),
    secondary: Color(0xFFE9C46A),
    background: Color(0xFF05100C),
    surface: Color(0xFF0B1E16),
    card: Color(0xFF10291E),
    border: Color(0xFF1F4635),
    text: Color(0xFFEFFBF4),
    muted: Color(0xFF9BC7B2),
    brightness: Brightness.dark,
    mode: DisplayMode.original,
    accentRed: Color(0xFFFF8A5C),
    accentGreen: Color(0xFF2FD98B),
    accentBlue: Color(0xFF4FD1C5),
    accentOrange: Color(0xFFE9C46A),
    accentPurple: Color(0xFF57C9A5),
    accentPink: Color(0xFFD9B25F),
  );

  static const crimsonNoir = AppThemePreset(
    id: 'MODERN_CRIMSON_2026',
    name: 'Crimson Noir • Merah Gelap',
    subtitle: 'Merah menyala · Arang · Kontras tinggi',
    primary: Color(0xFFFF3B5C),
    secondary: Color(0xFFFF8A5C),
    background: Color(0xFF0A0507),
    surface: Color(0xFF170A10),
    card: Color(0xFF21101A),
    border: Color(0xFF3E1A26),
    text: Color(0xFFFFF2F4),
    muted: Color(0xFFC9A0AB),
    brightness: Brightness.dark,
    mode: DisplayMode.original,
    accentRed: Color(0xFFFF3B5C),
    accentGreen: Color(0xFF6FD08C),
    accentBlue: Color(0xFFFF7A9C),
    accentOrange: Color(0xFFFF8A5C),
    accentPurple: Color(0xFFD96BA8),
    accentPink: Color(0xFFFF6BA8),
  );

  /// Tema ketiga: Konoha × Modern — oranye di atas arang, memakai video Naruto
  /// (`assets/videos/naruto.mp4`) sebagai latar seluruh aplikasi.
  static const konohaModern = AppThemePreset(
    id: 'MODERN_KONOHA_2026',
    name: 'Konoha × Modern • Oranye',
    subtitle: 'Oranye Konoha · Arang · Latar Naruto',
    primary: Color(0xFFFF8A3D),
    secondary: Color(0xFFF2C14E),
    background: Color(0xFF0A0704),
    surface: Color(0xFF181009),
    card: Color(0xFF221509),
    border: Color(0xFF4A2C16),
    text: Color(0xFFFFF4E8),
    muted: Color(0xFFC9A98C),
    brightness: Brightness.dark,
    mode: DisplayMode.original,
    accentRed: Color(0xFFFF5A3C),
    accentGreen: Color(0xFF63C77A),
    accentBlue: Color(0xFF6FA8FF),
    accentOrange: Color(0xFFFF8A3D),
    accentPurple: Color(0xFFB07CFF),
    accentPink: Color(0xFFFF9EC4),
  );

  /// Satu-satunya daftar tema yang ditampilkan ke pengguna.
  static const mainCollection = <AppThemePreset>[
    ramadhanModern,
    crimsonNoir,
    konohaModern,
  ];

  // Legacy (tidak lagi dipilih pengguna; hanya untuk kompatibilitas id lama).







  static const all = <AppThemePreset>[
    ...mainCollection,
  ];


  static AppThemePreset byId(String id) {
    try {
      if (all.isEmpty) {
        debugPrint('🚨 AppThemes.all is EMPTY! Using default.');
        return ramadhanModern;
      }
      return all.firstWhere(
        (t) => t.id == id,
        orElse: () => ramadhanModern,
      );
    } catch (e) {
      debugPrint('🚨 byId error: $e — using default');
      return ramadhanModern;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
// CONTROLLER — FULL SAFETY (ANTI-CRASH)
// ═══════════════════════════════════════════════════════════════════
class AppThemeController extends ValueNotifier<AppThemePreset> {
  AppThemeController._() : super(AppThemes.ramadhanModern);
  static final AppThemeController instance = AppThemeController._();

  static AppThemePreset get current => instance.value;
  static AppThemePreset get defaultTheme => AppThemes.ramadhanModern;
  static bool _userThemeLoaded = false;
  static bool get isUserThemeLoaded => _userThemeLoaded;

  /// Apply the Modern default once after upgrading. Subsequent theme
  /// selections are retained, including a deliberate return to older themes.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const migrationKey = 'theme_two_options_applied_v1';
      final savedId = prefs.getString('app_theme_id');
      final migrated = prefs.getBool(migrationKey) ?? false;
      // Hanya tiga tema resmi; id lama otomatis dipindah ke tema hijau.
      final found = !migrated || savedId == null
          ? AppThemes.ramadhanModern
          : AppThemes.mainCollection
              .firstWhere((t) => t.id == savedId,
                  orElse: () => AppThemes.ramadhanModern);
      if (!migrated) {
        await prefs.setString('app_theme_id', found.id);
        await prefs.setBool(migrationKey, true);
      }
      value = found;
      _userThemeLoaded = true;
      debugPrint('Theme loaded: ${found.name}');
    } catch (e) {
      debugPrint('Theme load error: $e');
      value = AppThemes.ramadhanModern;
      _userThemeLoaded = true;
    }
  }

  Future<void> setTheme(AppThemePreset theme) async {
    try {
      value = theme;
      _userThemeLoaded = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_theme_id', theme.id);
      debugPrint('Theme saved: ${theme.name}');
    } catch (e) {
      debugPrint('Theme save error: $e');
    }
  }

  Future<void> reset() async {
    await setTheme(AppThemes.ramadhanModern);
  }
}

// ═══════════════════════════════════════════════════════════════════
// THEME DATA — Adaptive berdasarkan mode
// ═══════════════════════════════════════════════════════════════════
class AppThemeData {
  static ThemeData build(AppThemePreset p) {
    // Hanya tiga tema resmi (modern). Tidak ada cabang tema lama.
    return _buildModern(p);
  }

  // ═══════════════════════════════════════════════════════════════════
  // MODERN THEME — radius besar, bayangan lembut, tanpa garis komik.
  // ═══════════════════════════════════════════════════════════════════
  static ThemeData _buildModern(AppThemePreset p) {
    final dark = p.brightness == Brightness.dark;
    final onPrimary = dark ? const Color(0xFF07101F) : Colors.white;
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: p.brightness,
    ).copyWith(
      primary: p.primary,
      onPrimary: onPrimary,
      secondary: p.secondary,
      onSecondary: const Color(0xFF04211C),
      surface: p.card,
      onSurface: p.text,
      surfaceContainerHighest: p.surface,
      outline: p.border,
      outlineVariant: p.border.withOpacity(.55),
      error: p.accentRed,
    );

    final hairline = BorderSide(color: p.border.withOpacity(dark ? .9 : .75));
    final fieldRadius = BorderRadius.circular(16);
    final cardRadius = BorderRadius.circular(22);

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: p.background,
      fontFamily: 'Roboto',
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      splashFactory: InkSparkle.splashFactory,
      splashColor: p.primary.withOpacity(.10),
      highlightColor: p.primary.withOpacity(.06),
      iconTheme: IconThemeData(color: p.text, size: 22),
      dividerTheme: DividerThemeData(color: p.border.withOpacity(.55), thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.text, fontSize: 19, fontWeight: FontWeight.w700,
          letterSpacing: -.2, fontFamily: 'Roboto',
        ),
        iconTheme: IconThemeData(color: p.text),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: p.background,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: Colors.black.withOpacity(.35),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: cardRadius, side: hairline),
      ),
      textTheme: TextTheme(
        displaySmall: TextStyle(color: p.text, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.0),
        headlineMedium: TextStyle(color: p.text, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.7),
        headlineSmall: TextStyle(color: p.text, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.4),
        titleLarge: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.3),
        titleMedium: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -.1),
        titleSmall: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w500, height: 1.45),
        bodyMedium: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w400, height: 1.45),
        bodySmall: TextStyle(color: p.muted, fontSize: 11.5, fontWeight: FontWeight.w400, height: 1.4),
        labelLarge: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600),
        labelSmall: TextStyle(color: p.muted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: .6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w700, fontSize: 14, letterSpacing: .1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: onPrimary,
          elevation: 0,
          shadowColor: p.primary.withOpacity(.35),
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: p.border, width: 1.2),
          textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.text,
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: p.border.withOpacity(.8)),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.primary.withOpacity(.18),
        disabledColor: p.muted.withOpacity(.12),
        side: BorderSide(color: p.border.withOpacity(.8)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(color: p.text, fontFamily: 'Roboto', fontWeight: FontWeight.w600, fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: TextStyle(color: p.muted, fontWeight: FontWeight.w500),
        floatingLabelStyle: TextStyle(color: p.primary, fontWeight: FontWeight.w600),
        prefixIconColor: p.muted,
        suffixIconColor: p.muted,
        hintStyle: TextStyle(color: p.muted.withOpacity(.85), fontWeight: FontWeight.w400),
        border: OutlineInputBorder(borderRadius: fieldRadius, borderSide: hairline),
        enabledBorder: OutlineInputBorder(borderRadius: fieldRadius, borderSide: hairline),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: p.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: p.accentRed, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: p.accentRed, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.card,
        contentTextStyle: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border.withOpacity(.9)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shadowColor: Colors.black.withOpacity(.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: hairline),
        titleTextStyle: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.3),
        contentTextStyle: TextStyle(color: p.muted, fontSize: 13.5, height: 1.5),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.card,
        elevation: 18,
        showDragHandle: true,
        dragHandleColor: p.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.primary.withOpacity(.18),
        elevation: 0,
        height: 70,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(color: p.text, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: p.card,
        selectedItemColor: p.primary,
        unselectedItemColor: p.muted,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.primary,
        textColor: p.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: onPrimary,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
        linearTrackColor: p.surface,
        circularTrackColor: p.surface,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onPrimary : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primary : p.surface,
        ),
        trackOutlineColor: WidgetStatePropertyAll(p.border.withOpacity(.7)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.primary,
        inactiveTrackColor: p.surface,
        thumbColor: p.primary,
        overlayColor: p.primary.withOpacity(.14),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border.withOpacity(.9)),
        ),
        textStyle: TextStyle(color: p.text, fontSize: 12),
      ),
      shadowColor: Colors.black.withOpacity(.4),
      extensions: const [],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// 🎨 HELPER — DEFAULT vs CURRENT
// ═══════════════════════════════════════════════════════════════════
class AppThemeHelper {
  static Color get defaultPrimary    => AppThemeController.current.primary;
  static Color get defaultSecondary  => AppThemeController.current.secondary;
  static Color get defaultBackground => AppThemeController.current.background;
  static Color get defaultSurface    => AppThemeController.current.surface;
  static Color get defaultCard       => AppThemeController.current.card;
  static Color get defaultBorder     => AppThemeController.current.border;
  static Color get defaultText       => AppThemeController.current.text;
  static Color get defaultMuted      => AppThemeController.current.muted;

  static Color get primary    => AppThemeController.current.primary;
  static Color get secondary  => AppThemeController.current.secondary;
  static Color get background => AppThemeController.current.background;
  static Color get surface    => AppThemeController.current.surface;
  static Color get card       => AppThemeController.current.card;
  static Color get border     => AppThemeController.current.border;
  static Color get text       => AppThemeController.current.text;
  static Color get muted      => AppThemeController.current.muted;
  static bool get isRamadanTheme => AppThemeController.current.id == 'RAMADAN_EMERALD_2026';
  static bool get isDarkComicTheme => isRamadanTheme || isNarutoTheme;
  static bool get isNarutoTheme => AppThemeController.current.id == 'NARUTO_YELLOW_260';
  static bool get isKerajaanTheme => AppThemeController.current.id == 'KERAJAAN_MAJAPAHIT';
  static bool get isComicPopTheme =>
      isDarkComicTheme ||
      AppThemeController.current.id == 'COMIC_POP_2026' ||
      AppThemeController.current.id == 'COMIC_POP_V2_2026';
  static bool get isComicV2 => AppThemeController.current.id == 'COMIC_POP_V2_2026';
  static bool get isNebulaTheme => AppThemeController.current.id.startsWith('NEBULA_');
  static bool get isModernTheme => AppThemeController.current.id.startsWith('MODERN_');
  /// Tema Ramadhan × Modern (hijau zamrud) — memakai latar Ramadhan.
  static bool get isRamadhanTheme =>
      AppThemeController.current.id == 'MODERN_RAMADHAN_2026';
  /// Tema Crimson Noir (merah gelap).
  static bool get isCrimsonTheme =>
      AppThemeController.current.id == 'MODERN_CRIMSON_2026';
  /// Tema Konoha × Modern (oranye, latar Naruto).
  static bool get isKonohaTheme =>
      AppThemeController.current.id == 'MODERN_KONOHA_2026';
  static bool get isModernLight =>
      isModernTheme && AppThemeController.current.brightness == Brightness.light;
  static bool get isModernDark =>
      isModernTheme && AppThemeController.current.brightness == Brightness.dark;
  /// Tidak ada lagi berkas latar JPG legacy; semua latar memakai
  /// `ThemeBackdrop` sesuai tema aktif.
  static String? get backgroundAsset => null;
}