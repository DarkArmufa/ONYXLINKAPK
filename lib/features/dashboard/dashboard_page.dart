import '../chat/story_grouping.dart';
import '../../core/widgets/ai_floating_bubble.dart';
import '../../core/widgets/liquid_glass_nav.dart';
import '../../core/widgets/theme_backdrop.dart';
import '../media/ai_gelombang_page.dart';
import 'dart:ui';
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:math' show Random;
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import '../../core/services/app_update.dart';
import '../../core/services/xonxy_call_service.dart';
import '../../app_version.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:carousel_slider/carousel_slider.dart' as carousel;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import 'package:better_player_enhanced/better_player.dart';

import '../../core/theme/comic_theme.dart';
import '../../api_config.dart';
import '../roles/admin_page.dart';
import '../roles/owner_page.dart';
import 'home_page.dart';
import '../roles/seller_page.dart';
import '../accounts/profile_page.dart';
import '../accounts/riwayat_page.dart';
import '../accounts/contact_page.dart';
import '../media/music_page.dart';
import '../chat/public_chat_page.dart';
import '../auth/change_password_page.dart';
import '../tools/tools_gateway.dart';
import '../auth/login_page.dart';
import '../auth/account_expiry_dialog.dart';
import '../auth/fingerprint_intro_page.dart';
import '../../core/services/xonxy_soundtrack_service.dart';
import '../../core/services/xonxy_notification_service.dart';
import '../../core/widgets/dashboard_music_strip.dart';
import '../sender/bug_sender.dart';
import '../media/al_quran.dart';
import '../media/anime.dart';
import '../sender/custom_payload.dart';
import '../accounts/thanks_to_page.dart';
import '../tools/tes_func_page.dart';
import '../roles/developer_page.dart';
import '../roles/kingz_page.dart';
import 'device_dashboard.dart';
import '../media/tiktok_page.dart';
import '../roles/founder_page.dart';
import '../roles/moderator_page.dart';
import '../roles/admin_atas_page.dart';
import '../roles/high_admin_page.dart';
import '../roles/mafia_page.dart';
import '../roles/staff_page.dart';

import '../roles/high_owner_page.dart';
import '../roles/tk_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ramadan_backdrop.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/widgets/future_dashboard_widgets.dart';
import '../accounts/theme_page.dart';
import '../chat/chat_user.dart';
import '../accounts/notification_page.dart';
import '../tools/spam_otp_page.dart';
import '../tools/nokos_page.dart';
import '../tools/smm_page.dart';
import '../media/github_builder_page.dart';
import '../tools/tools_storan_page.dart';
import '../accounts/wallet_page.dart';
import '../chat/linkgb_page.dart';
import '../benefits/vip_benefits_page.dart';
import '../benefits/upgrade_role_page.dart';

// ─── COLORS (COMIC THEME) — DYNAMIC ──────────────────────────────
Color get kBg => kComicCream2;
Color get kCard => kComicCream;
Color get kCardAlt => kComicCream;
Color get kBorder => kComicBlack;
Color get kCyan => kComicRed;
Color get kGreen => kComicGreen;
Color get kPink => kComicPink;
Color get kOrange => kComicOrange;
Color get kBlue => kComicBlue;
Color get kPurple => kComicPurple;
Color get kYellow => kComicYellow;
Color get kWhite => kComicWhite;
Color get kWhite54 => AppThemeHelper.isDarkComicTheme
    ? const Color(0xFFF0F2FF)
    : AppThemeController.current.muted;
Color get kWhite24 => AppThemeHelper.isDarkComicTheme
    ? const Color(0xFFC9CCDE)
    : AppThemeController.current.muted.withOpacity(.45);
Color get kRed => kComicRed;
Color get kLiveBlue => kComicBlue;
Color get kLiveRed => kComicRed;
Color get kLiveYellow => kComicYellow;

// ─── ROLE HELPERS ──────────────────────────────────────────────────
const List<String> allRoles = [
  'developer',
  'staff',
  'mafia',
  'high_admin',
  'admin_atas',
  'moderator',
  'founder',
  'kingz',
  'high owner',
  'owner',
  'tk',
  'admin',
  'reseller',
  'vip',
  'member',
  'free',
];

const Map<String, int> roleLevel = {
  'free': 0,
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

IconData _roleIcon(String role) {
  switch (role.toLowerCase()) {
    case 'developer':
      return Icons.code_rounded;
    case 'moderator':
      return Icons.shield_rounded;
    case 'admin_atas':
      return Icons.admin_panel_settings_rounded;
    case 'high_admin':
      return Icons.verified_user_rounded;
    case 'mafia':
      return Icons.local_police_rounded;
    case 'staff':
      return Icons.military_tech_rounded;
    case 'founder':
      return Icons.workspace_premium_rounded;
    case 'kingz':
      return Icons.emoji_events;
    case 'high owner':
      return Icons.stars_rounded;
    case 'owner':
      return Icons.workspace_premium_rounded;
    case 'tk':
      return Icons.security_rounded;
    case 'admin':
      return Icons.admin_panel_settings_rounded;
    case 'reseller':
      return Icons.storefront_rounded;
    case 'vip':
      return Icons.star_rounded;
    case 'free':
      return Icons.hourglass_bottom_rounded;
    case 'member':
      return Icons.person_rounded;
    default:
      return Icons.person_rounded;
  }
}

String _roleDisplayName(String role) {
  switch (role.toLowerCase()) {
    case 'developer':
      return 'Developer';
    case 'moderator':
      return 'Moderator';
    case 'admin_atas':
      return 'Admin';
    case 'high_admin':
      return 'High Admin';
    case 'mafia':
      return 'Mafia';
    case 'staff':
      return 'Staff';
    case 'founder':
      return 'Founder';
    case 'kingz':
      return 'Kingz';
    case 'high owner':
      return 'High Owner';
    case 'owner':
      return 'Owner';
    case 'tk':
      return 'TK';
    case 'admin':
      return 'Partner';
    case 'reseller':
      return 'Reseller';
    case 'vip':
      return 'VIP';
    case 'free':
      return 'Free';
    case 'member':
      return 'Member';
    default:
      return role.toUpperCase();
  }
}

// ─── GRID PATTERN PAINTER ─────────────────────────────────────────
class _GridPatternPainter extends CustomPainter {
  final Color gridColor;
  final Color lineColor;
  final double spacing;
  const _GridPatternPainter({
    required this.gridColor,
    required this.lineColor,
    required this.spacing,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final paintGrid = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    final paintLines = Paint()
      ..color = lineColor
      ..strokeWidth = 0.4
      ..style = PaintingStyle.stroke;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paintGrid);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintGrid);
    }
    for (
      double x = -size.height;
      x < size.width + size.height;
      x += spacing * 2
    ) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paintLines,
      );
    }
    for (
      double x = -size.height;
      x < size.width + size.height;
      x += spacing * 2
    ) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paintLines,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ─── ANIMATED DOT ──────────────────────────────────────────────────
class _AnimatedDot extends StatefulWidget {
  final Color color;
  final double size;
  const _AnimatedDot({required this.color, this.size = 6});
  @override
  State<_AnimatedDot> createState() => _AnimatedDotState();
}

class _AnimatedDotState extends State<_AnimatedDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _a = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color,
        boxShadow: [
          BoxShadow(
            color: widget.color.withOpacity(0.8),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
    ),
  );
}

// ─── LIVE ANIMATED DOT ─────────────────────────────────────────────
class _LiveAnimatedDot extends StatefulWidget {
  final double size;
  const _LiveAnimatedDot({this.size = 8});
  @override
  State<_LiveAnimatedDot> createState() => _LiveAnimatedDotState();
}

class _LiveAnimatedDotState extends State<_LiveAnimatedDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;
  late List<Color> _colors;
  int _colorIndex = 0;

  @override
  void initState() {
    super.initState();
    _colors = [kLiveBlue, kLiveRed, kLiveYellow];
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _a = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
    Timer.periodic(const Duration(milliseconds: 800), (timer) {
      if (mounted)
        setState(() => _colorIndex = (_colorIndex + 1) % _colors.length);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _colors[_colorIndex],
        boxShadow: [
          BoxShadow(
            color: _colors[_colorIndex].withOpacity(0.8),
            blurRadius: 12,
            spreadRadius: 3,
          ),
        ],
      ),
    ),
  );
}

// ─── PRAYER TIME SERVICE ──────────────────────────────────────────
class PrayerTimeService {
  static Future<Map<String, dynamic>> fetchPrayerTimes(String city) async {
    final now = DateTime.now();
    final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
      'city': city,
      'country': 'ID',
      'method': '11',
      'day': '${now.day}',
      'month': '${now.month}',
      'year': '${now.year}',
    });
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (_) {}
    return {};
  }
}

// ─── MODERN CLOCK ───────────────────────────────────────────────────────
class ModernDashboardClock extends StatefulWidget {
  const ModernDashboardClock({super.key});

  @override
  State<ModernDashboardClock> createState() => _ModernDashboardClockState();
}

class _ModernDashboardClockState extends State<ModernDashboardClock> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final seconds = now.second.toString().padLeft(2, '0');
    final date =
        '${_dayName(now.weekday)}, ${now.day.toString().padLeft(2, '0')} ${_monthName(now.month)} ${now.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.card.withOpacity(0.92),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: theme.border.withOpacity(0.7)),
          boxShadow: [
            BoxShadow(
              color: theme.primary.withOpacity(0.14),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 92,
              height: 92,
              child: CustomPaint(
                painter: _AnalogClockPainter(
                  now: now,
                  accent: theme.primary,
                  ink: theme.text,
                  track: theme.border,
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WAKTU SEKARANG',
                    style: TextStyle(
                      color: theme.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        time,
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        seconds,
                        style: TextStyle(
                          color: theme.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date,
                    style: TextStyle(
                      color: theme.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.schedule_rounded, color: theme.primary, size: 22),
          ],
        ),
      ),
    );
  }

  String _dayName(int day) => const [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ][day - 1];
  String _monthName(int month) => const [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ][month - 1];
}

class _AnalogClockPainter extends CustomPainter {
  const _AnalogClockPainter({
    required this.now,
    required this.accent,
    required this.ink,
    required this.track,
  });
  final DateTime now;
  final Color accent;
  final Color ink;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final face = Paint()..color = track.withOpacity(0.18);
    canvas.drawCircle(center, radius, face);
    final ring = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius - 2, ring);
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final start =
          center +
          Offset(
            math.sin(angle) * (radius - 10),
            -math.cos(angle) * (radius - 10),
          );
      final end =
          center +
          Offset(
            math.sin(angle) * (radius - (i % 3 == 0 ? 17 : 13)),
            -math.cos(angle) * (radius - (i % 3 == 0 ? 17 : 13)),
          );
      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = ink.withOpacity(i % 3 == 0 ? 0.9 : 0.45)
          ..strokeWidth = i % 3 == 0 ? 2 : 1,
      );
    }
    _hand(
      canvas,
      center,
      radius * 0.48,
      (now.hour % 12 + now.minute / 60) * math.pi / 6,
      ink,
      3.2,
    );
    _hand(
      canvas,
      center,
      radius * 0.68,
      (now.minute + now.second / 60) * math.pi / 30,
      ink,
      2.2,
    );
    _hand(
      canvas,
      center,
      radius * 0.75,
      now.second * math.pi / 30,
      accent,
      1.4,
    );
    canvas.drawCircle(center, 3.5, Paint()..color = accent);
  }

  void _hand(
    Canvas canvas,
    Offset center,
    double length,
    double angle,
    Color color,
    double width,
  ) {
    final end =
        center + Offset(math.sin(angle) * length, -math.cos(angle) * length);
    canvas.drawLine(
      center,
      end,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _AnalogClockPainter oldDelegate) =>
      oldDelegate.now.second != now.second ||
      oldDelegate.accent != accent ||
      oldDelegate.ink != ink;
}

// ─── DASHBOARD PAGE ─────────────────────────────────────────────────

class HologramTypewriter extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Duration charDelay;

  const HologramTypewriter({
    super.key,
    required this.text,
    required this.style,
    this.charDelay = const Duration(milliseconds: 70),
  });

  @override
  State<HologramTypewriter> createState() => _HologramTypewriterState();
}

class _HologramTypewriterState extends State<HologramTypewriter> {
  String _shown = '';
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _runTypewriter();
  }

  void _runTypewriter() {
    _shown = '';
    _idx = 0;
    _timer?.cancel();
    _timer = Timer.periodic(widget.charDelay, (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_idx < widget.text.length) {
        setState(() {
          _shown = widget.text.substring(0, _idx + 1);
          _idx++;
        });
      } else {
        t.cancel();
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) _runTypewriter();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            _shown,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: widget.style,
          ),
        ),
        Text('|', style: widget.style.copyWith(fontSize: (widget.style.fontSize ?? 12) * 0.75)),
      ],
    );
  }
}


class DashboardPage extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugNumber;
  final List<Map<String, dynamic>> listBugGroup;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;

  const DashboardPage({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.listBug,
    List<Map<String, dynamic>>? listBugNumber,
    List<Map<String, dynamic>>? listBugGroup,
    required this.listDoos,
    required this.sessionKey,
    required this.news,
  }) : listBugNumber = listBugNumber ?? listBug,
       listBugGroup = listBugGroup ?? const [];

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

// ─── DASHBOARD PAGE STATE ──────────────────────────────────────────
class _DashboardPageState extends State<DashboardPage>
    with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final ImagePicker _imagePicker = ImagePicker();
  List<Map<String, dynamic>> _myStatuses = [];
  List<Map<String, dynamic>> _otherStatuses = [];

  static Color _cardStatus = AppThemeController.current.card;
  static const Color _accentStatus = Color(0xFFE7352F);
  static const Color _accentLightStatus = Color(0xFF2E86DE);
  static Color _textStatus = AppThemeController.current.text;
  static Color _textMutedStatus = AppThemeController.current.muted;
  static const Color _bgStatus = Color(0xFF0A0C12);

  late String sessionKey, username, password, role, expiredDate;
  late List<Map<String, dynamic>> listBug,
      listBugNumber,
      listBugGroup,
      listDoos;
  late List<dynamic> newsList;

  late AnimationController _navRevealController;
  late Animation<double> _navRevealAnimation;
  bool _isNavVisible = true;
  Timer? _navAutoHideTimer;

  Offset? _pagePointerStart;
  int? _pagePointerStartMs;

  late AnimationController _leviFloatCtrl;
  late Animation<double> _leviFloatAnim;

  late WebSocketChannel channel;
  String androidId = 'unknown';
  File? _profileImage;

  int _onlineCount = 0;
  int _navIndex = 0;
  int onlineUsers = 0;
  int activeSender = 0;
  int activeConns = 0;
  Timer? _storyTimer;
  Timer? _senderTimer;
  Timer? _accountExpiryTimer;
  bool _accountExpiryShown = false;
  int _carouselCurrentIndex = 0;

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  Timer? _statsTimer;
  late PageController _newsPageCtrl;
  int _newsPageViewKey = 0;
  double _currentNewsPage = 0.0;
  late PageController _qaPageCtrl;
  double _currentQaPage = 0.0;

  double _weatherTemp = 27.0;
  String _weatherCity = 'Jakarta';
  String _vpsRamUsed = '0GB';
  String _vpsRamTotal = '0GB';
  String _vpsCpuLoad = '0.0';
  String _ratRamUsed = '0 MB';
  int _ratTargetActive = 0;
  int _ratTargetTotal = 0;
  Timer? _statsUpdateTimer;
  Timer? _weatherTimer;

  bool _locationLoading = false;
  bool _locationGranted = false;
  String _prayerCity = 'Surabaya';
  Map<String, String> _prayerTimes = {};
  String _nextPrayerLabel = '';
  String _nextPrayerTime = '';
  bool _prayerLoading = true;
  Map<String, dynamic>? _hadith;
  bool _hadithLoading = true;
  int _lastHadithNumber = 0;

  String _deviceModel = 'Unknown';
  String _androidVersion = 'Unknown';
  String _batteryLevel = '--%';
  String _batteryStatus = 'Unknown';
  int _batteryPercent = 0;
  String _networkType = 'Unknown';
  int _networkStrength = 85;
  int _signalStrength = 85;
  int _usedRamMb = 2340;
  int _totalRamMb = 4096;
  int _totalStorageGb = 128;
  int _freeStorageGb = 42;
  String _ramTotal = '0MB';
  String _ramUsed = '0MB';
  String _storageTotal = '0GB';
  String _storageUsed = '0GB';
  bool _isCharging = false;
  bool _deviceInfoLoaded = false;

  String get _batteryDisplay {
    if (!_deviceInfoLoaded) return 'Loading...';
    if (_batteryLevel == '--%' || _batteryStatus == 'Unknown') return '--%';
    return '$_batteryLevel $_batteryStatus';
  }

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      XonxyFloatingAiSession.startSession(sessionKey);
      // Minta izin sekali saat masuk dashboard. Setelah diizinkan,
      // notifikasi umum dan Chat Private langsung dijalankan oleh service.
      unawaited(
        XonxyNotificationService.instance.attachSession(
          username: widget.username,
          sessionKey: sessionKey,
        ),
      );
      // Panggilan suara: sambungkan signaling agar dering masuk langsung tampil.
      unawaited(
        XonxyCallService.instance.attach(
          sessionKey: sessionKey,
          username: widget.username,
          androidId: androidId,
        ),
      );
    });
    username = widget.username;
    password = widget.password;
    role = widget.role;
    expiredDate = widget.expiredDate;
    listBug = widget.listBug;
    listBugNumber = widget.listBugNumber;
    listBugGroup = widget.listBugGroup;
    listDoos = widget.listDoos;
    newsList = widget.news;
    _fetchWeather();
    _fetchVpsStats();
    _statsUpdateTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _fetchVpsStats(),
    );
    _weatherTimer = Timer.periodic(
      const Duration(minutes: 30),
      (_) => _fetchWeather(),
    );

    _leviFloatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _leviFloatAnim = Tween<double>(
      begin: -3.0,
      end: 3.0,
    ).animate(CurvedAnimation(parent: _leviFloatCtrl, curve: Curves.easeInOut));

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _navRevealController = AnimationController(
      duration: const Duration(milliseconds: 420),
      vsync: this,
    );
    _navRevealAnimation = CurvedAnimation(
      parent: _navRevealController,
      curve: Curves.easeOutCubic,
    );
    _navRevealController.forward();

    _newsPageCtrl = PageController(viewportFraction: 0.88, initialPage: 0);
    _newsPageCtrl.addListener(() {
      if (mounted) setState(() => _currentNewsPage = _newsPageCtrl.page ?? 0.0);
    });

    _qaPageCtrl = PageController(viewportFraction: 0.88, initialPage: 0);
    _qaPageCtrl.addListener(() {
      if (mounted) setState(() => _currentQaPage = _qaPageCtrl.page ?? 0.0);
    });

    _initAndroidId();
    _accountExpiryTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _checkAccountExpiry(),
    );
    _loadProfileImage();
    _detectLocationAndFetchPrayer();
    _fetchRandomHadith();
    _loadDeviceInfo();

    _fetchStories();
    _storyTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _fetchStories();
    });

    _fetchSenderStats();
    _senderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _fetchSenderStats();
    });
  }

  @override
  void dispose() {
    if (XonxyFloatingAiSession.activeSession.value == sessionKey) {
      XonxyFloatingAiSession.endSession();
    }
    _navAutoHideTimer?.cancel();
    _navRevealController.dispose();
    _statsTimer?.cancel();
    _senderTimer?.cancel();
    _accountExpiryTimer?.cancel();
    _storyTimer?.cancel();
    channel.sink.close(status.goingAway);
    _fadeCtrl.dispose();
    _pulseCtrl.dispose();
    _newsPageCtrl.dispose();
    _qaPageCtrl.dispose();
    _leviFloatCtrl.dispose();
    _statsUpdateTimer?.cancel();
    _weatherTimer?.cancel();
    debugPrint('✅ Story video cleanup');
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // REAL-TIME DATA FETCHERS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Fetch Weather (auto-update tiap 30 menit)
  Future<void> _fetchWeather() async {
    try {
      // Pakai wttr.in — gratis, tidak perlu API key
      final res = await http
          .get(Uri.parse('https://wttr.in/?format=j1'))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        final current = data['current_condition']?[0];
        final temp =
            double.tryParse(current?['temp_C']?.toString() ?? '27') ?? 27.0;

        setState(() {
          _weatherTemp = temp;
        });
      }
    } catch (e) {
      debugPrint('❌ Weather error: $e');
    }
  }

  /// Fetch VPS Stats (X-ONXY + RAT)
  Future<void> _fetchVpsStats() async {
    try {
      // Fetch stats dari server
      final res = await http
          .get(Uri.parse('$baseUrl/api/sender/stats?key=$sessionKey'))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          // Update sender count
          setState(() {
            activeSender = data['activeSender'] ?? activeSender;
            activeConns = data['activeConnections'] ?? activeConns;
          });
        }
      }

      // Fetch RAT targets
      final ratRes = await http
          .get(Uri.parse('$baseUrl/rat/my-devices?key=$sessionKey'))
          .timeout(const Duration(seconds: 10));

      if (ratRes.statusCode == 200 && mounted) {
        final ratData = jsonDecode(ratRes.body);
        if (ratData['valid'] == true) {
          final devices = List<dynamic>.from(ratData['devices'] ?? []);
          final online = devices.where((d) => d['online'] == true).length;

          setState(() {
            _ratTargetActive = online;
            _ratTargetTotal = devices.length;
          });
        }
      }
    } catch (e) {
      debugPrint('❌ VPS stats error: $e');
    }
  }

  /// Format RAM dengan GB/MB
  String _formatRam(double mb) {
    if (mb >= 1024) {
      return '${(mb / 1024).toStringAsFixed(1)}GB';
    }
    return '${mb.toStringAsFixed(0)}MB';
  }

  // ─── DEVICE INFO ──────────────────────────────────────────────────
  Future<void> _loadDeviceInfo() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;

      setState(() {
        _deviceModel = androidInfo.model.isNotEmpty
            ? androidInfo.model
            : androidInfo.manufacturer;
        _androidVersion = 'API ${androidInfo.version.sdkInt}';
        _deviceInfoLoaded = true;
      });

      try {
        final battery = Battery();
        _batteryPercent = await battery.batteryLevel;
        _batteryLevel = '$_batteryPercent%';

        final state = await battery.batteryState;
        _isCharging = state == BatteryState.charging;
        _batteryStatus = _isCharging ? 'Charging' : 'Discharging';

        setState(() {});
      } catch (e) {
        print('Battery error: $e');
        setState(() {});
      }

      try {
        final networkInfo = NetworkInfo();
        final wifiName = await networkInfo.getWifiName();
        if (wifiName != null && wifiName.isNotEmpty) {
          _networkType = 'WiFi';
          _networkStrength = 85;
        } else {
          _networkType = 'Mobile';
          _networkStrength = 70;
        }
        setState(() {});
      } catch (e) {}

      try {
        final dir = await getApplicationDocumentsDirectory();
        final stat = await dir.stat();
        final totalGB = 128;
        final usedGB = (stat.size / (1024 * 1024 * 1024)).toStringAsFixed(0);
        _storageTotal = '${totalGB}GB';
        _storageUsed = '${usedGB}GB';
        setState(() {});
      } catch (e) {}

      try {
        final totalMB = 4096;
        final usedMB = (totalMB * 0.57).toInt();
        _ramTotal = '${totalMB}MB';
        _ramUsed = '${usedMB}MB';
        setState(() {});
      } catch (e) {}
    } catch (e) {
      print('Device info error: $e');
    }
  }

  double _getRamProgress() {
    try {
      final total = int.tryParse(_ramTotal.replaceAll('MB', '')) ?? 4096;
      final used = int.tryParse(_ramUsed.replaceAll('MB', '')) ?? 2340;
      return (used / total).clamp(0.0, 1.0);
    } catch (e) {
      return 0.5;
    }
  }

  double _getStorageProgress() {
    try {
      final total = int.tryParse(_storageTotal.replaceAll('GB', '')) ?? 128;
      final used = int.tryParse(_storageUsed.replaceAll('GB', '')) ?? 86;
      return (used / total).clamp(0.0, 1.0);
    } catch (e) {
      return 0.5;
    }
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profile_image_$username');
    if (path != null && path.isNotEmpty && mounted)
      setState(() => _profileImage = File(path));
  }

  Future<void> _initAndroidId() async {
    final info = await DeviceInfoPlugin().androidInfo;
    androidId = info.id;
    _connectWS();
  }

  void _connectWS() {
    try {
      channel = WebSocketChannel.connect(
        Uri.parse('http://wings.pterodactyl.cloud:4539'),
      );

      channel.sink.add(
        jsonEncode({
          'type': 'validate',
          'key': sessionKey,
          'androidId': androidId,
        }),
      );

      channel.stream.listen(
        (event) {
          try {
            final data = jsonDecode(event);

            if (data['type'] == 'myInfo' && data['valid'] == true && mounted) {
              channel.sink.add(jsonEncode({'type': 'stats'}));
            }

            if (data['type'] == 'stats' && mounted) {
              setState(() {
                onlineUsers = data['onlineUsers'] ?? 0;
                activeConns = data['activeConnections'] ?? 0;
              });
            }

            if (data['type'] == 'myInfo' && data['valid'] == false && mounted) {
              _handleInvalidSession(data['reason'] ?? 'Session invalid');
            }

            if (data['type'] == 'forceLogout' && mounted) {
              _handleInvalidSession(data['reason'] ?? 'Logged out');
            }
          } catch (e) {
            debugPrint('❌ WS Parse Error: $e');
          }
        },
        onError: (error) {
          debugPrint('❌ WS Error: $error');
          _statsTimer?.cancel();
          Future.delayed(const Duration(seconds: 60), () {
            if (mounted) _connectWS();
          });
        },
        onDone: () {
          debugPrint('🔌 WS Closed');
          _statsTimer?.cancel();
          Future.delayed(const Duration(seconds: 60), () {
            if (mounted) _connectWS();
          });
        },
        cancelOnError: false,
      );

      _statsTimer?.cancel();
      _statsTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        try {
          if (mounted) {
            channel.sink.add(jsonEncode({'type': 'stats'}));
          }
        } catch (e) {
          debugPrint('❌ WS Send Error: $e');
        }
      });
    } catch (e) {
      debugPrint('❌ WS Connect Error: $e');
      Future.delayed(const Duration(seconds: 60), () {
        if (mounted) _connectWS();
      });
    }
  }

  Future<void> _openUrl(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _fetchSenderStats() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/sender/stats?key=$sessionKey'))
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          setState(() {
            activeSender = data['activeSender'] ?? 0;
            activeConns = data['activeConnections'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint('❌ Fetch sender stats error: $e');
    }
  }

  Future<void> _fetchPrayerTimes() async {
    if (!mounted) return;
    setState(() => _prayerLoading = true);
    final data = await PrayerTimeService.fetchPrayerTimes(_prayerCity);
    if (!mounted) return;
    if (data.isNotEmpty) {
      final timings = data['data']?['timings'] ?? {};
      final Map<String, String> times = {
        'Subuh': timings['Fajr'] ?? '--:--',
        'Dzuhur': timings['Dhuhr'] ?? '--:--',
        'Ashar': timings['Asr'] ?? '--:--',
        'Maghrib': timings['Maghrib'] ?? '--:--',
        'Isya': timings['Isha'] ?? '--:--',
      };
      final now = TimeOfDay.now();
      String nextLabel = 'Isya';
      String nextTime = times['Isya'] ?? '--:--';
      for (final entry in times.entries) {
        final parts = entry.value.split(':');
        if (parts.length >= 2) {
          final h = int.tryParse(parts[0]) ?? 0;
          final m = int.tryParse(parts[1]) ?? 0;
          if (h > now.hour || (h == now.hour && m > now.minute)) {
            nextLabel = entry.key;
            nextTime = entry.value;
            break;
          }
        }
      }
      setState(() {
        _prayerTimes = times;
        _nextPrayerLabel = nextLabel;
        _nextPrayerTime = nextTime;
        _prayerLoading = false;
      });
    } else {
      setState(() => _prayerLoading = false);
    }
  }

  Future<void> _detectLocationAndFetchPrayer() async {
    if (!mounted) return;
    setState(() => _locationLoading = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _locationLoading = false;
            _prayerCity = 'Surabaya';
          });
          await _fetchPrayerTimes();
        }
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _locationLoading = false;
              _prayerCity = 'Surabaya';
            });
            await _fetchPrayerTimes();
          }
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _locationLoading = false;
            _prayerCity = 'Surabaya';
          });
          await _fetchPrayerTimes();
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.medium),
      );
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty && mounted) {
        final place = placemarks.first;
        final city = place.subAdministrativeArea?.isNotEmpty == true
            ? place.subAdministrativeArea!
            : place.locality?.isNotEmpty == true
            ? place.locality!
            : place.administrativeArea ?? 'Surabaya';
        setState(() {
          _prayerCity = city;
          _locationGranted = true;
          _locationLoading = false;
        });
        await _fetchPrayerTimes();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.location_on_rounded, color: inkOnCard, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Lokasi terdeteksi',
                    style: TextStyle(
                      color: inkOnCard,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                    ),
                  ),
                ],
              ),
              backgroundColor: kComicBlue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadiusMd),
                side: BorderSide(color: kComicBlack, width: 2.5),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationLoading = false;
          _prayerCity = 'Surabaya';
        });
        await _fetchPrayerTimes();
      }
    }
  }

  Future<void> _fetchRandomHadith() async {
    if (!mounted) return;
    setState(() => _hadithLoading = true);
    try {
      int randomNumber;
      do {
        randomNumber = Random().nextInt(100) + 1;
      } while (randomNumber == _lastHadithNumber);
      _lastHadithNumber = randomNumber;
      final response = await http
          .get(
            Uri.parse(
              'https://api.hadith.gading.dev/books/muslim/$randomNumber',
            ),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200 && mounted) {
        setState(() {
          _hadith = json.decode(response.body);
          _hadithLoading = false;
        });
      } else {
        if (mounted) setState(() => _hadithLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _hadithLoading = false);
    }
  }

  void _showChangeCityDialog() {
    final ctrl = TextEditingController(text: _prayerCity);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppThemeHelper.isModernTheme
            ? AppThemeController.current.card
            : kComicCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusXl),
          side: AppThemeHelper.isModernTheme
              ? BorderSide(
                  color: AppThemeController.current.border.withOpacity(.9),
                )
              : BorderSide(color: kComicBlack, width: 3.5),
        ),
        title: Text(
          'Ganti Lokasi',
          style: TextStyle(
            color: inkOnCard,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
            fontSize: 14,
            height: 1.3,
          ),
        ),
        content: TextField(
          controller: ctrl,
          style: TextStyle(
            color: inkOnCard,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
            height: 1.3,
          ),
          decoration: InputDecoration(
            hintText: 'Nama kota (misal: Jakarta)',
            hintStyle: TextStyle(
              color: AppThemeController.current.muted,
              fontFamily: 'Astral',
              fontWeight: FontWeight.w900,
            ),
            filled: true,
            fillColor: kComicCream2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              borderSide: BorderSide(color: kComicBlack, width: 2.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              borderSide: BorderSide(color: kComicBlack, width: 2.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              borderSide: BorderSide(color: kComicBlue, width: 3),
            ),
            prefixIcon: Icon(Icons.location_city_rounded, color: kComicBlue),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Batal',
              style: TextStyle(
                color: AppThemeController.current.muted,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Container(
            decoration: comicBox(
              bg: kComicBlue,
              borderWidth: 2.5,
              shadowOffset: 3,
              radius: kRadiusMd,
            ),
            child: TextButton(
              onPressed: () {
                if (ctrl.text.trim().isNotEmpty) {
                  setState(() {
                    _prayerCity = ctrl.text.trim();
                    _locationGranted = false;
                  });
                  _fetchPrayerTimes();
                  Navigator.pop(context);
                }
              },
              child: Text(
                'Simpan',
                style: TextStyle(
                  color: inkOnCard,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Astral',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showHadithFullDialog(
    String arabic,
    String indo,
    String source,
    String number,
    String grade,
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          decoration: comicBox(
            bg: kComicCream,
            borderWidth: kBorderHeavy,
            shadowOffset: kShadowLg,
            radius: kRadius2Xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: comicBox(
                  bg: kComicBlue,
                  borderWidth: kBorderMd,
                  shadowOffset: 3,
                  radius: kRadiusXl,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: comicBox(
                        bg: AppThemeController.current.card,
                        borderWidth: 2,
                        shadowOffset: 2,
                        radius: kRadiusMd,
                      ),
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: kComicBlue,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HADITH LENGKAP',
                            style: TextStyle(
                              color: inkOnCard,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              fontFamily: 'Astral',
                              height: 1.3,
                            ),
                          ),
                          Text(
                            grade,
                            style: TextStyle(
                              color: inkOnCard,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral',
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: comicCircle(
                          bg: AppThemeController.current.card,
                          borderWidth: 2,
                          shadowOffset: 2,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: kComicBlue,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.62,
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: comicBox(
                          bg: kComicCream2,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                          radius: kRadiusLg,
                        ),
                        child: Text(
                          arabic,
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            color: inkOnCard,
                            fontSize: 19,
                            height: 2.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 20,
                            decoration: comicBox(
                              bg: kComicBlue,
                              borderWidth: 0,
                              shadowOffset: 0,
                              radius: 2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'ARTINYA:',
                            style: TextStyle(
                              color: kComicBlue,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral',
                              letterSpacing: 1.2,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: comicBox(
                          bg: kComicCream2,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                          radius: kRadiusMd,
                        ),
                        child: Text(
                          indo,
                          style: TextStyle(
                            color: inkOnCard,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            fontFamily: 'Astral',
                            height: 1.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: comicBox(
                          bg: kComicYellow,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                          radius: kRadiusMd,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_rounded,
                              color: inkOnCard,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${source.isNotEmpty ? source : "Muslim"} #$number',
                              style: TextStyle(
                                color: inkOnCard,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkAccountExpiry() async {
    if (_accountExpiryShown || !mounted) return;
    try {
      final res = await http
          .get(
            Uri.parse(
              '$baseUrl/api/account/expiry-status?key=${Uri.encodeQueryComponent(sessionKey)}',
            ),
          )
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      final body = jsonDecode(res.body);
      if (body is! Map) return;
      final data = Map<String, dynamic>.from(body);
      if (data['expired'] == true ||
          data['state'] == 'deleted' ||
          data['code'] == 'ACCOUNT_REMOVED') {
        _accountExpiryShown = true;
        await showAccountExpiryDialog(
          context,
          username: username,
          password: password,
          status: data,
          onFinish: () => _handleInvalidSession(
            'Masa aktif akun sudah berakhir. Silakan login setelah akun diperpanjang.',
          ),
        );
      }
    } catch (e) {
      debugPrint('Pemeriksaan expired akun gagal: $e');
    }
  }

  void _handleInvalidSession(String message) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await XonxySoundtrackService.instance.stop();
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppThemeHelper.isModernTheme
            ? AppThemeController.current.card
            : kComicCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusXl),
          side: AppThemeHelper.isModernTheme
              ? BorderSide(
                  color: AppThemeController.current.border.withOpacity(.9),
                )
              : BorderSide(color: kComicBlack, width: 3.5),
        ),
        title: Text(
          '⚠️ Session Expired',
          style: TextStyle(
            color: inkOnCard,
            height: 1.3,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            color: inkOnCard,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => const FingerprintIntroPage(
                  nextPage: LoginPage(),
                  phase: 'before_login',
                ),
              ),
              (_) => false,
            ),
            child: Text(
              'OK',
              style: TextStyle(
                color: kComicBlue,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onNavTap(int index) {
    if (index < 0 || index > 5) return;
    setState(() => _navIndex = index);
    if (index == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_newsPageCtrl.hasClients) {
          setState(() {
            _currentNewsPage = 0.0;
            _newsPageViewKey++;
          });
          _newsPageCtrl.jumpToPage(0);
        }
      });
    }
  }

  void _showNav() {
    _navAutoHideTimer?.cancel();
    if (!_isNavVisible) {
      setState(() => _isNavVisible = true);
      _navRevealController.forward();
      HapticFeedback.mediumImpact();
    }
    _scheduleNavAutoHide();
  }

  void _hideNav() {
    _navAutoHideTimer?.cancel();
    if (!_isNavVisible) return;
    _navRevealController.reverse().then((_) {
      if (mounted) setState(() => _isNavVisible = false);
    });
  }

  void _scheduleNavAutoHide() {
    _navAutoHideTimer?.cancel();
    _navAutoHideTimer = Timer(const Duration(seconds: 4), () {
      _hideNav();
    });
  }

  void _onPagePointerDown(PointerDownEvent event) {
    _pagePointerStart = event.position;
    _pagePointerStartMs = DateTime.now().millisecondsSinceEpoch;
  }

  void _onPagePointerUp(PointerUpEvent event) {
    final start = _pagePointerStart;
    final startMs = _pagePointerStartMs;
    _pagePointerStart = null;
    _pagePointerStartMs = null;
    if (start == null || startMs == null) return;
    final dx = event.position.dx - start.dx;
    final dy = event.position.dy - start.dy;
    final elapsedMs = (DateTime.now().millisecondsSinceEpoch - startMs).clamp(
      1,
      1000000,
    );
    final elapsedSec = elapsedMs / 1000.0;
    const double distanceThreshold = 32;
    const double velocityThreshold = 250;
    if (dx.abs() <= dy.abs())
      _handleVerticalSwipe(
        dy,
        elapsedSec,
        distanceThreshold,
        velocityThreshold,
      );
  }

  void _handleVerticalSwipe(
    double distance,
    double elapsedSec,
    double distanceThreshold,
    double velocityThreshold,
  ) {
    final velocity = distance / elapsedSec;
    if (distance.abs() < distanceThreshold ||
        velocity.abs() < velocityThreshold)
      return;
    if (velocity < 0) {
      if (!_isNavVisible) _showNav();
    } else {
      if (_isNavVisible) _hideNav();
    }
  }

  Widget _buildNavGrabber() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: _hideNav,
          child: Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: kComicBlack,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ],
    );
  }

  void _onDrawerNav(int index) {
    Widget page;
    switch (index) {
      case 1:
        page = SellerPage(keyToken: sessionKey);
        break;
      case 2:
        page = AdminPage(sessionKey: sessionKey);
        break;
      case 3:
        page = OwnerPage(sessionKey: sessionKey, username: username);
        break;
      case 4:
        page = DeveloperPage(sessionKey: sessionKey);
        break;
      case 5:
        page = HighOwnerPage(sessionKey: sessionKey);
        break;
      case 6:
        page = KingzPage(sessionKey: sessionKey);
        break;
      case 7:
        page = FounderPage(sessionKey: sessionKey);
        break;
      case 8:
        page = TkPage(sessionKey: sessionKey);
        break;
      case 9:
        page = ModeratorPage(sessionKey: sessionKey);
        break;
      case 10:
        page = AdminAtasPage(sessionKey: sessionKey);
        break;
      case 11:
        page = HighAdminPage(sessionKey: sessionKey);
        break;
      case 12:
        page = StaffPage(sessionKey: sessionKey);
        break;

      default:
        return;
    }
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) {
      if (mounted) {
        setState(() => _navIndex = 0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_newsPageCtrl.hasClients) {
            setState(() {
              _currentNewsPage = 0.0;
              _newsPageViewKey++;
            });
            _newsPageCtrl.jumpToPage(0);
          }
        });
      }
    });
  }

  Widget _buildCurrentPage() {
    switch (_navIndex) {
      case 0:
        return _buildHomePage(); // BERANDA
      case 1:
        return _buildChatMenuPage(); // MENU
      case 2:
        return DeviceDashboardPage(
          // RAT
          username: username,
          role: role,
          sessionKey: sessionKey,
        );
      case 3:
        return ToolsPage(
          // TOOLS
          sessionKey: sessionKey,
          userRole: role,
          listDoos: listDoos,
        );
      case 4:
        return const ThemePage(); // TEMA
      default:
        return _buildHomePage();
    }
  }

  // ─── SHOW CHAT USER DIALOG (FULL SCREEN) ──────────────────────────
  void _showChatUserDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PrivateChatUsersPage(
          username: username,
          sessionKey: sessionKey,
          role: role,
        ),
      ),
    );
  }

  Widget _buildHomePage() {
    // ✅ Background otomatis menyesuaikan tema
    final theme = AppThemeController.current;
    final isComic = theme.isComic;
    final isKerajaan = AppThemeHelper.isKerajaanTheme;

    return Stack(
      children: [
        // ═══ LAYER 1: Background ═══
        if (AppThemeHelper.isModernTheme)
          const Positioned.fill(child: ThemeBackdrop())
        else if (AppThemeHelper.isNebulaTheme)
          const Positioned.fill(child: ThemeBackdrop())
        else if (AppThemeHelper.isComicPopTheme)
          const Positioned.fill(child: ThemeBackdrop())
        else if (isComic || isKerajaan)
          const Positioned.fill(child: ThemeBackdrop())
        else
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [theme.background, theme.surface, theme.background],
                ),
              ),
            ),
          ),

        // ═══ LAYER 2: Overlay halus ═══
        if (!AppThemeHelper.isComicPopTheme &&
            !AppThemeHelper.isNebulaTheme &&
            !AppThemeHelper.isModernTheme)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: (isComic || isKerajaan)
                      ? [
                          theme.background.withOpacity(
                            isKerajaan ? 0.78 : 0.55,
                          ),
                          theme.background.withOpacity(
                            isKerajaan ? 0.67 : 0.45,
                          ),
                          theme.background.withOpacity(
                            isKerajaan ? 0.82 : 0.65,
                          ),
                        ]
                      : [
                          theme.primary.withOpacity(0.018),
                          theme.background.withOpacity(0.12),
                          theme.primary.withOpacity(0.035),
                        ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),

        // ═══ LAYER 3: Konten ═══
        FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 18),
                _buildExecutionHero()
                    .animate(delay: 20.ms)
                    .fade(duration: 420.ms)
                    .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                const ModernDashboardClock(),
                const SizedBox(height: 18),
                if (AppThemeHelper.isNebulaTheme) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: NebulaModuleHeader(
                      code: 'X-ONXY  /  02',
                      title: 'Pusat Kendali',
                      detail: 'Ringkasan akun dan aktivitas X-ONXY',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildDashboardCard(),
                  const SizedBox(height: 18),
                ],
                _buildStoryPage()
                    .animate(delay: 80.ms)
                    .fade(duration: 420.ms)
                    .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                if (!AppThemeHelper.isNebulaTheme) ...[
                  _buildDashboardCard()
                      .animate(delay: 180.ms)
                      .fade(duration: 460.ms)
                      .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                  const SizedBox(height: 18),
                ],
                _buildManagementChat()
                    .animate(delay: 230.ms)
                    .fade(duration: 460.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                _buildQuickActionsSection()
                    .animate(delay: 280.ms)
                    .fade(duration: 460.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                _buildLatestUpdates()
                    .animate(delay: 330.ms)
                    .fade(duration: 460.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                _buildPrayerSection()
                    .animate(delay: 380.ms)
                    .fade(duration: 460.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                _buildHadithSection()
                    .animate(delay: 430.ms)
                    .fade(duration: 460.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 18),
                _buildThanksToBanner()
                    .animate(delay: 480.ms)
                    .fade(duration: 460.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: 125),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _comicCard({
    required Widget child,
    EdgeInsets margin = const EdgeInsets.symmetric(horizontal: 14),
  }) {
    final t = AppThemeController.current;
    final modern = AppThemeHelper.isModernTheme;
    final radius = modern ? 24.0 : kRadiusXl;
    return Padding(
      padding: margin,
      child: Container(
        decoration: modern
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: t.brightness == Brightness.dark
                      ? [Color.lerp(t.card, t.primary, .07)!, t.card]
                      : [inkOnCard, Color.lerp(inkOnCard, t.primary, .05)!],
                ),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: t.border.withOpacity(
                    t.brightness == Brightness.dark ? .9 : .75,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: t.brightness == Brightness.dark
                        ? Colors.black.withOpacity(.42)
                        : t.primary.withOpacity(.10),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              )
            : comicBox(
                bg: kComicCream,
                borderWidth: kBorderThick,
                shadowOffset: kShadowLg,
                radius: kRadiusXl,
              ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            modern ? radius - 1 : kRadiusXl - kBorderThick,
          ),
          child: child,
        ),
      ),
    );
  }

  // ─── CHAT MENU PAGE ──────────────────────────────────────
  Widget _buildChatMenuPage() {
    final theme = AppThemeController.current;
    final isComic = theme.isComic;

    final List<Map<String, dynamic>> chatMenus = [
      {
        'title': 'X-ONXY BUG',
        'subtitle': 'Hanya Bug',
        'description': 'Gunakan langsung dengan cepat',
        'icon': FontAwesomeIcons.bug,
        'gradient': [kComicBlue, const Color(0xFF2E8B3D)],
        'badge': 'RECOMMENDED',
        'badgeColor': kComicBlue,
        'features': ['Mudah digunakan', 'Function terbaru', 'All work gacor'],
        'page': HomePage(
          username: username,
          password: password,
          listBug: listBug,
          listBugNumber: listBugNumber,
          listBugGroup: listBugGroup,
          role: role,
          expiredDate: expiredDate,
          sessionKey: sessionKey,
        ),
        'bgImage': 'assets/images/anime.jpg',
      },
      {
        'title': 'SPAM OTP',
        'subtitle': 'Kirim OTP ke target',
        'description': 'Spam OTP ke 15+ endpoint tanpa sender',
        'icon': Icons.sms_rounded,
        'gradient': [kComicRed, kComicRed],
        'badge': 'NEW',
        'badgeColor': kComicRed,
        'features': ['Tanpa Sender', '15+ Endpoint', 'Langsung Pakai'],
        'page': const SpamOtpPage(),
        'bgImage': 'assets/images/levi.jpg',
      },
      {
        'title': 'CUSTOM BUG',
        'subtitle': 'Menu custom bug',
        'description': 'Buat menu bug, delay pengiriman dan loops',
        'icon': Icons.settings_applications,
        'gradient': [kComicBlue, const Color(0xFFC62828)],
        'badge': 'CUSTOM',
        'badgeColor': kComicBlue,
        'features': ['Pengaturan Mudah', 'Support Multi Bug', 'Bebas Spam'],
        'page': CustomPayloadPage(
          sessionKey: sessionKey,
          username: username,
          role: role,
          listBug: listBug,
          listBugNumber: listBugNumber,
          listBugGroup: listBugGroup,
        ),
        'bgImage': 'assets/images/titan.jpg',
      },
      {
        'title': 'TEST FUNC',
        'subtitle': 'Custom Function',
        'description': 'Kirim function custom dengan delay & loops',
        'icon': Icons.functions_rounded,
        'gradient': [kComicRed, const Color(0xFFC62828)],
        'badge': 'NEW',
        'badgeColor': kComicRed,
        'features': ['Custom Function', 'Atur Delay', 'Support Loops'],
        'page': TesFuncPage(
          sessionKey: sessionKey,
          username: username,
          role: role,
        ),
        'bgImage': 'assets/images/rusdi.jpg',
      },
      {
        'title': 'NOKOS',
        'subtitle': 'Beli Nomor Virtual / OTP',
        'description': 'Nomor virtual untuk verifikasi WA, Telegram & lainnya',
        'icon': Icons.sim_card_rounded,
        'gradient': [kComicGreen, const Color(0xFF1B5E20)],
        'badge': 'NEW',
        'badgeColor': kComicGreen,
        'features': ['Beli Nomor', 'OTP Otomatis', 'Dipotong Saldo'],
        'page': NokosPage(sessionKey: sessionKey),
        'bgImage': 'assets/images/anime.jpg',
      },
      {
        'title': 'MANAGE SENDER',
        'subtitle': 'Kelola sender WhatsApp aktif',
        'description': 'Lihat status dan kelola sender akun',
        'icon': FontAwesomeIcons.whatsapp,
        'gradient': [kComicBlue, kComicBlue],
        'badge': 'SENDER',
        'badgeColor': kComicBlue,
        'features': ['Sender Private', 'Status Koneksi', 'Kelola Akun'],
        'page': BugSenderPage(
          sessionKey: sessionKey,
          username: username,
          role: role,
        ),
        'bgImage': 'assets/images/anime.jpg',
      },
      {
        'title': 'SMM PANEL',
        'subtitle': 'Follower, Likes & Views',
        'description': 'Boost sosmed: follower, likes, views, komentar',
        'icon': Icons.rocket_launch_rounded,
        'gradient': [kComicOrange, const Color(0xFFE65100)],
        'badge': 'NEW',
        'badgeColor': kComicOrange,
        'features': ['Multi Platform', 'Follower & Likes', 'Dipotong Saldo'],
        'page': SmmPage(sessionKey: sessionKey),
        'bgImage': 'assets/images/levi.jpg',
      },
    ];

    return Container(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        children: [
          // ═══ LAYER 1: Background (putih / gambar) ═══
          if (AppThemeHelper.isNebulaTheme)
            const Positioned.fill(child: ThemeBackdrop())
          else if (AppThemeHelper.isComicPopTheme)
            const Positioned.fill(child: ThemeBackdrop())
          else if (isComic || AppThemeHelper.isKerajaanTheme)
            const Positioned.fill(child: ThemeBackdrop())
          else
            Positioned.fill(
              child: Container(color: AppThemeController.current.card),
            ),

          // ═══ LAYER 2: Overlay halus ═══
          if (!AppThemeHelper.isComicPopTheme && !AppThemeHelper.isNebulaTheme)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: (isComic || AppThemeHelper.isKerajaanTheme)
                        ? [
                            theme.background.withOpacity(
                              AppThemeHelper.isKerajaanTheme ? 0.78 : 0.55,
                            ),
                            theme.background.withOpacity(
                              AppThemeHelper.isKerajaanTheme ? 0.67 : 0.45,
                            ),
                            theme.background.withOpacity(
                              AppThemeHelper.isKerajaanTheme ? 0.82 : 0.65,
                            ),
                          ]
                        : [
                            Colors.white.withOpacity(0.0),
                            Colors.white.withOpacity(0.0),
                            theme.primary.withOpacity(0.05),
                          ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),

          // ═══ LAYER 3: Konten ═══

          // ─── Logo kiri atas ───
          Positioned(
            top: 14,
            left: 14,
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'X-ONXY',
                      style: TextStyle(
                        color: inkOnCard,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                      ),
                    ),
                    backgroundColor: kComicBlue,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(kRadiusMd),
                      side: BorderSide(color: kComicBlack, width: 2.5),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: comicCircle(
                  bg: kComicCream,
                  borderWidth: kBorderThick,
                  shadowOffset: kShadowSm,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: kComicBlue.withOpacity(0.3),
                      child: Icon(
                        Icons.sports_soccer,
                        color: AppThemeController.current.card,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ─── Logo kanan atas ───
          Positioned(
            top: 14,
            right: 14,
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'X-ONXY',
                      style: TextStyle(
                        color: inkOnCard,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                      ),
                    ),
                    backgroundColor: kComicBlue,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(kRadiusMd),
                      side: BorderSide(color: kComicBlack, width: 2.5),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: comicCircle(
                  bg: kComicCream,
                  borderWidth: kBorderThick,
                  shadowOffset: kShadowSm,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: kComicBlue.withOpacity(0.3),
                      child: Icon(
                        Icons.sports_soccer,
                        color: AppThemeController.current.card,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ─── Badge X-ONXY tengah atas ───
          Positioned(
            top: 18,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: comicBox(
                  bg: kComicBlue,
                  borderWidth: kBorderThick,
                  shadowOffset: kShadowMd,
                  radius: kRadiusLg,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, color: kComicYellow, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'X-ONXY',
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                        letterSpacing: 2,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Konten utama ───
          Column(
            children: [
              _buildChatHeader(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            _buildQuickActionButton(
                              label: 'X-ONXY BUG',
                              icon: FontAwesomeIcons.bug,
                              color: kComicBlue,
                              bgImage: 'assets/images/anime.jpg',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => HomePage(
                                      username: username,
                                      password: password,
                                      listBug: listBug,
                                      listBugNumber: listBugNumber,
                                      listBugGroup: listBugGroup,
                                      role: role,
                                      expiredDate: expiredDate,
                                      sessionKey: sessionKey,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            _buildQuickActionButton(
                              label: 'CUSTOM BUG',
                              icon: Icons.settings_applications,
                              color: kComicBlue,
                              bgImage: 'assets/images/titan.jpg',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CustomPayloadPage(
                                      sessionKey: sessionKey,
                                      username: username,
                                      role: role,
                                      listBug: listBug,
                                      listBugNumber: listBugNumber,
                                      listBugGroup: listBugGroup,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            _buildQuickActionButton(
                              label: 'TEST FUNC',
                              icon: Icons.functions_rounded,
                              color: kComicBlue,
                              bgImage: 'assets/images/rusdi.jpg',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TesFuncPage(
                                      sessionKey: sessionKey,
                                      username: username,
                                      role: role,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Flexible(
                        fit: FlexFit.loose,
                        child: carousel.CarouselSlider.builder(
                          options: carousel.CarouselOptions(
                            height: 246,
                            viewportFraction: 0.76,
                            initialPage: 0,
                            enableInfiniteScroll: true,
                            autoPlay: true,
                            autoPlayInterval: const Duration(seconds: 4),
                            autoPlayAnimationDuration: const Duration(
                              milliseconds: 700,
                            ),
                            autoPlayCurve: Curves.easeInOutCubic,
                            enlargeCenterPage: true,
                            scrollDirection: Axis.horizontal,
                            onPageChanged: (index, reason) {
                              setState(() => _carouselCurrentIndex = index);
                            },
                          ),
                          itemCount: chatMenus.length,
                          itemBuilder: (context, index, realIndex) =>
                              _buildChatCarouselCard(chatMenus[index], index),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(chatMenus.length, (i) {
                          final bool active = i == _carouselCurrentIndex;
                          final Color dotColor =
                              chatMenus[i]['badgeColor'] as Color;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active ? dotColor : comicSurface,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: AppThemeHelper.isModernTheme
                                    ? AppThemeController.current.border
                                    : kComicBlack,
                                width: 1.5,
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 16),
                      _buildChatInfoPanel(),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // QUICK ACTION BUTTON
  // ═══════════════════════════════════════════════════════════════
  Widget _buildQuickActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required String bgImage,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: comicBox(
            bg: color,
            borderWidth: kBorderThick,
            shadowOffset: kShadowMd,
            radius: kRadiusMd,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kRadiusMd - kBorderThick),
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: Image.asset(
                    bgImage,
                    fit: BoxFit.cover,
                    opacity: const AlwaysStoppedAnimation(0.55),
                    errorBuilder: (_, __, ___) => Container(color: color),
                  ),
                ),
                Positioned.fill(
                  child: Container(color: kComicBlack.withOpacity(0.35)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: inkOnCard, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: inkOnCard,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                            letterSpacing: 0.5,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

  // ═══════════════════════════════════════════════════════════════
  // CHAT HEADER — Transparan + text auto warna
  // ═══════════════════════════════════════════════════════════════
  Widget _buildChatHeader() {
    final isComic = AppThemeController.current.isComic;
    final textColor = isComic ? inkOnCard : inkOnNeutral;
    final dividerColor = isComic ? inkOnCard : inkOnNeutral;

    return Container(
      height: 152,
      width: double.infinity,
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: comicCircle(
                    bg: kComicBlue,
                    borderWidth: kBorderThick,
                    shadowOffset: kShadowMd,
                  ),
                  child: Center(
                    child: Icon(
                      FontAwesomeIcons.whatsapp,
                      color: inkOnCard,
                      size: 29,
                    ),
                  ),
                ),
                SizedBox(height: 9),
                Text(
                  "X-ONXY MENU",
                  style: TextStyle(
                    color: textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    fontFamily: 'Astral',
                    height: 1.3,
                    shadows: [
                      Shadow(
                        color: AppThemeController.current.text,
                        blurRadius: 2,
                        offset: Offset(1, 1),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  "Pilih menu yang tersedia",
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    fontFamily: 'Astral',
                    height: 1.2,
                    shadows: [
                      Shadow(
                        color: AppThemeController.current.muted,
                        blurRadius: 2,
                        offset: Offset(1, 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: 100,
                  height: 5,
                  decoration: BoxDecoration(
                    color: dividerColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // CHAT CAROUSEL CARD
  // ═══════════════════════════════════════════════════════════════
  Widget _buildChatCarouselCard(Map<String, dynamic> menu, int index) {
    final gradient = menu['gradient'] as List<Color>;
    final Color badgeColor = menu['badgeColor'] as Color;
    final String bgImage = menu['bgImage'] as String;
    final title = (menu['title'] ?? '').toString();
    final subtitle = (menu['subtitle'] ?? '').toString();
    final description = (menu['description'] ?? '').toString();

    void openModule() {
      Navigator.push(context, MaterialPageRoute(builder: (_) => menu['page']));
    }

    return Animate(
      effects: [
        FadeEffect(duration: 350.ms, delay: (80 * index).ms),
        SlideEffect(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
          duration: 350.ms,
          delay: (80 * index).ms,
          curve: Curves.easeOut,
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTight = constraints.maxHeight < 195;
          return GestureDetector(
            onTap: openModule,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: kComicBlack, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: AppThemeController.current.muted.withOpacity(.75),
                    offset: Offset(3, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      bgImage,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: gradient.first),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            gradient.first.withOpacity(0.36),
                            kComicBlack.withOpacity(0.36),
                            kComicBlack.withOpacity(0.93),
                          ],
                          stops: const [0, 0.38, 1],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: isTight ? 33 : 40,
                                height: isTight ? 33 : 40,
                                decoration: BoxDecoration(
                                  color: gradient.first,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: Colors.white70,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  menu['icon'],
                                  color: inkOnCard,
                                  size: isTight ? 18 : 22,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  (menu['badge'] ?? '').toString(),
                                  style: TextStyle(
                                    color: inkOnCard,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Astral',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Spacer(),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkOnCard,
                              fontFamily: 'Astral',
                              fontWeight: FontWeight.w900,
                              fontSize: isTight ? 17 : 20,
                              height: 1.15,
                              shadows: [
                                Shadow(
                                  color: AppThemeController.current.muted,
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkOnCard,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                              fontFamily: 'Astral',
                            ),
                          ),
                          if (!isTight) ...[
                            const SizedBox(height: 6),
                            Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                                fontFamily: 'Astral',
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Material(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(11),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(11),
                              onTap: openModule,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'BUKA MENU',
                                      style: TextStyle(
                                        color: inkOnCard,
                                        fontFamily: 'Astral',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(width: 7),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: inkOnCard,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // CHAT INFO PANEL
  // ═══════════════════════════════════════════════════════════════
  Widget _buildChatInfoPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: comicBox(
        bg: kComicYellow,
        borderWidth: kBorderThick,
        shadowOffset: kShadowMd,
        radius: kRadiusLg,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: comicBox(
              bg: kComicBlack,
              borderWidth: kBorderMd,
              shadowOffset: kShadowSm,
              radius: kRadiusMd,
            ),
            child: Icon(Icons.info_outline_rounded, color: inkOnCard, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Semua funct bug telah di tes dan work 100%",
                  style: TextStyle(
                    color: inkOnCard,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kComicBlue,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "X-ONXY TEAM",
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        fontFamily: 'Astral',
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── OPERATOR HERO ───────────────────────────────────────────
  Widget _buildOperatorHero() {
    final theme = AppThemeController.current;
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Container(
          height: 190,
          decoration: BoxDecoration(
            color: theme.card,
            border: Border.all(color: theme.primary.withOpacity(.75)),
            boxShadow: [
              BoxShadow(color: theme.primary.withOpacity(.18), blurRadius: 22),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/operator_neon.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.background.withOpacity(.92),
                      theme.background.withOpacity(.52),
                      theme.primary.withOpacity(.18),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.circle, color: Colors.greenAccent, size: 10),
                        const SizedBox(width: 7),
                        Text(
                          'ONLINE',
                          style: TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'GOOD EVENING, ${username.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'X-ONXY OPERATOR  •  ${_roleDisplayName(role).toUpperCase()}',
                      style: TextStyle(
                        color: theme.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      time,
                      style: TextStyle(
                        color: theme.text,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.2,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 16,
                bottom: 14,
                child: Text(
                  'SUPPORT DEVELOPER',
                  style: TextStyle(
                    color: theme.text.withOpacity(.72),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExecutionHero() {
    final theme = AppThemeController.current;
    final neon = theme.primary;
    final panel = theme.background.withOpacity(.75);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: neon.withOpacity(.65), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: neon.withOpacity(.3),
              blurRadius: 32,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield_rounded, color: neon, size: 18),
                const SizedBox(width: 8),
                Text(
                  'ONXY HOLOGRAM CORE',
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withOpacity(.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.greenAccent.withOpacity(.5)),
                  ),
                  child: const Text(
                    'ONLINE',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: neon.withOpacity(.5), width: 1.5),
                    boxShadow: [BoxShadow(color: neon.withOpacity(.25), blurRadius: 12)],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/operator_neon.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: neon.withOpacity(.1),
                        child: Icon(Icons.person, color: neon),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OPERATOR: ${username.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      HologramTypewriter(
                        text: 'Halo, selamat datang Onxy',
                        style: TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ROLE: ${_roleDisplayName(role).toUpperCase()}',
                        style: TextStyle(
                          color: neon,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 1,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, neon.withOpacity(.5), Colors.transparent],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SYSTEM STATUS: ALL SYSTEMS NOMINAL',
                  style: TextStyle(
                    color: Colors.greenAccent.withOpacity(.9),
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
                Text(
                  'SECURE V3.1.6',
                  style: TextStyle(
                    color: neon.withOpacity(.7),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── BANNER IMAGE (bersih, foto aja) ─────────────────────
  Widget _buildBannerImage() {
    if (AppThemeHelper.isRamadanTheme) {
      return const RamadanBanner(horizontalMargin: 0);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Container(
        height: 220,
        width: double.infinity,
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: kBorderThick,
          shadowOffset: kShadowMd,
          radius: kRadiusLg,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(kRadiusLg - kBorderThick),
          child: Image.asset(
            'assets/images/banner.jpg',
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, __, ___) => Container(
              color: comicSurface,
              child: Center(
                child: Icon(
                  Icons.image_not_supported_rounded,
                  color: Colors.white.withOpacity(0.4),
                  size: 40,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HELPER: DETECT MIME TYPE
  // ═══════════════════════════════════════════════════════════════════════════
  String _getMimeType(String filePath) {
    String? mimeFromLib = lookupMimeType(filePath);
    if (mimeFromLib != null && mimeFromLib.isNotEmpty) {
      return mimeFromLib;
    }
    final path = filePath.toLowerCase();
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return 'image/jpeg';
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.gif')) return 'image/gif';
    if (path.endsWith('.webp')) return 'image/webp';
    if (path.endsWith('.bmp')) return 'image/bmp';
    if (path.endsWith('.heic')) return 'image/heic';
    if (path.endsWith('.heif')) return 'image/heif';
    if (path.endsWith('.tiff') || path.endsWith('.tif')) return 'image/tiff';
    if (path.endsWith('.svg')) return 'image/svg+xml';
    if (path.endsWith('.ico')) return 'image/x-icon';
    if (path.endsWith('.mp4')) return 'video/mp4';
    if (path.endsWith('.mov')) return 'video/quicktime';
    if (path.endsWith('.avi')) return 'video/x-msvideo';
    if (path.endsWith('.mkv')) return 'video/x-matroska';
    if (path.endsWith('.webm')) return 'video/webm';
    if (path.endsWith('.3gp')) return 'video/3gpp';
    if (path.endsWith('.flv')) return 'video/x-flv';
    if (path.endsWith('.wmv')) return 'video/x-ms-wmv';
    if (path.endsWith('.m4v')) return 'video/x-m4v';
    if (path.endsWith('.mpeg') || path.endsWith('.mpg')) return 'video/mpeg';
    if (path.endsWith('.ogv')) return 'video/ogg';
    return 'application/octet-stream';
  }

  // ─── STORY PAGE (Card ala Screenshot) ────────────────────────
  Widget _buildStoryPage() {
    final theme = AppThemeController.current;
    final isComic = theme.isComic;

    final allStatuses = [
      ..._myStatuses.map((s) => {...s, '_isMine': true}),
      ..._otherStatuses.map((s) => {...s, '_isMine': false}),
    ];

    // Semua upload pengguna yang sama menjadi satu grup Story.
    final storyGroups = groupStoriesByOwner(allStatuses);

    // ✅ Warna dynamic
    final cardBg = isComic ? kComicCream : theme.card;
    final cardBorder = isComic ? kComicBlack : theme.border;
    final cardBorderWidth = isComic ? kBorderHeavy : 1.2;
    final titleColor = theme.text;
    final mutedColor = theme.muted;
    final accentColor = isComic ? kComicRed : theme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder, width: cardBorderWidth),
          boxShadow: isComic
              ? [
                  BoxShadow(
                    color: kComicBlack,
                    offset: const Offset(5, 5),
                    blurRadius: 0,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ═══ HEADER ROW ═══
            Row(
              children: [
                // Badge "X-ONXY STORY"
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: kComicBlack,
                    borderRadius: BorderRadius.circular(kRadiusPill),
                    border: isComic
                        ? Border.all(color: accentColor, width: 2)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.yellow.shade600,
                        size: 12,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        "X-ONXY STORY",
                        style: TextStyle(
                          color: inkOnCard,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          letterSpacing: 1.2,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Counter aktif
                Text(
                  "${storyGroups.length} akun",
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                    letterSpacing: 0.5,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ═══ STORY LIST ═══
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildAddStatusButton(),
                  const SizedBox(width: 4),
                  if (storyGroups.isNotEmpty)
                    ...storyGroups.map(
                      (stories) => Padding(
                        padding: const EdgeInsets.only(right: 4),
                        // Preview terbaru, tetapi seluruh story ada dalam satu grup.
                        child: _buildStatusCircle(
                          stories.last,
                          userStories: stories,
                        ),
                      ),
                    ),
                  if (storyGroups.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Belum ada story',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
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

  // ─── ADD STATUS BUTTON (ala Screenshot) ─────────────────────
  Widget _buildAddStatusButton() {
    final theme = AppThemeController.current;
    final isComic = theme.isComic;

    final borderColor = isComic ? kComicBlack : theme.border;
    final borderWidth = isComic ? 2.5 : 1.5;
    final bgColor = isComic ? kComicCream : theme.card;
    final textColor = theme.text;

    return GestureDetector(
      onTap: _showAddStatusSheet,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Icon(Icons.add_rounded, color: textColor, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            "Buat",
            style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
              fontStyle: FontStyle.italic,
              letterSpacing: 0.3,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  // ─── STATUS CIRCLE (ala Screenshot) ─────────────────────────
  Widget _buildStatusCircle(
    Map<String, dynamic> status, {
    List<Map<String, dynamic>>? userStories,
  }) {
    final theme = AppThemeController.current;
    final isComic = theme.isComic;

    final displayName = status['username']?.toString() ?? 'User';
    final content = status['content']?.toString() ?? '';
    final type = status['type'] ?? 'text';
    final isMine = status['_isMine'] ?? false;
    final storyCount = userStories?.length ?? 1;
    final mediaUrl =
        status['mediaUrl']?.toString() ?? status['url']?.toString() ?? content;

    // ✅ Warna ring dynamic
    final ringColor = isMine
        ? (isComic ? kComicGreen : theme.primary)
        : (isComic ? kComicRed : theme.primary);
    final innerBg = isComic ? kComicCream : theme.card;
    final textColor = theme.text;
    final initials = displayName.isNotEmpty
        ? displayName.substring(0, 1).toUpperCase()
        : '?';

    return GestureDetector(
      onTap: () => _viewStatusGroup(userStories ?? [status]),
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─── Ring + preview terbaru, beserta jumlah slide ───
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ringColor,
                      border: Border.all(
                        color: isComic ? kComicBlack : theme.border,
                        width: isComic ? 2.5 : 1.5,
                      ),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: innerBg,
                        border: Border.all(
                          color: isComic
                              ? kComicBlack
                              : theme.border.withOpacity(0.4),
                          width: isComic ? 2 : 1,
                        ),
                      ),
                      child: ClipOval(
                        child: type == 'video'
                            ? (mediaUrl.startsWith('http')
                                  ? Image.network(
                                      mediaUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Icon(
                                          Icons.videocam_rounded,
                                          color: textColor,
                                          size: 22,
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Icon(
                                        Icons.videocam_rounded,
                                        color: textColor,
                                        size: 22,
                                      ),
                                    ))
                            : type == 'image'
                            ? (mediaUrl.startsWith('http')
                                  ? Image.network(
                                      mediaUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Icon(
                                          Icons.broken_image_rounded,
                                          color: textColor,
                                          size: 22,
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Icon(
                                        Icons.image_rounded,
                                        color: textColor,
                                        size: 22,
                                      ),
                                    ))
                            // ─── Untuk teks: tampilkan INISIAL ───
                            : Center(
                                child: Text(
                                  initials,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Astral',
                                    height: 1.2,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (storyCount > 1)
                    Positioned(
                      right: -4,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppThemeHelper.isModernTheme
                              ? AppThemeController.current.primary
                              : kComicBlack,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: Text(
                          '$storyCount',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),

            // ─── Nama user ───
            Text(
              displayName,
              style: TextStyle(
                color: textColor,
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
                fontStyle: FontStyle.italic,
                letterSpacing: 0.2,
                height: 1.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showAddStatusSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppThemeHelper.isModernTheme
          ? AppThemeController.current.card
          : kComicCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(kRadius2Xl)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Buat Story",
                style: TextStyle(
                  color: inkOnCard,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Astral',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatusOption("Teks", Icons.text_fields, () async {
                    Navigator.pop(context);
                    await _pickTextStatus();
                  }),
                  _buildStatusOption("Foto", Icons.photo, () async {
                    Navigator.pop(context);
                    await _pickMediaStatus(ImageSource.gallery, 'image');
                  }),
                  _buildStatusOption("Video", Icons.videocam, () async {
                    Navigator.pop(context);
                    await _pickMediaStatus(ImageSource.gallery, 'video');
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusOption(String title, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: comicCircle(
              bg: kComicBlue,
              borderWidth: kBorderThick,
              shadowOffset: kShadowSm,
            ),
            child: Icon(icon, color: AppThemeController.current.card, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: inkOnCard,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTextStatus() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppThemeHelper.isModernTheme
            ? AppThemeController.current.card
            : kComicCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusXl),
          side: BorderSide(color: kComicBlack, width: kBorderThick),
        ),
        title: Text(
          "Buat Story Teks",
          style: TextStyle(
            color: inkOnCard,
            fontWeight: FontWeight.w900,
            fontFamily: 'Astral',
          ),
        ),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: TextStyle(
            color: inkOnCard,
            fontWeight: FontWeight.w900,
            fontFamily: 'Astral',
          ),
          decoration: InputDecoration(
            hintText: "Tulis storymu...",
            hintStyle: TextStyle(
              color: AppThemeController.current.muted,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
            ),
            filled: true,
            fillColor: kComicCream2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              borderSide: BorderSide(color: kComicBlack, width: 2.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              borderSide: BorderSide(color: kComicBlack, width: 2.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              borderSide: BorderSide(color: kComicBlue, width: 3),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Batal",
              style: TextStyle(
                color: AppThemeController.current.muted,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
              ),
            ),
          ),
          Container(
            decoration: comicBox(
              bg: kComicBlue,
              borderWidth: 2.5,
              shadowOffset: 3,
              radius: kRadiusMd,
            ),
            child: TextButton(
              onPressed: () async {
                if (controller.text.isEmpty) return;
                final textContent = controller.text;
                Navigator.pop(context);

                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: comicBox(
                        bg: kComicCream,
                        borderWidth: kBorderThick,
                        shadowOffset: kShadowMd,
                        radius: kRadiusLg,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              color: kComicBlue,
                              strokeWidth: 3,
                            ),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Membuat story...',
                            style: TextStyle(
                              color: inkOnCard,
                              fontFamily: 'Astral',
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                try {
                  final res = await http
                      .post(
                        Uri.parse('$baseUrl/api/stories/text?key=$sessionKey'),
                        headers: {'Content-Type': 'application/json'},
                        body: jsonEncode({'content': textContent}),
                      )
                      .timeout(const Duration(seconds: 10));

                  if (mounted) Navigator.pop(context);

                  final data = jsonDecode(res.body);
                  if (data['valid'] == true && mounted) {
                    setState(() {
                      _myStatuses.insert(0, data['story']);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '✅ Story teks berhasil dibuat!',
                          style: TextStyle(
                            color: inkOnCard,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        backgroundColor: kComicGreen,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(kRadiusMd),
                          side: BorderSide(color: kComicBlack, width: 2.5),
                        ),
                      ),
                    );
                    _fetchStories();
                  } else {
                    throw Exception(data['message'] ?? 'Gagal membuat story');
                  }
                } catch (e) {
                  if (mounted) Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Gagal buat story: $e',
                          style: TextStyle(
                            color: inkOnCard,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        backgroundColor: kComicBlue,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(kRadiusMd),
                          side: BorderSide(color: kComicBlack, width: 2.5),
                        ),
                      ),
                    );
                  }
                }
              },
              child: Text(
                "Kirim",
                style: TextStyle(
                  color: inkOnCard,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Astral',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickMediaStatus(ImageSource source, String type) async {
    try {
      XFile? pickedFile;

      if (type == 'video') {
        pickedFile = await _imagePicker.pickVideo(
          source: source,
          maxDuration: const Duration(seconds: 60),
        );
      } else {
        pickedFile = await _imagePicker.pickImage(
          source: source,
          imageQuality: 80,
          maxWidth: 1200,
        );
      }

      if (pickedFile == null) return;

      final file = File(pickedFile.path);

      if (!await file.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '❌ File tidak ditemukan!',
                style: TextStyle(
                  color: inkOnCard,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                ),
              ),
              backgroundColor: kComicBlue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadiusMd),
                side: BorderSide(color: kComicBlack, width: 2.5),
              ),
            ),
          );
        }
        return;
      }

      final fileSize = await file.length();
      final fileSizeMB = fileSize / (1024 * 1024);

      if (fileSizeMB > 10) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '❌ File terlalu besar!\n📦 Ukuran: ${fileSizeMB.toStringAsFixed(2)} MB\n📏 Maksimal: 10 MB',
                style: TextStyle(
                  color: inkOnCard,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  height: 1.5,
                ),
              ),
              backgroundColor: kComicBlue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadiusMd),
                side: BorderSide(color: kComicBlack, width: 2.5),
              ),
              duration: const Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: comicBox(
                bg: kComicCream,
                borderWidth: kBorderThick,
                shadowOffset: kShadowMd,
                radius: kRadiusLg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      color: kComicBlue,
                      strokeWidth: 3,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Mengupload...',
                    style: TextStyle(
                      color: inkOnCard,
                      fontFamily: 'Astral',
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      final mimeType = _getMimeType(pickedFile.path);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/stories/media?key=$sessionKey'),
      );

      request.fields['type'] = type;
      request.fields['size'] = fileSize.toString();

      request.files.add(
        await http.MultipartFile.fromPath(
          'media',
          pickedFile.path,
          contentType: MediaType.parse(mimeType),
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 90),
      );
      final responseData = await streamedResponse.stream
          .bytesToString()
          .timeout(const Duration(seconds: 90));
      final result = jsonDecode(responseData);

      if (mounted) Navigator.pop(context);

      if (result['valid'] == true && mounted) {
        setState(() {
          _myStatuses.insert(0, result['story']);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ ${type == 'video' ? 'Video' : 'Foto'} story berhasil diupload!',
              style: TextStyle(
                color: inkOnCard,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
              ),
            ),
            backgroundColor: kComicGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              side: BorderSide(color: kComicBlack, width: 2.5),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        _fetchStories();
      } else if (mounted) {
        final errorMsg = result['message'] ?? 'Upload gagal, coba lagi!';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '❌ $errorMsg',
              style: TextStyle(
                color: inkOnCard,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
              ),
            ),
            backgroundColor: kComicBlue,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              side: BorderSide(color: kComicBlack, width: 2.5),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);

      String errorMessage = e.toString().replaceFirst('Exception: ', '');

      if (errorMessage.contains('SocketConnection') ||
          errorMessage.contains('Connection reset')) {
        errorMessage =
            'Koneksi terputus!\n• Cek koneksi internet\n• File mungkin terlalu besar\n• Coba lagi';
      } else if (errorMessage.contains('TimeoutException')) {
        errorMessage =
            'Upload timeout!\n• Koneksi lambat\n• File terlalu besar\n• Coba lagi';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '❌ Gagal upload: $errorMessage',
              style: TextStyle(
                color: inkOnCard,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                height: 1.5,
              ),
            ),
            backgroundColor: kComicBlue,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusMd),
              side: BorderSide(color: kComicBlack, width: 2.5),
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _fetchStories() async {
    try {
      final allRes = await http
          .get(Uri.parse('$baseUrl/api/stories?key=$sessionKey'))
          .timeout(const Duration(seconds: 8));

      if (allRes.statusCode == 200) {
        final allData = jsonDecode(allRes.body);
        if (allData['valid'] == true && mounted) {
          final allStories = List<Map<String, dynamic>>.from(
            allData['stories'] ?? [],
          );
          final my = allStories
              .where(
                (s) =>
                    s['username']?.toString().toLowerCase() ==
                    widget.username.toLowerCase(),
              )
              .toList();
          final others = allStories
              .where(
                (s) =>
                    s['username']?.toString().toLowerCase() !=
                    widget.username.toLowerCase(),
              )
              .toList();
          setState(() {
            _myStatuses = my;
            _otherStatuses = others;
          });
        }
      } else {
        await _fetchStoriesSeparate();
      }
    } catch (e) {
      debugPrint('❌ Fetch stories error: $e');
      await _fetchStoriesSeparate();
    }
  }

  Future<void> _fetchStoriesSeparate() async {
    try {
      final myRes = await http
          .get(Uri.parse('$baseUrl/api/stories/my?key=$sessionKey'))
          .timeout(const Duration(seconds: 8));

      if (myRes.statusCode == 200) {
        final myData = jsonDecode(myRes.body);
        if (myData['valid'] == true && mounted) {
          setState(() {
            _myStatuses =
                List<Map<String, dynamic>>.from(myData['stories'] ?? [])
                    .map(
                      (s) => {
                        ...s,
                        'username': s['username'] ?? widget.username,
                      },
                    )
                    .toList();
          });
        }
      }

      final othersRes = await http
          .get(Uri.parse('$baseUrl/api/stories/others?key=$sessionKey'))
          .timeout(const Duration(seconds: 8));

      if (othersRes.statusCode == 200) {
        final othersData = jsonDecode(othersRes.body);
        if (othersData['valid'] == true && mounted) {
          setState(() {
            _otherStatuses = List<Map<String, dynamic>>.from(
              othersData['stories'] ?? [],
            );
          });
        }
      }
    } catch (e) {
      debugPrint('❌ Fetch stories separate error: $e');
    }
  }

  void _viewMyStatus() {
    if (_myStatuses.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Belum ada story kamu')));
      return;
    }
    _viewStatusGroup(_myStatuses.map((s) => {...s, '_isMine': true}).toList());
  }

  void _viewStatusDetail(Map<String, dynamic> status) {
    _viewStatusGroup([status]);
  }

  void _viewStatusGroup(List<Map<String, dynamic>> userStories) {
    if (userStories.isEmpty) return;
    final stories = List<Map<String, dynamic>>.from(userStories);
    stories.sort((a, b) {
      final timeA =
          DateTime.tryParse(a['time']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final timeB =
          DateTime.tryParse(b['time']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return timeA.compareTo(timeB);
    });

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black,
      builder: (_) => _StoryGroupViewerWidget(
        stories: stories,
        sessionKey: sessionKey,
        baseUrl: baseUrl,
        onDeleteMine: (deletedId) {
          if (!mounted) return;
          setState(() {
            _myStatuses.removeWhere((s) => s['id']?.toString() == deletedId);
          });
          // Setelah hapus, sinkronkan kembali grup dengan server.
          _fetchStories();
        },
      ),
    );
  }

  // ─── THANKS TO BANNER ────────────────────────────────────────
  Widget _buildThanksToBanner() {
    return GestureDetector(
      onTap: () => Navigator.push(context, _slideRoute(const ThanksToPage())),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Container(
          decoration: comicBox(
            bg: kComicYellow,
            borderWidth: kBorderThick,
            shadowOffset: kShadowMd,
            radius: kRadiusLg,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: comicBox(
                  bg: kComicBlue,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                  radius: kRadiusMd,
                ),
                child: Icon(
                  Icons.people_alt_rounded,
                  color: inkOnCard,
                  size: 28,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Thanks To",
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontFamily: "Astral",
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Our Team & Contributors",
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        fontFamily: "Astral",
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: inkOnCard, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  // ─── DASHBOARD CARD ──────────────────────────────────────────
  // X-ONXY FUTURE DASHBOARD: visual baru tanpa mengubah route, role, atau API.
  Widget _buildDashboardCard() {
    final expiry = DateTime.tryParse(expiredDate);
    final now = DateTime.now();
    final daysLeft = expiry == null
        ? null
        : (expiry.isAfter(now)
              ? (expiry.difference(now).inHours / 24).ceil()
              : 0);
    final status = daysLeft == null
        ? 'UNKNOWN'
        : (daysLeft == 0
              ? 'EXPIRED'
              : (daysLeft <= 3
                    ? 'CRITICAL'
                    : (daysLeft <= 7 ? 'WARNING' : 'ACTIVE')));
    final progress = daysLeft == null
        ? 0.0
        : (daysLeft / 30.0).clamp(0.0, 1.0).toDouble();
    final formattedExpiry = expiry == null
        ? 'Tidak tersedia'
        : '${expiry.day.toString().padLeft(2, '0')}/${expiry.month.toString().padLeft(2, '0')}/${expiry.year}';

    return FutureDashboardCard(
      username: username,
      role: _roleDisplayName(role),
      accountStatus: status,
      expiredLabel: formattedExpiry,
      daysLeft: daysLeft,
      accountProgress: progress,
      onlineCount: onlineUsers,
      deviceModel: _deviceModel,
      androidVersion: _androidVersion,
      networkType: _networkType,
      activeConnections: activeConns,
      sessionKey: sessionKey,
      deviceReady: _deviceInfoLoaded,
    );
  }

  Widget _buildWelcomeStatChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    bool showProgress = false,
    double progressValue = 0.0,
    Color? progressColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: comicBox(
          bg: kComicCream2,
          borderWidth: 2,
          shadowOffset: 2,
          radius: kRadiusSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: inkOnCard, size: 10),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                    letterSpacing: 0.15,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                color: inkOnCard,
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
                height: 1.2,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (showProgress) ...[
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progressValue.clamp(0.0, 1.0),
                  minHeight: 3,
                  backgroundColor: inkOnNeutral.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progressColor ?? color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatClock(DateTime dt) {
    return "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
  }

  // ─── MANAGEMENT CHAT (GRID 2x2 — Dynamic Theme) ─────────────
  Widget _buildManagementChat() {
    final theme = AppThemeController.current;
    final isComic = theme.isComic;

    // ✅ Palet warna dynamic — beda per mode
    // Original → clean solid colors
    // Comic    → bold comic colors
    final colorChatPrivate = isComic ? kComicRed : theme.primary;
    final colorChatGlobal = isComic ? kComicBlue : theme.secondary;
    final colorMusik = isComic ? kComicGreen : theme.primary;
    final colorDevice = isComic ? kComicPurple : theme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          // ═══ ROW 1: Chat Private | Chat Global ═══
          Row(
            children: [
              Expanded(
                child: _buildMenuGridButton(
                  label: 'CHAT PRIVATE',
                  icon: Icons.chat_rounded,
                  bgColor: colorChatPrivate,
                  onTap: () => _showChatUserDialog(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMenuGridButton(
                  label: 'CHAT GLOBAL',
                  icon: Icons.public_rounded,
                  bgColor: colorChatGlobal,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PublicChatPage(
                          sessionKey: widget.sessionKey,
                          username: widget.username,
                          role: widget.role,
                        ),
                      ),
                    ).then((_) {
                      if (mounted) setState(() {});
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ═══ ROW 2: Musik | Device Dashboard ═══
          Row(
            children: [
              Expanded(
                child: _buildMenuGridButton(
                  label: 'MUSIK',
                  icon: Icons.music_note_rounded,
                  bgColor: colorMusik,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MusikPage()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMenuGridButton(
                  label: 'DEVICE',
                  icon: Icons.phonelink_lock_rounded,
                  bgColor: colorDevice,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DeviceDashboardPage(
                          username: widget.username,
                          role: widget.role,
                          sessionKey: widget.sessionKey,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!['member', 'free'].contains(role.trim().toLowerCase())) ...[
                Expanded(
                  child: _buildMenuGridButton(
                    label: 'BENEFIT VIP',
                    icon: Icons.workspace_premium_rounded,
                    bgColor: theme.primary,
                    onTap: () => Navigator.push(
                      context,
                      _slideRoute(
                        VipBenefitsPage(
                          sessionKey: sessionKey,
                          username: username,
                          role: role,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: _buildMenuGridButton(
                  label: 'LINKGB',
                  icon: Icons.link_rounded,
                  bgColor: theme.secondary,
                  onTap: () => Navigator.push(
                    context,
                    _slideRoute(
                      LinkGbPage(
                        sessionKey: sessionKey,
                        username: username,
                        role: role,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── GRID BUTTON BUILDER (Dynamic) ──────────────────────
  Widget _buildMenuGridButton({
    required String label,
    required IconData icon,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    final theme = AppThemeController.current;
    final isComic = theme.isComic;

    // ✅ Warna border & shadow menyesuaikan mode
    final naruto = AppThemeHelper.isDarkComicTheme;
    final readableBackground = naruto
        ? Color.lerp(theme.card, bgColor, .38)!
        : bgColor;
    final luminance = readableBackground.withAlpha(255).computeLuminance();
    final foreground = (luminance + .05) / .05 >= 1.05 / (luminance + .05)
        ? Colors.black
        : inkOnCard;
    final borderColor = naruto
        ? theme.border
        : (isComic ? kComicBlack : theme.border);
    final shadowColor = isComic ? kComicBlack : theme.border.withOpacity(0.3);
    final borderWidth = isComic ? kBorderHeavy : 1.5;
    final shadowOffset = isComic ? 5.0 : 2.0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: readableBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: Offset(shadowOffset, shadowOffset),
              blurRadius: isComic ? 0 : 6,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14 - borderWidth),
          child: Stack(
            children: [
              // ─── Icon besar transparan di kanan bawah ───
              Positioned(
                right: -18,
                bottom: -18,
                child: Icon(
                  icon,
                  color: foreground.withOpacity(0.15),
                  size: 110,
                ),
              ),

              // ─── Aksen garis putih di kiri ───
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: isComic ? 5 : 4,
                  color: naruto ? bgColor : foreground.withOpacity(0.85),
                ),
              ),

              // ─── Konten utama ───
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon putih di atas
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: foreground.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: foreground.withOpacity(0.35),
                          width: isComic ? 1.5 : 1.0,
                        ),
                      ),
                      child: Icon(icon, color: foreground, size: 22),
                    ),
                    Spacer(),
                    // Label
                    Text(
                      label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                        letterSpacing: 1.0,
                        height: 1.2,
                        // A white-on-white offset shadow makes letters look doubled.
                        shadows: naruto || foreground == Colors.black
                            ? null
                            : (isComic
                                  ? [
                                      Shadow(
                                        color: AppThemeController.current.muted,
                                        blurRadius: 1,
                                        offset: Offset(1, 1),
                                      ),
                                    ]
                                  : null),
                      ),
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

  // ─── QUICK ACTIONS SECTION ─────────────────────────────────
  Widget _buildQuickActionsSection() {
    final actions = [
      _QuickActionData(
        icon: FontAwesomeIcons.telegram,
        bgIcon: Icons.link_rounded,
        title: 'LINKGB Telegram',
        subtitle: 'Generate link 1x • ACC foto',
        gradient: [kComicBlue, kComicPurple],
        onTap: () => Navigator.push(
          context,
          _slideRoute(
            LinkGbPage(sessionKey: sessionKey, username: username, role: role),
          ),
        ),
      ),
      _QuickActionData(
        icon: FontAwesomeIcons.whatsapp,
        bgIcon: FontAwesomeIcons.whatsapp,
        title: 'Manage Sender',
        subtitle: 'Manage your active sender',
        gradient: [kComicBlue, kComicBlue],
        onTap: () =>
            Navigator.push(
              context,
              _slideRoute(
                BugSenderPage(
                  sessionKey: sessionKey,
                  username: username,
                  role: role,
                ),
              ),
            ).then((_) {
              if (mounted && _newsPageCtrl.hasClients) {
                setState(() {
                  _currentNewsPage = 0.0;
                  _newsPageViewKey++;
                });
                _newsPageCtrl.jumpToPage(0);
              }
            }),
      ),
      _QuickActionData(
        icon: FontAwesomeIcons.screwdriverWrench,
        bgIcon: FontAwesomeIcons.screwdriverWrench,
        title: 'X-ONXY Builder',
        subtitle: 'Build APK via GitHub Actions',
        gradient: [kComicBlue, kComicBlue],
        onTap: () => Navigator.push(
          context,
          _slideRoute(
            GithubBuilderPage(sessionKey: sessionKey, username: username),
          ),
        ),
      ),
      _QuickActionData(
        icon: FontAwesomeIcons.tiktok,
        bgIcon: FontAwesomeIcons.tiktok,
        title: 'TikTok',
        subtitle: 'Watch & Scroll TikTok',
        gradient: [kComicRed, kComicRed],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TiktokPage()),
        ),
      ),
      _QuickActionData(
        icon: FontAwesomeIcons.telegram,
        bgIcon: FontAwesomeIcons.telegram,
        title: 'Chat Developer',
        subtitle: 'Developer X-ONXY',
        gradient: [kComicBlue, kComicBlue],
        onTap: () => _openUrl('https://t.me/DarkArmufa'),
      ),
      _QuickActionData(
        icon: FontAwesomeIcons.bookQuran,
        bgIcon: FontAwesomeIcons.bookQuran,
        title: 'Al Quran',
        subtitle: 'Baca Al-Quran',
        gradient: [kComicPurple, kComicPurple],
        onTap: () => Navigator.push(context, _slideRoute(AlQuranPage())),
      ),
      _QuickActionData(
        icon: FontAwesomeIcons.tv,
        bgIcon: FontAwesomeIcons.tv,
        title: 'Anime',
        subtitle: 'Discover & Watch Anime',
        gradient: [kComicOrange, kComicOrange],
        onTap: () => Navigator.push(context, _slideRoute(HomeAnimePage())),
      ),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: comicBox(
                  bg: kComicBlue,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                  radius: kRadiusMd,
                ),
                child: Icon(Icons.bolt_rounded, color: inkOnCard, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'QUICK ACTIONS',
                    style: TextStyle(
                      color: inkOnCard,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      fontFamily: 'Astral',
                      letterSpacing: 1,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    'Fitur Cepat Akses',
                    style: TextStyle(
                      color: inkOnCard,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                      height: 1.3,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: comicBox(
                  bg: kComicYellow,
                  borderWidth: 2,
                  shadowOffset: 2,
                  radius: kRadiusPill,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kComicBlack,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'X-ONXY',
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _qaPageCtrl,
            itemCount: actions.length,
            onPageChanged: (index) {
              if (mounted) setState(() => _currentQaPage = index.toDouble());
            },
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _buildAnimatedQuickActionCard(
                action: actions[index],
                index: index,
                currentPage: _currentQaPage,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(actions.length, (index) {
            final bool isActive = _currentQaPage.round() == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isActive ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: isActive
                    ? AppThemeController.current.primary
                    : comicSurface,
                border: Border.all(color: kComicBlack, width: 1.5),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildAnimatedQuickActionCard({
    required _QuickActionData action,
    required int index,
    required double currentPage,
  }) {
    bool _pressed = false;
    final double distance = (index - currentPage).abs();
    final double targetScale = distance <= 0.01 ? 1.0 : 0.85;
    final double targetOpacity = distance <= 0.01 ? 1.0 : 0.6;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: targetScale, end: targetScale),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
      builder: (context, scaleValue, child) {
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: targetOpacity, end: targetOpacity),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
          builder: (context, opacityValue, child) {
            return Transform.scale(
              scale: scaleValue,
              child: Opacity(
                opacity: opacityValue,
                child: Container(
                  decoration: comicBox(
                    bg: AppThemeHelper.isDarkComicTheme
                        ? Color.lerp(
                            AppThemeController.current.card,
                            action.gradient.first,
                            .38,
                          )!
                        : action.gradient.first,
                    borderWidth: kBorderHeavy,
                    shadowOffset: distance <= 0.01 ? kShadowLg : kShadowMd,
                    radius: kRadiusXl,
                  ),
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      return GestureDetector(
                        onTapDown: (_) => setState(() => _pressed = true),
                        onTapUp: (_) {
                          setState(() => _pressed = false);
                          action.onTap();
                        },
                        onTapCancel: () => setState(() => _pressed = false),
                        child: AnimatedScale(
                          scale: _pressed ? 0.92 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              kRadiusXl - kBorderHeavy,
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -12,
                                  bottom: -12,
                                  child: AnimatedOpacity(
                                    duration: const Duration(milliseconds: 350),
                                    opacity: distance <= 0.01 ? 0.15 : 0.08,
                                    child: Icon(
                                      action.bgIcon,
                                      color: inkOnCard,
                                      size: 110,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(22),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: distance <= 0.01 ? 56 : 50,
                                        height: distance <= 0.01 ? 56 : 50,
                                        decoration: comicBox(
                                          bg: AppThemeController.current.card,
                                          borderWidth: kBorderMd,
                                          shadowOffset: kShadowSm,
                                          radius: kRadiusMd,
                                        ),
                                        child: Icon(
                                          action.icon,
                                          color: action.gradient.first,
                                          size: distance <= 0.01 ? 28 : 24,
                                        ),
                                      ),
                                      const Spacer(),
                                      Align(
                                        alignment: Alignment.topRight,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          decoration: comicBox(
                                            bg: kComicYellow,
                                            borderWidth: 2,
                                            shadowOffset: 2,
                                            radius: kRadiusPill,
                                          ),
                                          child: Text(
                                            distance <= 0.01
                                                ? 'ACTIVE →'
                                                : 'Tap →',
                                            style: TextStyle(
                                              color: inkOnCard,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                              fontFamily: 'Astral',
                                              height: 1.2,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        action.title,
                                        style: TextStyle(
                                          color: inkOnCard,
                                          fontWeight: FontWeight.w900,
                                          fontSize: distance <= 0.01 ? 19 : 17,
                                          fontFamily: 'Astral',
                                          letterSpacing: distance <= 0.01
                                              ? 1
                                              : 0,
                                          height: 1.2,
                                          shadows: [
                                            Shadow(
                                              color: AppThemeController
                                                  .current
                                                  .muted,
                                              blurRadius: 2,
                                              offset: Offset(1, 1),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        action.subtitle,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(
                                            distance <= 0.01 ? 0.95 : 0.8,
                                          ),
                                          fontSize: distance <= 0.01 ? 13 : 12,
                                          fontWeight: FontWeight.w900,
                                          fontFamily: 'Astral',
                                          height: 1.3,
                                          shadows: [
                                            Shadow(
                                              color: AppThemeController
                                                  .current
                                                  .muted,
                                              blurRadius: 2,
                                              offset: Offset(1, 1),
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
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ─── LATEST UPDATES ───────────────────────────────────────────
  Widget _buildLatestUpdates() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: comicBox(
                  bg: kComicBlue,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                  radius: kRadiusMd,
                ),
                child: Icon(
                  Icons.dashboard_customize_rounded,
                  color: inkOnCard,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LATEST UPDATES',
                    style: TextStyle(
                      color: inkOnCard,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      fontFamily: 'Astral',
                      letterSpacing: 1.5,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    'Update terbaru dari X-ONXY',
                    style: TextStyle(
                      color: inkOnCard,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                      height: 1.3,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (newsList.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: comicBox(
                    bg: kComicGreen,
                    borderWidth: 2,
                    shadowOffset: 2,
                    radius: kRadiusPill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AnimatedDot(color: inkOnCard, size: 5),
                      const SizedBox(width: 5),
                      Text(
                        '${newsList.length} New',
                        style: TextStyle(
                          color: inkOnCard,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (newsList.isNotEmpty)
          SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: newsList.length,
              itemBuilder: (ctx, i) => _buildNewsCardModern(newsList[i]),
            ),
          ),
        if (newsList.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              height: 100,
              decoration: comicBox(
                bg: kComicCream,
                borderWidth: kBorderThick,
                shadowOffset: kShadowMd,
                radius: kRadiusLg,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inbox_rounded,
                    color: Colors.white.withOpacity(0.3),
                    size: 32,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tidak ada update',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNewsCardModern(dynamic item) {
    final imgUrl = item['image']?.toString() ?? '';
    final title = item['title']?.toString() ?? 'No Title';
    final date =
        item['date']?.toString() ?? item['created_at']?.toString() ?? '';
    final description = item['description']?.toString() ?? '';
    final cardWidth = (MediaQuery.of(context).size.width / 2) - 22;

    return Container(
      width: cardWidth,
      margin: const EdgeInsets.only(right: 12),
      decoration: comicBox(
        bg: kComicCream,
        borderWidth: kBorderThick,
        shadowOffset: kShadowMd,
        radius: kRadiusLg,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(kRadiusLg - kBorderThick),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 110,
                  width: double.infinity,
                  color: comicSurface,
                  child: imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: comicSurface,
                            child: Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.white.withOpacity(0.2),
                                size: 32,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          color: comicSurface,
                          child: Center(
                            child: Icon(
                              Icons.article_rounded,
                              color: Colors.white.withOpacity(0.2),
                              size: 32,
                            ),
                          ),
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: comicBox(
                      bg: kComicBlue,
                      borderWidth: 2,
                      shadowOffset: 2,
                      radius: kRadiusSm,
                    ),
                    child: Text(
                      'NEW',
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: inkOnCard,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        color: Colors.white.withOpacity(0.4),
                        size: 10,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        date.isNotEmpty
                            ? (date.length > 10 ? date.substring(0, 10) : date)
                            : 'Baru saja',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          height: 1.2,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: comicCircle(
                          bg: kComicBlue,
                          borderWidth: 1.5,
                          shadowOffset: 1,
                        ),
                        child: Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: inkOnCard,
                          size: 8,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── PRAYER SECTION ───────────────────────────────────────────
  Widget _buildPrayerSection() {
    final prayerColors = [
      kComicBlue,
      kComicOrange,
      kComicBlue,
      kComicPurple,
      kComicBlue,
    ];
    final prayerIcons = [
      Icons.nights_stay_rounded,
      Icons.wb_sunny_rounded,
      Icons.cloud_rounded,
      Icons.wb_twilight_rounded,
      Icons.nightlight_round,
    ];
    final prayerKeys = ['Subuh', 'Dzuhur', 'Ashar', 'Maghrib', 'Isya'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: kBorderThick,
          shadowOffset: kShadowLg,
          radius: kRadiusLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: comicBox(
                    bg: kComicGreen,
                    borderWidth: kBorderMd,
                    shadowOffset: kShadowSm,
                    radius: kRadiusMd,
                  ),
                  child: Center(
                    child: Icon(Icons.mosque, color: inkOnCard, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'JADWAL SHOLAT',
                        style: TextStyle(
                          color: inkOnCard,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          fontFamily: 'Astral',
                          letterSpacing: 1.5,
                          height: 1.2,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            color: inkOnCard,
                            size: 10,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _prayerCity,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral',
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _locationLoading
                      ? null
                      : _detectLocationAndFetchPrayer,
                  child: Container(
                    width: 38,
                    height: 38,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: comicCircle(
                      bg: kComicBlue,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                    ),
                    child: _locationLoading
                        ? Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(
                              color: inkOnCard,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Icon(
                            _locationGranted
                                ? Icons.my_location_rounded
                                : Icons.refresh_rounded,
                            color: inkOnCard,
                            size: 18,
                          ),
                  ),
                ),
                GestureDetector(
                  onTap: _showChangeCityDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: comicBox(
                      bg: kComicRed,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                      radius: kRadiusMd,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_location_alt_rounded,
                          color: inkOnCard,
                          size: 12,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'GANTI',
                          style: TextStyle(
                            color: inkOnCard,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_nextPrayerLabel.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: comicBox(
                  bg: kComicYellow,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                  radius: kRadiusMd,
                ),
                child: Row(
                  children: [
                    ScaleTransition(
                      scale: _pulseAnim,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: kComicRed,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Menuju $_nextPrayerLabel : $_nextPrayerTime',
                        style: TextStyle(
                          color: inkOnCard,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          height: 1.2,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: comicBox(
                        bg: kComicRed,
                        borderWidth: 1.5,
                        shadowOffset: 1,
                        radius: kRadiusSm,
                      ),
                      child: Text(
                        'NOW',
                        style: TextStyle(
                          color: inkOnCard,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            if (_prayerLoading)
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: CircularProgressIndicator(
                    color: kComicRed,
                    strokeWidth: 3,
                  ),
                ),
              )
            else
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: prayerKeys.length,
                  itemBuilder: (ctx, i) {
                    final key = prayerKeys[i];
                    final time = _prayerTimes[key] ?? '--:--';
                    final color = prayerColors[i];
                    final icon = prayerIcons[i];
                    final isNext = key == _nextPrayerLabel;
                    return Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 96,
                      decoration: comicBox(
                        bg: color,
                        borderWidth: isNext ? kBorderHeavy : kBorderThick,
                        shadowOffset: isNext ? kShadowLg : kShadowMd,
                        radius: kRadiusMd,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 6,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon, color: inkOnCard, size: 22),
                            const SizedBox(height: 6),
                            Text(
                              key.toUpperCase(),
                              style: TextStyle(
                                color: inkOnCard,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                fontFamily: 'Astral',
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              time,
                              style: TextStyle(
                                color: inkOnCard,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── HADITH SECTION ───────────────────────────────────────────
  Widget _buildHadithSection() {
    if (_hadithLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Container(
          height: 200,
          decoration: comicBox(
            bg: kComicCream,
            borderWidth: kBorderThick,
            shadowOffset: kShadowMd,
            radius: kRadiusLg,
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: kComicRed, strokeWidth: 3),
                SizedBox(height: 12),
                Text(
                  'Memuat Hadith...',
                  style: TextStyle(
                    color: inkOnCard,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final arabic =
        _hadith?['data']?['text']?['ar'] ??
        'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى';
    final indo =
        _hadith?['data']?['text']?['id'] ??
        'Sesungguhnya setiap amalan tergantung pada niatnya.';
    final number = _hadith?['data']?['id']?.toString() ?? '1';
    final source = _hadith?['data']?['source']?.toString() ?? 'Muslim';
    final grade = _hadith?['data']?['grade']?.toString() ?? 'Sahih Muslim';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: kBorderThick,
          shadowOffset: kShadowLg,
          radius: kRadiusLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: comicBox(
                    bg: kComicPurple,
                    borderWidth: kBorderMd,
                    shadowOffset: kShadowSm,
                    radius: kRadiusMd,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: inkOnCard,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HADITH OF THE DAY',
                        style: TextStyle(
                          color: inkOnCard,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          fontFamily: 'Astral',
                          letterSpacing: 1.5,
                          height: 1.2,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: kComicRed,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              grade,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                                height: 1.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _fetchRandomHadith,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: comicCircle(
                      bg: kComicRed,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                    ),
                    child: Icon(
                      Icons.refresh_rounded,
                      color: inkOnCard,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () =>
                  _showHadithFullDialog(arabic, indo, source, number, grade),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: comicBox(
                      bg: kComicCream2,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                      radius: kRadiusMd,
                    ),
                    child: Text(
                      arabic,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        color: inkOnCard,
                        fontSize: 17,
                        height: 2.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: comicBox(
                      bg: kComicCream2,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                      radius: kRadiusMd,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            indo,
                            style: TextStyle(
                              color: inkOnCard,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              fontFamily: 'Astral',
                              height: 1.8,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          margin: const EdgeInsets.only(left: 8),
                          decoration: comicCircle(
                            bg: kComicRed,
                            borderWidth: 2,
                            shadowOffset: 2,
                          ),
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: inkOnCard,
                            size: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: comicBox(
                    bg: kComicYellow,
                    borderWidth: kBorderThin,
                    shadowOffset: 2,
                    radius: kRadiusSm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        color: inkOnCard,
                        size: 12,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${source.isNotEmpty ? source : "Muslim"} #$number',
                        style: TextStyle(
                          color: inkOnCard,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _fetchRandomHadith,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: comicBox(
                      bg: kComicCream2,
                      borderWidth: kBorderThin,
                      shadowOffset: 2,
                      radius: kRadiusSm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          color: inkOnCard,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tap ganti',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Blokir tombol back HP — user tidak bisa kembali ke login/splash.
      canPop: false,
      child: ValueListenableBuilder<AppThemePreset>(
        valueListenable: AppThemeController.instance,
        builder: (context, theme, _) {
          return AnimatedBuilder(
            animation: XonxySoundtrackService.instance,
            builder: (context, _) => Scaffold(
              key: _scaffoldKey,
              backgroundColor: Colors.transparent,
              appBar: _buildAppBar(),
              drawer: _buildDrawer(),
              body: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _onPagePointerDown,
                onPointerUp: _onPagePointerUp,
                child: Stack(
                  children: [
                    // ═══ LAYER 1: Background ═══
                    if (AppThemeHelper.isNebulaTheme)
                      const Positioned.fill(
                        child: ThemeBackdrop(withVideo: false),
                      )
                    else if (AppThemeHelper.isComicPopTheme)
                      const Positioned.fill(child: ThemeBackdrop())
                    else if (!AppThemeHelper.isDarkComicTheme)
                      Positioned.fill(
                        child: ColoredBox(color: theme.background),
                      ),
                    if (theme.isComic && !AppThemeHelper.isComicPopTheme)
                      CustomPaint(
                        size: Size.infinite,
                        painter: _GridPatternPainter(
                          gridColor: theme.border.withOpacity(0.05),
                          lineColor: theme.border.withOpacity(0.03),
                          spacing: 35,
                        ),
                      ),

                    // ═══ LAYER 2: Konten Utama (scroll, tab, dll) ═══
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, anim) {
                        if (!AppThemeHelper.isRamadanTheme ||
                            MediaQuery.disableAnimationsOf(context)) {
                          return FadeTransition(opacity: anim, child: child);
                        }
                        final motion = anim.drive(
                          CurveTween(curve: Curves.easeOutCubic),
                        );
                        return FadeTransition(
                          opacity: motion,
                          child: SlideTransition(
                            position: motion.drive(
                              Tween<Offset>(
                                begin: const Offset(.055, .018),
                                end: Offset.zero,
                              ),
                            ),
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey(_navIndex),
                        child: _buildCurrentPage(),
                      ),
                    ),

                    // ═══ LAYER 3: ornamen Keris (kerajaan) / Levi (tema lainnya).
                    // Jangan menutupi menu model dan gelombang saat tab AI terbuka.
                    if (_navIndex != 5 && AppThemeHelper.isKerajaanTheme)
                      Positioned(
                        top: 4, // ← jarak dari atas body (bukan AppBar)
                        right: 10, // ← geser dari kanan
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _leviFloatCtrl,
                            builder: (_, child) => Transform.translate(
                              offset: Offset(0, _leviFloatAnim.value),
                              child: Transform.rotate(
                                angle: 0.05 * (_leviFloatAnim.value / 3),
                                alignment: Alignment.topCenter,
                                child: child,
                              ),
                            ),
                            child: Image.asset(
                              AppThemeHelper.isKerajaanTheme
                                  ? 'assets/images/keris_majapahit.png'
                                  : 'assets/images/levi.png',
                              width: 85,
                              height: 125,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),

                    // ═══ LAYER 4: Swipe Handle & Bottom Nav ═══
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _SwipeUpHandle(
                        onTap: _showNav,
                        accentColor: kRed,
                        lightColor: kBorder,
                        bottomPadding: MediaQuery.of(context).padding.bottom,
                      ),
                    ),
                    if (_isNavVisible)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: AnimatedBuilder(
                          animation: _navRevealAnimation,
                          builder: (context, child) {
                            final double t = _navRevealAnimation.value;
                            return Opacity(
                              opacity: t.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, (1 - t) * 140),
                                child: child,
                              ),
                            );
                          },
                          child: _buildBottomNav(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ); // end PopScope
  }

  // ─── APPBAR ──────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    final theme = AppThemeController.current;
    final compact = MediaQuery.of(context).size.width < 380;

    // Empat shortcut saja: Notifikasi, Profil, Bantuan/CS, Musik.
    // Comic Pop menggunakan satu tampilan tetap.
    Widget actionIcon(IconData icon, String tooltip, VoidCallback action) {
      return Padding(
        padding: EdgeInsets.only(right: compact ? 1 : 3),
        child: IconButton(
          tooltip: tooltip,
          onPressed: action,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          constraints: BoxConstraints(
            minWidth: compact ? 36 : 40,
            minHeight: 40,
          ),
          icon: Container(
            width: compact ? 32 : 35,
            height: compact ? 32 : 35,
            decoration: BoxDecoration(
              color: theme.primary.withOpacity(.09),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppThemeHelper.isComicPopTheme
                    ? theme.border
                    : theme.primary.withOpacity(.10),
                width: AppThemeHelper.isComicPopTheme ? 1.9 : 1,
              ),
            ),
            child: Icon(icon, size: compact ? 17 : 19, color: theme.primary),
          ),
        ),
      );
    }

    final modern = AppThemeHelper.isModernTheme;
    return AppBar(
      backgroundColor: theme.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: modern
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            )
          : (AppThemeHelper.isComicPopTheme
                ? const Border(
                    bottom: BorderSide(color: Color(0xFF191919), width: 2.2),
                  )
                : null),
      toolbarHeight: 65,
      titleSpacing: 0,
      leadingWidth: compact ? 47 : 54,
      leading: IconButton(
        tooltip: 'Buka menu',
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        icon: Icon(Icons.menu_rounded, color: theme.text, size: 25),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 44 : 48,
            height: compact ? 44 : 48,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [theme.primary, theme.secondary],
              ),
              borderRadius: BorderRadius.circular(14),
              border: AppThemeHelper.isComicPopTheme
                  ? Border.all(color: theme.border, width: 2.0)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: AppThemeHelper.isComicPopTheme
                      ? theme.border
                      : theme.primary.withOpacity(.2),
                  blurRadius: AppThemeHelper.isComicPopTheme ? 0 : 14,
                  offset: Offset(
                    AppThemeHelper.isComicPopTheme ? 3 : 0,
                    AppThemeHelper.isComicPopTheme ? 3 : 6,
                  ),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset(
                'assets/images/logo.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [theme.primary, theme.secondary],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(Icons.bolt_rounded, color: inkOnCard, size: 18),
                ),
              ),
            ),
          ),
          SizedBox(width: compact ? 6 : 9),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'X-ONXY',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Astral',
                    fontSize: compact ? 14 : 16,
                    fontWeight: FontWeight.w900,
                    color: theme.text,
                    letterSpacing: .5,
                  ),
                ),
                if (!compact)
                  Text(
                    'YOUR FUTURE SPACE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: theme.muted,
                      letterSpacing: .7,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Notifikasi tersedia untuk seluruh akun; hak administrasi tetap
        // diperiksa oleh NotificationPage sesuai role masing-masing.
        actionIcon(
          Icons.notifications_none_rounded,
          'Notifikasi',
          () => Navigator.push(
            context,
            _slideRoute(
              NotificationPage(
                sessionKey: sessionKey,
                username: username,
                role: role,
              ),
            ),
          ),
        ),
        actionIcon(
          Icons.account_circle_outlined,
          'Profil',
          () => Navigator.push(
            context,
            _slideRoute(
              ProfilePage(
                username: username,
                password: password,
                role: role,
                expiredDate: expiredDate,
                sessionKey: sessionKey,
              ),
            ),
          ),
        ),
        actionIcon(
          Icons.support_agent_rounded,
          'CS / Bantuan',
          () => Navigator.push(context, _slideRoute(const ContactPage())),
        ),
        actionIcon(
          Icons.music_note_rounded,
          'Musik',
          () => Navigator.push(context, _slideRoute(const MusikPage())),
        ),
        const SizedBox(width: 3),
      ],
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(
          XonxySoundtrackService.instance.isStarted &&
                  !XonxySoundtrackService.instance.isMiniBarHidden
              ? 38
              : 1,
        ),
        child:
            XonxySoundtrackService.instance.isStarted &&
                !XonxySoundtrackService.instance.isMiniBarHidden
            ? const DashboardMusicStrip()
            : Container(height: 1, color: theme.border.withOpacity(.6)),
      ),
    );
  }

  // ─── BOTTOM NAV ──────────────────────────────────────────────
  Widget _buildBottomNav() {
    return XonxyLiquidGlassNav(
      items: const [
        LiquidNavItem(icon: Icons.space_dashboard_rounded, label: 'HOME'),
        LiquidNavItem(icon: Icons.grid_view_rounded, label: 'MENU'),
        LiquidNavItem(icon: Icons.devices_other_rounded, label: 'RAT'),
        LiquidNavItem(icon: Icons.auto_fix_high_rounded, label: 'TOOLS'),
        LiquidNavItem(icon: Icons.palette_rounded, label: 'TEMA'),
      ],
      selectedIndex: _navIndex,
      onSelected: _onNavTap,
    );
  }

  // ─── DRAWER ──────────────────────────────────────────────────
  Widget _buildDrawer() {
    final List<Map<String, dynamic>> drawerItems = [];

    if (roleLevel.containsKey(role)) {
      if ((roleLevel[role] ?? 0) >= (roleLevel['developer'] ?? 14)) {
        drawerItems.add({
          'icon': Icons.code_rounded,
          'label': 'Developer Page',
          'page': DeveloperPage(sessionKey: sessionKey),
          'role': 'developer',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['staff'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.military_tech_rounded,
          'label': 'Staff Page',
          'page': StaffPage(sessionKey: sessionKey),
          'role': 'staff',
        });
      }
      if (role == 'mafia' || role == 'developer') {
        drawerItems.add({
          'icon': Icons.local_police_rounded,
          'label': 'Mafia Page',
          'page': MafiaPage(sessionKey: sessionKey),
          'role': 'mafia',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['high_admin'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.verified_user_rounded,
          'label': 'High Admin Page',
          'page': HighAdminPage(sessionKey: sessionKey),
          'role': 'high_admin',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['admin_atas'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.admin_panel_settings_rounded,
          'label': 'Admin Page',
          'page': AdminAtasPage(sessionKey: sessionKey),
          'role': 'admin_atas',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['moderator'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.shield_rounded,
          'label': 'Moderator Page',
          'page': ModeratorPage(sessionKey: sessionKey),
          'role': 'moderator',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['founder'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.workspace_premium_rounded,
          'label': 'Founder Page',
          'page': FounderPage(sessionKey: sessionKey),
          'role': 'founder',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['kingz'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.emoji_events,
          'label': 'Kingz Page',
          'page': KingzPage(sessionKey: sessionKey),
          'role': 'kingz',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['high owner'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.stars_rounded,
          'label': 'High Owner Page',
          'page': HighOwnerPage(sessionKey: sessionKey),
          'role': 'high owner',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['owner'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.workspace_premium_rounded,
          'label': 'Owner Page',
          'page': OwnerPage(sessionKey: sessionKey, username: username),
          'role': 'owner',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['tk'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.security_rounded,
          'label': 'TK Page',
          'page': TkPage(sessionKey: sessionKey),
          'role': 'tk',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['admin'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.admin_panel_settings_rounded,
          'label': 'Partner Page',
          'page': AdminPage(sessionKey: sessionKey),
          'role': 'admin',
        });
      }
      if ((roleLevel[role] ?? 0) >= (roleLevel['reseller'] ?? 100)) {
        drawerItems.add({
          'icon': Icons.storefront_rounded,
          'label': 'Seller Page',
          'page': SellerPage(keyToken: sessionKey),
          'role': 'reseller',
        });
      }
    }

    return Drawer(
      backgroundColor: AppThemeHelper.isModernTheme
          ? AppThemeController.current.card
          : kComicCream,
      width: MediaQuery.of(context).size.width * 0.8,
      child: Column(
        children: [
          Container(
            height: 240,
            color: AppThemeHelper.isModernTheme
                ? AppThemeController.current.surface
                : kComicCream2,
            child: Stack(
              children: [
                Image.asset(
                  'assets/images/banner.jpg',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: 240,
                  errorBuilder: (_, __, ___) => Container(color: kComicCream2),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.2),
                        Colors.black.withOpacity(0.75),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: comicCircle(
                            bg: kComicBlue,
                            borderWidth: kBorderHeavy,
                            shadowOffset: kShadowMd,
                          ),
                          child: ClipOval(
                            child: _profileImage != null
                                ? Image.file(
                                    _profileImage!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Image.asset(
                                      'assets/images/logo.jpg',
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Image.asset(
                                    'assets/images/logo.jpg',
                                    fit: BoxFit.cover,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          username,
                          style: TextStyle(
                            color: inkOnCard,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                            height: 1.2,
                            shadows: [
                              Shadow(
                                color: AppThemeController.current.muted,
                                blurRadius: 1,
                                offset: Offset(1, 1),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: comicBox(
                            bg: kComicBlue,
                            borderWidth: 2,
                            shadowOffset: 2,
                            radius: kRadiusPill,
                          ),
                          child: Text(
                            _roleDisplayName(role).toUpperCase(),
                            style: TextStyle(
                              color: inkOnCard,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral',
                              letterSpacing: 1.5,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: AppThemeHelper.isModernTheme
                  ? AppThemeController.current.card
                  : kComicCream,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  WalletDrawerBalance(
                    sessionKey: sessionKey,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SaldoPage(sessionKey: sessionKey),
                        ),
                      );
                    },
                  ),
                  _buildCompactDrawerUpgradeCard(),
                  const SizedBox(height: 5),
                  for (var item in drawerItems)
                    _buildDrawerItem(
                      icon: item['icon'],
                      label: item['label'],
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => item['page']),
                        ).then((_) {
                          if (mounted && _newsPageCtrl.hasClients) {
                            setState(() {
                              _currentNewsPage = 0.0;
                              _newsPageViewKey++;
                            });
                            _newsPageCtrl.jumpToPage(0);
                          }
                        });
                      },
                    ),

                  // ═══════════════════════════════════════════════════════════
                  // ✅ MENU SETORAN — SEMUA ROLE BISA AKSES
                  // ═══════════════════════════════════════════════════════════
                  if (role.trim().toLowerCase() != 'mafia')
                    _buildDrawerItem(
                      icon: Icons.upload_file_rounded,
                      label: 'Kirim Setoran PT-PT',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          _slideRoute(
                            StoransPage(
                              sessionKey: sessionKey,
                              username: username,
                              role: role,
                            ),
                          ),
                        ).then((_) {
                          if (mounted && _newsPageCtrl.hasClients) {
                            setState(() {
                              _currentNewsPage = 0.0;
                              _newsPageViewKey++;
                            });
                            _newsPageCtrl.jumpToPage(0);
                          }
                        });
                      },
                    ),
                  // ═══════════════════════════════════════════════════════════

                  // Member tidak memiliki akses Benefit VIP.
                  if (!['member', 'free'].contains(role.trim().toLowerCase()))
                    _buildDrawerItem(
                      icon: Icons.workspace_premium_rounded,
                      label: 'Benefit VIP',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          _slideRoute(
                            VipBenefitsPage(
                              sessionKey: sessionKey,
                              username: username,
                              role: role,
                            ),
                          ),
                        );
                      },
                    ),

                  // LINKGB: satu kesempatan per akun, request ulang via bukti foto.
                  _buildDrawerItem(
                    icon: Icons.link_rounded,
                    label: 'LINKGB Telegram',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        _slideRoute(
                          LinkGbPage(
                            sessionKey: sessionKey,
                            username: username,
                            role: role,
                          ),
                        ),
                      );
                    },
                  ),

                  _buildDrawerItem(
                    icon: Icons.palette_rounded,
                    label: 'Pengaturan Tema',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, _slideRoute(const ThemePage()));
                    },
                  ),

                  // XONXY AI tersedia meski gelembung disembunyikan sampai login ulang.
                  // Berbeda dari ketuk bubble (pop-up), menu ini membuka chat fullscreen.
                  _buildDrawerItem(
                    icon: Icons.smart_toy_rounded,
                    label: 'XONXY AI',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        _slideRoute(
                          AiGelombangPage(
                            sessionKey: sessionKey,
                            fullChatOnly: true,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: FontAwesomeIcons.tiktok,
                    label: 'TikTok',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TiktokPage(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.history_rounded,
                    label: 'Riwayat Aktivitas',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        _slideRoute(
                          RiwayatPage(sessionKey: sessionKey, role: role),
                        ),
                      ).then((_) {
                        if (mounted && _newsPageCtrl.hasClients) {
                          setState(() {
                            _currentNewsPage = 0.0;
                            _newsPageViewKey++;
                          });
                          _newsPageCtrl.jumpToPage(0);
                        }
                      });
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.lock_outline_rounded,
                    label: 'Ganti Password',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        _slideRoute(
                          ChangePasswordPage(
                            username: username,
                            sessionKey: sessionKey,
                            role: role,
                          ),
                        ),
                      );
                    },
                  ),
                  // Tampilkan versi di lib/app_version.dart, dengan perlindungan
                  // versi metadata APK yang mungkin sudah lebih baru.
                  FutureBuilder<String>(
                    future: XonxyAppUpdate.currentVersion(),
                    builder: (context, snapshot) => Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      child: Center(
                        child: Text(
                          'X-ONXY • Versi ${XonxyAppUpdate.formatVersion(snapshot.data ?? XonxyAppVersion.current)}',
                          style: const TextStyle(
                            color: Color(0xFF596E87),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDrawerItem(
                    icon: Icons.logout_rounded,
                    label: 'Keluar',
                    isLogout: true,
                    onTap: () async {
                      Navigator.pop(context);
                      XonxyFloatingAiSession.endSession();
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      await XonxySoundtrackService.instance.stop();
                      if (!mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const FingerprintIntroPage(
                            nextPage: LoginPage(),
                            phase: 'before_login',
                          ),
                        ),
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Akses upgrade tunggal, tepat di bawah kartu saldo.
  // Ukuran sengaja ringkas supaya daftar halaman role tetap mudah discroll.
  Widget _buildCompactDrawerUpgradeCard() {
    final isNaruto = AppThemeHelper.isDarkComicTheme;
    final currentTheme = AppThemeController.current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isNaruto
                  ? const [Color(0xFF35204C), Color(0xFF241B38)]
                  : [
                      currentTheme.primary,
                      currentTheme.primary.withOpacity(0.83),
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isNaruto
                  ? currentTheme.primary
                  : kComicBlue.withOpacity(0.65),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: isNaruto
                    ? currentTheme.secondary.withOpacity(0.2)
                    : kComicBlue.withOpacity(0.12),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                _slideRoute(
                  UpgradeRolePage(
                    sessionKey: sessionKey,
                    username: username,
                    role: role,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      color: inkOnCard,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'UPGRADE ROLE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Astral',
                            color: inkOnCard,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.35,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih role premium',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: inkOnCard, size: 23),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    // Naruto uses dark cards. Never put the old comic's black ink on them.
    // Other presets retain their existing foreground/background colors.
    final isNaruto = AppThemeHelper.isDarkComicTheme;
    final isModern = AppThemeHelper.isModernTheme;
    final currentTheme = AppThemeController.current;
    final foreground = isModern
        ? (isLogout ? inkOnCard : currentTheme.text)
        : (isNaruto ? inkOnCard : (isLogout ? inkOnCard : inkOnNeutral));
    final background = isModern
        ? (isLogout ? currentTheme.accentRed : currentTheme.surface)
        : (isNaruto
              ? (isLogout ? const Color(0xFF382039) : currentTheme.card)
              : (isLogout ? kComicRed : kComicCream));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: isModern
          ? BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isLogout
                    ? currentTheme.accentRed.withOpacity(.55)
                    : currentTheme.border.withOpacity(.85),
              ),
              boxShadow: isLogout
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
            )
          : comicBox(
              bg: background,
              border: isNaruto
                  ? (isLogout ? currentTheme.primary : currentTheme.secondary)
                  : null,
              borderWidth: kBorderThick,
              shadowOffset: kShadowSm,
              radius: kRadiusMd,
            ),
      child: ListTile(
        iconColor: foreground,
        textColor: foreground,
        leading: Icon(icon, color: foreground, size: 20),
        title: Text(
          label,
          style: TextStyle(
            color: foreground,
            fontWeight: isModern ? FontWeight.w600 : FontWeight.w900,
            fontSize: 14,
            fontFamily: isModern ? 'Roboto' : 'Astral',
            height: 1.2,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: isModern ? foreground.withOpacity(.6) : foreground,
          size: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            isModern ? 16 : kRadiusMd - kBorderThick,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// GLOBAL VARS & WIDGETS DI LUAR CLASS
// ═══════════════════════════════════════════════════════════════════════════

int _activeVideoCount = 0;

// ─── COMMENT SHEET ─────────────────────────────────────────────────
void _showCommentSheet(
  BuildContext parentContext,
  String storyId,
  List<dynamic> initialComments,
  String sessionKey,
  String baseUrl,
  Function(List<dynamic>, int) onUpdate,
) {
  List<dynamic> comments = List.from(initialComments);
  final textCtrl = TextEditingController();

  showModalBottomSheet(
    context: parentContext,
    backgroundColor: AppThemeHelper.isModernTheme
        ? AppThemeController.current.card
        : kComicCream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(kRadius2Xl)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.65,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: kComicBlack,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: comicCircle(
                          bg: kComicBlue,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                        ),
                        child: Icon(
                          Icons.chat_bubble_outline,
                          color: inkOnCard,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Komentar (${comments.length})',
                        style: TextStyle(
                          color: inkOnCard,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(height: 2, color: kComicBlack.withOpacity(0.2)),
                Expanded(
                  child: comments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                color: inkOnCard,
                                size: 48,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Belum ada komentar',
                                style: TextStyle(
                                  color: inkOnCard,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Astral',
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: comments.length,
                          itemBuilder: (ctx, i) {
                            final c = comments[i];
                            final name = c['username']?.toString() ?? 'User';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: comicBox(
                                bg: kComicCream2,
                                borderWidth: kBorderThin,
                                shadowOffset: kShadowSm,
                                radius: kRadiusMd,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: comicCircle(
                                      bg: kComicBlue,
                                      borderWidth: kBorderThin,
                                      shadowOffset: kShadowSm,
                                    ),
                                    child: Center(
                                      child: Text(
                                        name.substring(0, 1).toUpperCase(),
                                        style: TextStyle(
                                          color: inkOnCard,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                          fontFamily: 'Astral',
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: TextStyle(
                                            color: inkOnCard,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            fontFamily: 'Astral',
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          c['message']?.toString() ?? '',
                                          style: TextStyle(
                                            color: inkOnCard,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            fontFamily: 'Astral',
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Container(
                    decoration: comicBox(
                      bg: kComicCream2,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                      radius: kRadiusPill,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: textCtrl,
                            style: TextStyle(
                              color: inkOnCard,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral',
                            ),
                            decoration: InputDecoration(
                              hintText: 'Tulis komentar...',
                              hintStyle: TextStyle(
                                color: AppThemeController.current.muted,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            final msg = textCtrl.text.trim();
                            if (msg.isEmpty) return;
                            textCtrl.clear();

                            try {
                              final res = await http
                                  .post(
                                    Uri.parse(
                                      '$baseUrl/api/stories/$storyId/comment?key=$sessionKey',
                                    ),
                                    headers: {
                                      'Content-Type': 'application/json',
                                    },
                                    body: jsonEncode({'message': msg}),
                                  )
                                  .timeout(const Duration(seconds: 5));

                              if (res.statusCode == 200) {
                                final data = jsonDecode(res.body);
                                if (data['valid'] == true) {
                                  setSheetState(() {
                                    comments.add(data['comment']);
                                  });
                                  onUpdate(comments, comments.length);
                                }
                              }
                            } catch (e) {
                              debugPrint('❌ Comment error: $e');
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.all(4),
                            decoration: comicCircle(
                              bg: kComicBlue,
                              borderWidth: kBorderMd,
                              shadowOffset: kShadowSm,
                            ),
                            child: Icon(
                              Icons.send_rounded,
                              color: inkOnCard,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ─── BUILD STORY CONTENT ───────────────────────────────────────────
Widget _buildStoryContent({
  required String type,
  required String content,
  required String mediaUrl,
}) {
  if (type == 'text') {
    return Container(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: SingleChildScrollView(
            child: Text(
              content,
              style: TextStyle(
                color: inkOnCard,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  if (type == 'image') {
    return Container(
      color: Colors.black,
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 4.0,
        child: Center(
          child: mediaUrl.startsWith('http')
              ? Image.network(
                  mediaUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(color: kComicBlue),
                    );
                  },
                  errorBuilder: (_, __, ___) => const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 60,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Gambar gagal dimuat',
                          style: TextStyle(
                            color: Colors.white54,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const Icon(Icons.image, color: Colors.white54, size: 60),
        ),
      ),
    );
  }

  if (type == 'video') {
    if (!mediaUrl.startsWith('http')) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.videocam_off_rounded, color: Colors.white54, size: 60),
              SizedBox(height: 12),
              Text(
                'URL video tidak valid',
                style: TextStyle(
                  color: Colors.white70,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return _StoryVideoWidget(mediaUrl: mediaUrl);
  }

  return Container(
    color: Colors.black,
    child: const Center(
      child: Text(
        'Konten tidak didukung',
        style: TextStyle(
          color: Colors.white54,
          fontFamily: 'Astral',
          fontWeight: FontWeight.w900,
        ),
      ),
    ),
  );
}

// ─── STORY GROUP VIEWER: SATU USER, BANYAK SLIDE ───────────────────
// Backend tetap menyimpan setiap story sebagai record tersendiri.
// Tampilan di sisi Flutter mengelompokkan record berdasarkan username.
class _StoryGroupViewerWidget extends StatefulWidget {
  final List<Map<String, dynamic>> stories;
  final String sessionKey;
  final String baseUrl;
  final void Function(String deletedId) onDeleteMine;

  const _StoryGroupViewerWidget({
    required this.stories,
    required this.sessionKey,
    required this.baseUrl,
    required this.onDeleteMine,
  });

  @override
  State<_StoryGroupViewerWidget> createState() =>
      _StoryGroupViewerWidgetState();
}

class _StoryGroupViewerWidgetState extends State<_StoryGroupViewerWidget> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _recordView(0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _recordView(int index) {
    if (index < 0 || index >= widget.stories.length) return;
    final storyId = widget.stories[index]['id']?.toString() ?? '';
    if (storyId.isEmpty) return;
    http
        .post(
          Uri.parse(
            '${widget.baseUrl}/api/stories/$storyId/view?key=${widget.sessionKey}',
          ),
        )
        .timeout(const Duration(seconds: 5))
        .catchError((_) => http.Response('', 500));
  }

  void _changePage(int nextIndex) {
    if (nextIndex < 0) return;
    if (nextIndex >= widget.stories.length) {
      Navigator.of(context).pop();
      return;
    }
    _pageController.animateToPage(
      nextIndex,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SizedBox.expand(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.stories.length,
              onPageChanged: (index) {
                if (!mounted) return;
                setState(() => _currentIndex = index);
                _recordView(index);
              },
              itemBuilder: (context, index) {
                // Jangan siapkan video slide lain saat halaman sedang aktif:
                // ini mencegah beberapa audio/video diputar bersamaan.
                if (index != _currentIndex) {
                  return const ColoredBox(color: Colors.black);
                }
                final story = widget.stories[index];
                final content = story['content']?.toString() ?? '';
                return _StoryViewerWidget(
                  key: ValueKey('xonxy_story_${story['id']}_$index'),
                  type: story['type']?.toString() ?? 'text',
                  content: content,
                  mediaUrl:
                      story['mediaUrl']?.toString() ??
                      story['url']?.toString() ??
                      content,
                  statusUsername: story['username']?.toString() ?? 'User',
                  isMine: story['_isMine'] == true,
                  storyId: story['id']?.toString() ?? '',
                  sessionKey: widget.sessionKey,
                  baseUrl: widget.baseUrl,
                  onDeleteMine: widget.onDeleteMine,
                  onPrevious: index > 0 ? () => _changePage(index - 1) : null,
                  onNext: () => _changePage(index + 1),
                );
              },
            ),
            if (widget.stories.length > 1)
              Positioned(
                top: MediaQuery.of(context).padding.top + 3,
                left: 12,
                right: 12,
                child: IgnorePointer(
                  child: Row(
                    children: List.generate(
                      widget.stories.length,
                      (index) => Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: index <= _currentIndex
                                ? inkOnCard
                                : Colors.white.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── STORY VIEWER WIDGET ───────────────────────────────────────────
class _StoryViewerWidget extends StatefulWidget {
  final String type;
  final String content;
  final String mediaUrl;
  final String statusUsername;
  final bool isMine;
  final String storyId;
  final String sessionKey;
  final String baseUrl;
  final void Function(String deletedId) onDeleteMine;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const _StoryViewerWidget({
    super.key,
    required this.type,
    required this.content,
    required this.mediaUrl,
    required this.statusUsername,
    required this.isMine,
    required this.storyId,
    required this.sessionKey,
    required this.baseUrl,
    required this.onDeleteMine,
    this.onPrevious,
    this.onNext,
  });

  @override
  State<_StoryViewerWidget> createState() => _StoryViewerWidgetState();
}

class _StoryViewerWidgetState extends State<_StoryViewerWidget> {
  int _likesCount = 0;
  int _commentsCount = 0;
  int _viewsCount = 0;
  bool _isLiked = false;
  List<dynamic> _comments = [];
  bool _socialLoaded = false;

  @override
  void initState() {
    super.initState();
    _fetchSocialData();
  }

  @override
  void dispose() {
    _activeVideoCount = 0;
    debugPrint('✅ _StoryViewerWidget disposed (video stopped)');
    super.dispose();
  }

  Future<void> _fetchSocialData() async {
    if (widget.storyId.isEmpty || _socialLoaded) return;
    _socialLoaded = true;

    try {
      final res = await http
          .get(
            Uri.parse(
              '$baseUrl/api/stories/${widget.storyId}/social?key=${widget.sessionKey}',
            ),
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          setState(() {
            _likesCount = data['likesCount'] ?? 0;
            _commentsCount = data['commentsCount'] ?? 0;
            _viewsCount = data['viewsCount'] ?? 0;
            _isLiked = data['isLiked'] ?? false;
            _comments = data['comments'] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint('❌ Fetch social error: $e');
    }
  }

  Future<void> _toggleLike() async {
    try {
      final res = await http
          .post(
            Uri.parse(
              '$baseUrl/api/stories/${widget.storyId}/like?key=${widget.sessionKey}',
            ),
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          setState(() {
            _isLiked = data['liked'] ?? false;
            _likesCount = data['likesCount'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint('❌ Like error: $e');
    }
  }

  void _openComments() async {
    List<dynamic> latest = _comments;
    try {
      final res = await http
          .get(
            Uri.parse(
              '$baseUrl/api/stories/${widget.storyId}/comments?key=${widget.sessionKey}',
            ),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          latest = data['comments'] ?? [];
        }
      }
    } catch (_) {}

    if (!mounted) return;

    _showCommentSheet(
      context,
      widget.storyId,
      latest,
      widget.sessionKey,
      widget.baseUrl,
      (newComments, newCount) {
        if (mounted) {
          setState(() {
            _comments = newComments;
            _commentsCount = newCount;
          });
        }
      },
    );
  }

  Future<void> _deleteStory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppThemeHelper.isModernTheme
            ? AppThemeController.current.card
            : kComicCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusXl),
          side: BorderSide(color: kComicBlack, width: kBorderThick),
        ),
        title: Text(
          'Hapus Story?',
          style: TextStyle(
            color: inkOnCard,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          'Story ini akan dihapus permanen. Lanjutkan?',
          style: TextStyle(
            color: inkOnCard,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Batal',
              style: TextStyle(
                color: AppThemeController.current.muted,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Container(
            decoration: comicBox(
              bg: kComicBlue,
              borderWidth: 2.5,
              shadowOffset: 3,
              radius: kRadiusMd,
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Hapus',
                style: TextStyle(
                  color: inkOnCard,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final res = await http
          .delete(
            Uri.parse(
              '$baseUrl/api/stories/${widget.storyId}?key=${widget.sessionKey}',
            ),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body);
      if (data['valid'] == true && mounted) {
        widget.onDeleteMine(widget.storyId);
        if (mounted) Navigator.pop(context);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                '✅ Story berhasil dihapus!',
                style: TextStyle(
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                ),
              ),
              backgroundColor: kComicGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadiusMd),
                side: BorderSide(color: kComicBlack, width: 2.5),
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Delete error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: _buildStoryContent(
                type: widget.type,
                content: widget.content,
                mediaUrl: widget.mediaUrl,
              ),
            ),
            // Ketuk kiri/kanan untuk pindah antar slide milik user ini.
            Positioned(
              top: 96,
              bottom: 115,
              left: 0,
              right: 0,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: widget.onPrevious,
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: widget.onNext,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.85),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: comicCircle(
                          bg: kComicBlue,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                        ),
                        child: Icon(
                          widget.type == 'video'
                              ? Icons.videocam
                              : widget.type == 'image'
                              ? Icons.image
                              : Icons.text_fields,
                          color: inkOnCard,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.statusUsername,
                              style: TextStyle(
                                color: inkOnCard,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                              ),
                            ),
                            if (widget.isMine)
                              const Text(
                                '(Story Saya)',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Astral',
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.isMine)
                        GestureDetector(
                          onTap: _deleteStory,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            margin: const EdgeInsets.only(right: 8),
                            decoration: comicCircle(
                              bg: kComicBlue,
                              borderWidth: kBorderMd,
                              shadowOffset: kShadowSm,
                            ),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              color: inkOnCard,
                              size: 18,
                            ),
                          ),
                        ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: comicCircle(
                            bg: AppThemeController.current.card,
                            borderWidth: kBorderMd,
                            shadowOffset: kShadowSm,
                          ),
                          child: Icon(Icons.close, color: inkOnCard, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.storyId.isNotEmpty)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.95),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _toggleLike,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: comicBox(
                              bg: _isLiked ? kComicBlue : kComicCream,
                              borderWidth: kBorderMd,
                              shadowOffset: kShadowSm,
                              radius: kRadiusPill,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: _isLiked ? inkOnCard : inkOnNeutral,
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$_likesCount',
                                  style: TextStyle(
                                    color: _isLiked ? inkOnCard : inkOnNeutral,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Astral',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: _openComments,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: comicBox(
                              bg: kComicCream,
                              borderWidth: kBorderMd,
                              shadowOffset: kShadowSm,
                              radius: kRadiusPill,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.chat_bubble_outline,
                                  color: inkOnCard,
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$_commentsCount',
                                  style: TextStyle(
                                    color: inkOnCard,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Astral',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: comicBox(
                            bg: kComicCream,
                            borderWidth: kBorderMd,
                            shadowOffset: kShadowSm,
                            radius: kRadiusPill,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.remove_red_eye_outlined,
                                color: inkOnCard,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$_viewsCount',
                                style: TextStyle(
                                  color: inkOnCard,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Astral',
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
          ],
        ),
      ),
    );
  }
}

// ─── STORY VIDEO WIDGET ────────────────────────────────────────────
class _StoryVideoWidget extends StatefulWidget {
  final String mediaUrl;
  const _StoryVideoWidget({required this.mediaUrl});

  @override
  State<_StoryVideoWidget> createState() => _StoryVideoWidgetState();
}

class _StoryVideoWidgetState extends State<_StoryVideoWidget> {
  BetterPlayerController? _controller;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _activeVideoCount++;
    debugPrint('🎬 Video player created. Active count: $_activeVideoCount');
    if (_activeVideoCount > 1) {
      debugPrint('⚠️ Multiple video detected! Forcing cleanup...');
    }
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      final dataSource = BetterPlayerDataSource(
        BetterPlayerDataSourceType.network,
        widget.mediaUrl,
        videoFormat: BetterPlayerVideoFormat.other,
        headers: {
          'User-Agent': 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
        },
        cacheConfiguration: BetterPlayerCacheConfiguration(
          useCache: true,
          maxCacheSize: 50 * 1024 * 1024,
          maxCacheFileSize: 10 * 1024 * 1024,
        ),
      );

      final config = BetterPlayerConfiguration(
        autoPlay: true,
        looping: false,
        fit: BoxFit.cover,
        aspectRatio: 16 / 9,
        autoDispose: true,
        allowedScreenSleep: false,
        startAt: Duration.zero,
        handleLifecycle: true,
        controlsConfiguration: const BetterPlayerControlsConfiguration(
          showControls: false,
          enableProgressBar: false,
          enableProgressText: false,
          enableFullscreen: false,
          enableMute: false,
          enableSkips: false,
          enablePlayPause: false,
        ),
      );

      _controller = BetterPlayerController(
        config,
        betterPlayerDataSource: dataSource,
      );

      _controller?.addEventsListener((event) {
        if (!mounted) return;
        if (event.betterPlayerEventType == BetterPlayerEventType.initialized) {
          setState(() => _isLoading = false);
        } else if (event.betterPlayerEventType ==
            BetterPlayerEventType.exception) {
          setState(() {
            _isLoading = false;
            _hasError = true;
          });
        }
      });

      Future.delayed(const Duration(seconds: 5), () {
        if (mounted && _isLoading) {
          setState(() => _isLoading = false);
        }
      });
    } catch (e) {
      debugPrint('❌ Video init error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    try {
      _controller?.pause();
      _controller?.dispose(forceDispose: true);
      _controller = null;
    } catch (e) {
      debugPrint('⚠️ Dispose error: $e');
    }
    _activeVideoCount--;
    if (_activeVideoCount < 0) _activeVideoCount = 0;
    debugPrint('🛑 Video disposed. Active count: $_activeVideoCount');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: kComicBlue, size: 60),
              SizedBox(height: 12),
              Text(
                'Gagal memuat video',
                style: TextStyle(
                  color: Colors.white70,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_controller != null && !_isLoading)
            BetterPlayer(controller: _controller!),
          if (_isLoading)
            Center(
              child: CircularProgressIndicator(
                color: kComicBlue,
                strokeWidth: 3,
              ),
            ),
        ],
      ),
    );
  }
}

// ─── QUICK ACTION DATA ─────────────────────────────────────────────
class _QuickActionData {
  final IconData icon;
  final IconData bgIcon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback onTap;
  const _QuickActionData({
    required this.icon,
    required this.bgIcon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });
}

// ─── NAV ITEM ──────────────────────────────────────────────────────
// ─── SLIDE ROUTE ───────────────────────────────────────────────────
PageRoute _slideRoute(Widget page) => PageRouteBuilder(
  pageBuilder: (_, __, ___) => page,
  transitionDuration: const Duration(milliseconds: 350),
  transitionsBuilder: (_, anim, __, child) => SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
    child: FadeTransition(opacity: anim, child: child),
  ),
);

// ─── SWIPE UP HANDLE ───────────────────────────────────────────────
class _SwipeUpHandle extends StatefulWidget {
  final VoidCallback onTap;
  final Color accentColor;
  final Color lightColor;
  final double bottomPadding;
  const _SwipeUpHandle({
    required this.onTap,
    required this.accentColor,
    required this.lightColor,
    required this.bottomPadding,
  });
  @override
  State<_SwipeUpHandle> createState() => _SwipeUpHandleState();
}

class _SwipeUpHandleState extends State<_SwipeUpHandle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final double offsetY = -3 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));
          return Padding(
            padding: EdgeInsets.only(bottom: 6 + widget.bottomPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.translate(
                  offset: Offset(0, offsetY),
                  child: Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: inkOnCard,
                    size: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: kComicBlack,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
