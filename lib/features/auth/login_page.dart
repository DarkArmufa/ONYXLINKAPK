import 'dart:convert';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/widgets/theme_backdrop.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../../api_config.dart';
import 'splash.dart';
import 'account_expiry_dialog.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/comic_pop_ui.dart';   // ✅ TAMBAHAN — buat AppThemeHelper

// ─── COMIC THEME ALIAS (pakai DEFAULT THEME — anti crash) ────────────────
class _C {
  static Color get bg         => AppThemeHelper.background;
  static Color get surface    => AppThemeHelper.card;
  static Color get card       => AppThemeHelper.card;
  static Color get border     => kComicBlack;
  static Color get borderLit  => kComicBlack;

  static Color get blueLight  => AppThemeHelper.primary;
  static Color get blueMid    => AppThemeHelper.primary;
  static Color get blueDark   => AppThemeHelper.primary;
  static Color get blueMuda   => AppThemeHelper.primary;
  static Color get redLight   => AppThemeHelper.primary;
  static Color get redDark    => AppThemeHelper.primary;

  static Color get blue       => AppThemeHelper.primary;
  static Color get red        => AppThemeHelper.primary;
  static Color get amber      => AppThemeController.current.secondary;

  static Color get text       => AppThemeHelper.text;
  static Color get textSub    => const Color(0xFF3A3A3A);
  static Color get textDim    => AppThemeController.current.muted;

  static LinearGradient get metalGrad => LinearGradient(
    colors: [
      AppThemeHelper.primary,
      AppThemeHelper.primary,
      AppThemeHelper.card,
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get accentGrad => LinearGradient(
    colors: [AppThemeHelper.primary, AppThemeHelper.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get redGrad => LinearGradient(
    colors: [AppThemeHelper.primary, AppThemeHelper.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with TickerProviderStateMixin {
  final userCtrl    = TextEditingController();
  final passCtrl    = TextEditingController();
  final _formKey    = GlobalKey<FormState>();

  bool _isLoading       = false;
  bool _obscurePass     = true;
  String? _androidId;


  late AnimationController _entranceCtrl;
  late AnimationController _logoCtrl;
  late AnimationController _btnCtrl;
  late AnimationController _shakeCtrl;

  late Animation<double> _fade;
  late Animation<Offset>  _slide;
  late Animation<double>  _logoGlow;
  late Animation<double>  _btnPulse;
  late Animation<double>  _shake;

  @override
  void initState() {
    super.initState();

    // Gunakan palet Comic Pop sejak halaman login.
    // Tidak ada pemilih tema dalam aplikasi.
    if (!AppThemeController.isUserThemeLoaded) {
      AppThemeController.instance.load();
    }


    _entranceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _fade  = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _entranceCtrl, curve: Curves.easeOutCubic));

    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat(reverse: true);
    _logoGlow = Tween<double>(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeInOut));

    _btnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _btnPulse = Tween<double>(begin: 1.0, end: 1.05)
        .animate(CurvedAnimation(parent: _btnCtrl, curve: Curves.easeInOut));

    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _shake = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -5.0),  weight: 2),
      TweenSequenceItem(tween: Tween(begin: -5.0, end: 5.0),   weight: 2),
      TweenSequenceItem(tween: Tween(begin: 5.0, end: 0.0),    weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut));

    _entranceCtrl.forward();
    _initLogin();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _logoCtrl.dispose();
    _btnCtrl.dispose();
    _shakeCtrl.dispose();
    userCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLogin() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      _androidId = info.id;

      final prefs     = await SharedPreferences.getInstance();
      final savedUser = prefs.getString('username');
      final savedPass = prefs.getString('password');
      final savedKey  = prefs.getString('key');

      if (savedUser != null && savedPass != null && savedKey != null) {
        try {
          final res  = await http.get(Uri.parse(
              '$baseUrl/myInfo?username=$savedUser&password=$savedPass&androidId=$_androidId&key=$savedKey'));
          final data = jsonDecode(res.body);

          if (data['expired'] == true && mounted) {
            await prefs.remove('key');
            await showAccountExpiryDialog(context,
              username: savedUser,
              password: savedPass,
              status: Map<String, dynamic>.from(data),
              onFinish: () {},
            );
          } else if (data['valid'] == true && mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => SplashScreen(
                  username: savedUser, password: savedPass,
                  role: data['role'], sessionKey: data['key'],
                  expiredDate: data['expiredDate'],
                  listBug:       _parseList(data['listBugNumber'] ?? data['listBug'] ?? []),
                  listBugNumber: _parseList(data['listBugNumber'] ?? data['listBug'] ?? []),
                  listBugGroup:  _parseList(data['listBugGroup'] ?? []),
                  listDoos:      _parseList(data['listDDoS']),
                  news:          _parseList(data['news']),
                )),
            );
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('⚠️ initLogin error: $e');
    }
  }

  List<Map<String, dynamic>> _parseList(dynamic raw) =>
      (raw as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final username = userCtrl.text.trim();
    final password = passCtrl.text.trim();

    setState(() => _isLoading = true);

    try {
      final res  = await http.post(
          Uri.parse('$baseUrl/validate'),
          body: {
            'username': username,
            'password': password,
            'androidId': _androidId ?? 'unknown',
          });
      final data = jsonDecode(res.body);

      if (data['expired'] == true) {
        _shakeCtrl.forward(from: 0);
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('key');
        if (mounted) await showAccountExpiryDialog(context,
          username: username,
          password: password,
          status: Map<String, dynamic>.from(data),
          onFinish: () {},
        );
      } else if (data['valid'] != true) {
        _shakeCtrl.forward(from: 0);
        final msg = (data['message'] ?? '').toString().toLowerCase();
        if (msg.contains('perangkat') || msg.contains('device') ||
            msg.contains('another')) {
          _showAlert(
            title: 'Sesi Aktif',
            message: 'Akun ini sedang login di perangkat lain.',
            type: _AlertType.warning,
          );
        } else {
          _showAlert(
            title: 'Login Gagal',
            message: 'Username atau password salah.',
            type: _AlertType.error,
          );
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        prefs.setString('username', username);
        prefs.setString('password', password);
        prefs.setString('key', data['key']);

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => SplashScreen(
                username: username, password: password,
                role: data['role'], sessionKey: data['key'],
                expiredDate: data['expiredDate'],
                listBug:       _parseList(data['listBugNumber'] ?? data['listBug'] ?? []),
                listBugNumber: _parseList(data['listBugNumber'] ?? data['listBug'] ?? []),
                listBugGroup:  _parseList(data['listBugGroup'] ?? []),
                listDoos:      _parseList(data['listDDoS']),
                news:          _parseList(data['news']),
              )),
          );
        }
      }
    } catch (_) {
      _shakeCtrl.forward(from: 0);
      _showAlert(
        title: 'Koneksi Error',
        message: 'Gagal terhubung ke server. Periksa jaringan Anda.',
        type: _AlertType.error,
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showAlert({
    required String title,
    required String message,
    required _AlertType type,
    bool showContact = false,
  }) {
    final Color accent = AppThemeController.current.primary;
    final color = switch (type) {
      _AlertType.error => const Color(0xFFFF758B),
      _AlertType.warning => const Color(0xFFFFC979),
      _AlertType.success => const Color(0xFF72E5B3),
    };
    final icon = switch (type) {
      _AlertType.error => Icons.error_outline_rounded,
      _AlertType.warning => Icons.warning_amber_rounded,
      _AlertType.success => Icons.check_circle_outline_rounded,
    };

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pesan',
      barrierColor: Colors.black.withOpacity(0.80),
      transitionDuration: const Duration(milliseconds: 290),
      transitionBuilder: (_, animation, __, child) => ScaleTransition(
        scale: Tween<double>(begin: 0.92, end: 1).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: FadeTransition(opacity: animation, child: child),
      ),
      pageBuilder: (ctx, _, __) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(23),
          decoration: BoxDecoration(
            color: AppThemeHelper.card,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: accent.withOpacity(0.23)),
            boxShadow: [BoxShadow(color: accent.withOpacity(0.13), blurRadius: 30)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 66, height: 66,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(21),
                color: color.withOpacity(0.13),
                border: Border.all(color: color.withOpacity(0.42)),
              ),
              child: Icon(icon, color: color, size: 34),
            ),
            const SizedBox(height: 17),
            Text(title, style: const TextStyle(color: Colors.white,
                fontSize: 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 9),
            Text(message, textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFD0D5E1), fontSize: 13, height: 1.5)),
            const SizedBox(height: 22),
            if (showContact) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Color.lerp(const Color(0xFF18284C), accent, 0.47)!,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await launchUrl(Uri.parse('https://t.me/DarkArmufa'),
                          mode: LaunchMode.externalApplication);
                    } catch (e) {
                      debugPrint('⚠️ Launch error: $e');
                    }
                  },
                  icon: const Icon(Icons.support_agent_rounded, size: 18),
                  label: const Text('HUBUNGI ADMIN'),
                ),
              ),
              const SizedBox(height: 11),
            ],
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: accent.withOpacity(0.23)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(showContact ? 'TUTUP' : 'OK'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // Latar memakai backdrop tema global (tanpa video legacy).
  Widget _safeVideoWidget() => const SizedBox.expand();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        final accent = theme.primary;
        return Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              if (!AppThemeHelper.isComicPopTheme && !AppThemeHelper.isNebulaTheme)
                Positioned.fill(child: _safeVideoWidget()),
              Positioned.fill(
                child: Container(color: theme.background.withOpacity(.05)),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.82, -0.82),
                      radius: 1.6,
                      colors: [theme.secondary.withOpacity(0.17), theme.background.withOpacity(0.0)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _logoCtrl,
                    builder: (context, _) {
                      return Stack(
                        children: [
                          Positioned(
                            right: -105 + _logoCtrl.value * 20,
                            top: -85,
                            child: _ambientOrb(accent, 260, 0.10),
                          ),
                          Positioned(
                            left: -110,
                            bottom: 80 + _logoCtrl.value * 20,
                            child: _ambientOrb(theme.secondary, 215, 0.08),
                          ),
                          Positioned(
                            top: 24,
                            right: 24,
                            child: Icon(Icons.add_rounded,
                                color: Colors.white.withOpacity(0.14), size: 22),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (AppThemeHelper.isNebulaTheme)
                const Positioned.fill(child: ThemeBackdrop())
              else if (AppThemeHelper.isComicPopTheme)
                const Positioned.fill(child: ThemeBackdrop()),
              SafeArea(
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: Center(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (AppThemeHelper.isNebulaTheme)
                                const NebulaModuleHeader(
                                  code: 'X-ONXY  /  01',
                                  title: 'Terminal Masuk',
                                  detail: 'Masuk ke akun X-ONXY',
                                )
                              else ...[
                                _buildTopBadge(theme),
                                const SizedBox(height: 24),
                                _buildLogo(theme),
                                const SizedBox(height: 18),
                                _buildHeading(theme),
                              ],
                              const SizedBox(height: 24),
                              AnimatedBuilder(
                                animation: _shake,
                                builder: (_, child) => Transform.translate(
                                  offset: Offset(_shake.value, 0),
                                  child: child,
                                ),
                                child: _buildForm(theme),
                              ),
                              const SizedBox(height: 23),
                              _buildFooter(theme),
                            ],
                          ),
                        ),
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

  Widget _ambientOrb(Color color, double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(opacity), color.withOpacity(0)],
        ),
      ),
    );
  }

  Widget _buildTopBadge(AppThemePreset theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: theme.card.withOpacity(0.96),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: AppThemeHelper.isComicPopTheme ? theme.border : theme.primary.withOpacity(.20),
          width: AppThemeHelper.isComicPopTheme ? 2.0 : 1.0),
        boxShadow: AppThemeHelper.isComicPopTheme
            ? [const BoxShadow(color: Color(0xFF191919), offset: Offset(3, 3))] : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: theme.primary,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: theme.primary.withOpacity(0.7), blurRadius: 10)],
          ),
        ),
        const SizedBox(width: 9),
        const Text('X-ONXY  /  ACCESS PORTAL',
          style: TextStyle(color: Colors.white, fontSize: 10,
              fontWeight: FontWeight.w800, letterSpacing: 1.1)),
      ]),
    );
  }

  Widget _buildLogo(AppThemePreset theme) {
    return AnimatedBuilder(
      animation: _logoGlow,
      builder: (_, __) => SizedBox(
        width: 130,
        height: 130,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.primary.withOpacity(0.15 + _logoGlow.value * 0.30)),
              boxShadow: [BoxShadow(color: theme.primary.withOpacity(_logoGlow.value * 0.16),
                  blurRadius: 28, spreadRadius: 3)],
            ),
          ),
          Transform.rotate(
            angle: math.pi * _logoCtrl.value * 0.15,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: theme.primary.withOpacity(0.55), width: 2),
              ),
            ),
          ),
          Hero(
            tag: 'logo',
            child: Container(
              width: 88,
              height: 88,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [const Color(0xFF202E50), Color.lerp(const Color(0xFF121C35), theme.primary, .30)!],
                ),
                borderRadius: BorderRadius.circular(27),
                border: Border.all(color: Colors.white.withOpacity(0.22)),
                boxShadow: [BoxShadow(color: theme.primary.withOpacity(0.22), blurRadius: 25)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset('assets/images/logo.png', fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(Icons.bolt_rounded,
                        color: theme.primary, size: 43)),
              ),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 9,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: const Color(0xFF173B34),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFF59E4B2).withOpacity(.6)),
              ),
              child: const Icon(Icons.check_rounded, color: Color(0xFF75F1C4), size: 16),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeading(AppThemePreset theme) {
    return Column(children: [
      Text.rich(
        TextSpan(children: [
          TextSpan(text: 'X-', style: TextStyle(color: AppThemeHelper.isRamadanTheme ? AppThemes.ramadanGold : theme.primary)),
          const TextSpan(text: 'ONXY', style: TextStyle(color: Colors.white)),
        ]),
        style: const TextStyle(fontSize: 37, fontWeight: FontWeight.w900,
            letterSpacing: 2.8, height: 1),
      ),
      const SizedBox(height: 10),
      const Text('YOUR DIGITAL COMMAND CENTER',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFFE0E4ED), fontSize: 10,
              fontWeight: FontWeight.w800, letterSpacing: 1.8)),
      const SizedBox(height: 8),
      const Text('Masuk dan lanjutkan aktivitasmu.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 12)),
    ]);
  }

  Widget _buildForm(AppThemePreset theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: AppThemeHelper.isNebulaTheme
        ? NebulaHoloDecor.panel(radius: 28, vivid: true)
        : BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.card, theme.surface],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppThemeHelper.isComicPopTheme
          ? theme.border : theme.primary.withOpacity(.22),
          width: AppThemeHelper.isComicPopTheme ? 2.6 : 1.1),
        boxShadow: [
          BoxShadow(color: AppThemeHelper.isComicPopTheme
              ? const Color(0xFF191919) : const Color(0xFF17264B).withOpacity(.12),
              blurRadius: AppThemeHelper.isComicPopTheme ? 0 : 32,
              offset: Offset(AppThemeHelper.isComicPopTheme ? 6 : 0,
                  AppThemeHelper.isComicPopTheme ? 7 : 17)),
          BoxShadow(color: theme.primary.withOpacity(0.09), blurRadius: 24),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: theme.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.primary.withOpacity(0.37)),
              ),
              child: Icon(Icons.lock_person_outlined, color: theme.primary, size: 23),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('LOGIN SEKARANG!', style: TextStyle(color: Colors.white,
                    fontSize: 20, fontWeight: FontWeight.w900)),
                SizedBox(height: 3),
                Text('Masukkan detail akun X-ONXY',
                    style: TextStyle(color: Color(0xFFD0D5E1), fontSize: 11)),
              ]),
            ),
          ]),
          const SizedBox(height: 24),
          _LoginField(
            controller: userCtrl,
            label: 'Username',
            icon: Icons.person_outline_rounded,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Username tidak boleh kosong' : null,
          ),
          const SizedBox(height: 15),
          _LoginField(
            controller: passCtrl,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            obscure: _obscurePass,
            onToggleObscure: () => setState(() => _obscurePass = !_obscurePass),
            validator: (v) => (v == null || v.isEmpty)
                ? 'Password tidak boleh kosong' : null,
          ),
          const SizedBox(height: 11),
          Row(children: [
            Icon(Icons.shield_outlined, size: 15,
                color: theme.primary.withOpacity(0.9)),
            const SizedBox(width: 7),
            const Expanded(child: Text('Akses menggunakan akun yang terdaftar.',
                style: TextStyle(color: Colors.white, fontSize: 10))),
          ]),
          const SizedBox(height: 23),
          _LoginButton(
            isLoading: _isLoading,
            pulseAnim: _btnPulse,
            onTap: _login,
          ),
        ]),
      ),
    );
  }

  Widget _buildFooter(AppThemePreset theme) {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.bolt_rounded, color: theme.primary, size: 16),
        const SizedBox(width: 7),
        Flexible(child: Text(
            'X-ONXY • ${theme.id == 'MODERN_CRIMSON_2026' ? 'CRIMSON EDITION' : theme.id == 'MODERN_KONOHA_2026' ? 'KONOHA EDITION' : 'EMERALD EDITION'}',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppThemeHelper.isNebulaTheme
              ? const Color(0xFFB8C9E8) : Colors.white, fontSize: 10))),
      ]),
      const SizedBox(height: 18),
      Text('© 2026  X-ONXY  •  FUTURE EXPERIENCE',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppThemeHelper.isNebulaTheme
              ? const Color(0xFFB8C9E8) : Colors.white, fontSize: 10,
              fontWeight: FontWeight.w700, letterSpacing: 0.5)),
    ]);
  }
}

// ─── LOGIN FIELD ─────────────────────────────────────────────────────────
class _LoginField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final String? Function(String?)? validator;

  const _LoginField({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.onToggleObscure,
    this.validator,
  });

  @override
  State<_LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<_LoginField> {
  bool _focused = false;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppThemeHelper.isRamadanTheme ? AppThemes.ramadanGold : AppThemeController.current.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 230),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        color: AppThemeHelper.isRamadanTheme
            ? (_focused ? const Color(0xFF234B36) : const Color(0xFF10261B))
            : (_focused ? const Color(0xFF242A34) : AppThemeController.current.surface),
        border: Border.all(
          color: _focused ? accent.withOpacity(0.75) : const Color(0xFF4B5566),
          width: _focused ? 1.6 : 1,
        ),
        boxShadow: _focused
            ? [BoxShadow(color: accent.withOpacity(0.14), blurRadius: 18)]
            : null,
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscure,
        validator: widget.validator,
        textInputAction: widget.obscure ? TextInputAction.done : TextInputAction.next,
        autofillHints: widget.onToggleObscure == null
            ? const [AutofillHints.username]
            : const [AutofillHints.password],
        style: const TextStyle(color: Colors.white, fontSize: 14,
            fontWeight: FontWeight.w700),
        cursorColor: accent,
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: const TextStyle(color: Colors.white, fontSize: 13),
          floatingLabelStyle: TextStyle(color: accent, fontSize: 13,
              fontWeight: FontWeight.w700),
          prefixIcon: Icon(widget.icon,
              color: _focused ? accent : const Color(0xFFD0D5E1), size: 20),
          suffixIcon: widget.onToggleObscure != null
              ? IconButton(
                  tooltip: widget.obscure ? 'Tampilkan password' : 'Sembunyikan password',
                  icon: Icon(widget.obscure
                      ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: _focused ? accent : const Color(0xFFD0D5E1), size: 21),
                  onPressed: widget.onToggleObscure,
                )
              : null,
          errorStyle: TextStyle(color: AppThemeHelper.isRamadanTheme ? const Color(0xFFFFA9AC) : const Color(0xFFB62543), fontSize: 11),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        ),
      ),
    );
  }
}

// ─── LOGIN BUTTON ────────────────────────────────────────────────────────
class _LoginButton extends StatefulWidget {
  final bool isLoading;
  final Animation<double> pulseAnim;
  final VoidCallback onTap;

  const _LoginButton({
    required this.isLoading,
    required this.pulseAnim,
    required this.onTap,
  });

  @override
  State<_LoginButton> createState() => _LoginButtonState();
}

class _LoginButtonState extends State<_LoginButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final Color accent = AppThemeController.current.primary;
    return GestureDetector(
      onTapDown: widget.isLoading ? null : (_) => setState(() => _down = true),
      onTapUp: widget.isLoading ? null : (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedBuilder(
        animation: widget.pulseAnim,
        builder: (_, __) => Transform.scale(
          scale: widget.isLoading || _down ? 1 : 0.99 + (widget.pulseAnim.value - 1) * 0.65,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            height: 57,
            decoration: AppThemeHelper.isNebulaTheme
              ? NebulaHoloDecor.panel(radius: 17, vivid: !_down, dark: true)
              : BoxDecoration(
              gradient: AppThemeHelper.isRamadanTheme
                  ? const LinearGradient(colors: [Color(0xFF286B49), Color(0xFF143B29)])
                  : AppThemeHelper.isNarutoTheme
                  ? const LinearGradient(colors: [Color(0xFF392C18), Color(0xFF24202A)])
                  : LinearGradient(colors: [
                      const Color(0xFF192A4F),
                      Color.lerp(const Color(0xFF243B69), accent, 0.52)!,
                    ]),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: AppThemeHelper.isDarkComicTheme
                  ? accent : Colors.white.withOpacity(0.18), width: AppThemeHelper.isDarkComicTheme ? 2.4 : 1),
              boxShadow: [BoxShadow(
                color: accent.withOpacity(_down || widget.isLoading ? 0.10 : 0.34),
                blurRadius: _down ? 8 : 22,
                offset: Offset(0, _down ? 3 : 8),
              )],
            ),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: widget.isLoading
                    ? SizedBox(
                        key: const ValueKey('loading'),
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5,
                            color: Colors.white),
                      )
                    : Row(
                        key: const ValueKey('ready'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.login_rounded, color: Colors.white, size: 21),
                          const SizedBox(width: 10),
                          Text('MASUK KE X-ONXY',
                            style: TextStyle(color: Colors.white, fontSize: 14,
                                fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                          const SizedBox(width: 9),
                          Icon(Icons.arrow_forward_rounded,
                              color: Colors.white, size: 18),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── GRADIENT BUTTON ────────────────────────────────────────────────────
class _GradBtn extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  const _GradBtn(
      {required this.label, required this.onTap, this.fullWidth = false});

  @override
  State<_GradBtn> createState() => _GradBtnState();
}

class _GradBtnState extends State<_GradBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 52,
          width: widget.fullWidth ? double.infinity : null,
          decoration: comicBox(
            bg: AppThemeHelper.primary,
            borderWidth: kBorderHeavy,
            shadowOffset: _down ? 0 : kShadowMd,
            radius: kRadiusLg,
          ),
          child: Center(
            child: Text(
              widget.label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14,
                letterSpacing: 0.5,
                fontFamily: 'Astral',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── OUTLINE BUTTON ─────────────────────────────────────────────────────
class _OutlineBtn extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  const _OutlineBtn(
      {required this.label, required this.onTap, this.fullWidth = false});

  @override
  State<_OutlineBtn> createState() => _OutlineBtnState();
}

class _OutlineBtnState extends State<_OutlineBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 52,
        width: widget.fullWidth ? double.infinity : null,
        decoration: comicBox(
          bg: _down ? AppThemeHelper.background : AppThemeHelper.card,
          borderWidth: kBorderHeavy,
          shadowOffset: _down ? 0 : kShadowMd,
          radius: kRadiusLg,
        ),
        child: Center(
          child: Text(
            widget.label,
            style: TextStyle(
              color: AppThemeHelper.text,
              fontWeight: FontWeight.w900,
              fontSize: 14,
              letterSpacing: 0.5,
              fontFamily: 'Astral',
            ),
          ),
        ),
      ),
    );
  }
}

enum _AlertType { error, warning, success }