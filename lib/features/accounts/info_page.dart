import 'dart:async';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import '../../api_config.dart';
import '../../core/theme/comic_theme.dart';

// ─── ROLE HELPERS (SINKRON DENGAN DASHBOARD) ──────────────────────────────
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

String _roleDisplayName(String role) {
  switch (role.toLowerCase()) {
    case 'developer': return 'Developer';
    case 'moderator': return 'Moderator';
    case 'admin_atas': return 'Admin';
    case 'high_admin': return 'High Admin';
    case 'mafia': return 'Mafia';
    case 'staff': return 'Staff';
    case 'founder':   return 'Founder';
    case 'kingz':     return 'Kingz';
    case 'high owner':return 'High Owner';
    case 'owner':     return 'Owner';
    case 'tk':        return 'TK';
    case 'admin':     return 'Partner';
    case 'reseller':  return 'Reseller';
    case 'vip':       return 'VIP';
    case 'free':      return 'Free';
    case 'member':    return 'Member';
    default:          return role.toUpperCase();
  }
}

Color _roleColor(String role) {
  switch (role.toLowerCase()) {
    case 'developer': return kComicRed;
    case 'moderator': return kComicRed;
    case 'admin_atas': return kComicRed;
    case 'high_admin': return kComicRed;
    case 'mafia': return kComicRed;
    case 'staff': return kComicRed;
    case 'founder':   return kComicRed;
    case 'kingz':     return kComicRed;
    case 'high owner':return kComicRed;
    case 'owner':     return kComicRed;
    case 'tk':        return kComicRed;
    case 'admin':     return kComicRed;
    case 'reseller':  return kComicRed;
    case 'vip':       return kComicRed;
    case 'member':    return kComicRed;
    default:          return kComicRed;
  }
}

IconData _roleIcon(String role) {
  switch (role.toLowerCase()) {
    case 'developer': return Icons.code_rounded;
    case 'moderator': return Icons.shield_rounded;
    case 'admin_atas': return Icons.admin_panel_settings_rounded;
    case 'high_admin': return Icons.verified_user_rounded;
    case 'mafia': return Icons.local_police_rounded;
    case 'staff': return Icons.military_tech_rounded;
    case 'founder':   return Icons.workspace_premium_rounded;
    case 'kingz':     return Icons.emoji_events;
    case 'high owner':return Icons.stars_rounded;
    case 'owner':     return Icons.workspace_premium_rounded;
    case 'tk':        return Icons.security_rounded;
    case 'admin':     return Icons.admin_panel_settings_rounded;
    case 'reseller':  return Icons.storefront_rounded;
    case 'vip':       return Icons.star_rounded;
    case 'member':    return Icons.person_rounded;
    default:          return Icons.person_rounded;
  }
}

// ─── COMIC THEME ALIAS (OPSI B: DYNAMIC GETTER) ───────────────────────────────
class _C {
  static Color get bg        => kComicCream2;
  static Color get surface   => kComicCream;
  static Color get card      => kComicCream;
  static Color get border    => kComicBlack;
  static Color get borderLit => kComicBlack;

  static Color get blue      => kComicRed;
  static Color get blueMid   => kComicBlue;
  static Color get blueLight => kComicBlue;

  static Color get green     => kComicGreen;
  static Color get amber     => kComicOrange;
  static Color get red       => kComicRed;
  static Color get purple    => kComicPurple;

  static Color get text      => kComicReadableInk;
  static Color get textSub   => AppThemeHelper.isDarkComicTheme ? const Color(0xFFE1E3F7) : const Color(0xFF3A3A3A);
  static Color get textDim   => AppThemeHelper.isDarkComicTheme ? const Color(0xFFC7C9DE) : AppThemeController.current.muted;

  // ❌ Gradient ga bisa di-const karena pake getter
  static LinearGradient get btnGrad => LinearGradient(
    colors: [kComicRed, kComicBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// ─── Rules data (OPSI B: pake final, bukan const) ─────────────────────────────
final List<_Rule> _rules = [
  _Rule(
    title: 'Larangan Barter Akun',
    desc:  'Akun tidak boleh ditukar dengan barang, jasa, atau akun lain dalam bentuk apa pun.',
    icon:  Icons.swap_horiz_rounded,
    color: kComicOrange,
  ),
  _Rule(
    title: 'Larangan Membagikan Akun',
    desc:  'Setiap akun bersifat pribadi dan hanya boleh digunakan oleh pemilik akun yang terdaftar.',
    icon:  Icons.share_rounded,
    color: kComicBlue,
  ),
  _Rule(
    title: 'Larangan Menjual Akun',
    desc:  'Member TIDAK diperbolehkan menjual akun. Penjualan hanya boleh dilakukan oleh role yang diizinkan secara resmi.',
    icon:  Icons.sell_rounded,
    color: kComicRed,
  ),
  _Rule(
    title: 'Larangan Jual Durasi Ilegal',
    desc:  'Dilarang menjual akses harian, mingguan, trial, atau sejenisnya di luar ketentuan yang telah ditetapkan.',
    icon:  Icons.timer_off_rounded,
    color: kComicBlue,
  ),
  _Rule(
    title: 'Larangan Banting Harga',
    desc:  'Dilarang merusak atau menurunkan harga yang telah ditentukan di bawah ketentuan X-ONXY.',
    icon:  Icons.trending_down_rounded,
    color: kComicGreen,
  ),
];

class _Rule {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  const _Rule({required this.title, required this.desc,
      required this.icon, required this.color});
}

// ─── Fallback Data ────────────────────────────────────────────────────────────
const _fallbackServerInfo = {
  'name': 'X-ONXY Server',
  'version': '1.0',
  'status': 'online',
};

// ─── Page ─────────────────────────────────────────────────────────────────────
class InfoPage extends StatefulWidget {
  final String sessionKey;
  const InfoPage({super.key, required this.sessionKey});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> with TickerProviderStateMixin {
  Map<String, dynamic> serverInfo = _fallbackServerInfo;
  bool isLoading = false;

  bool   _apiOnline   = false;
  int    _pingMs      = 0;
  String _pingStatus  = 'Checking...';
  Timer? _pingTimer;

  late AnimationController _bgCtrl;
  late AnimationController _entranceCtrl;
  late AnimationController _pingDotCtrl;
  late AnimationController _sanctionCtrl;
  late AnimationController _pulseCtrl;

  late Animation<double> _entrance;
  late Animation<double> _pingDot;
  late Animation<double> _sanctionGlow;
  late Animation<double> _pulseAnim;

  int? _expandedRule;

  @override
  void initState() {
    super.initState();

    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 18))
      ..repeat();

    _entranceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _entrance = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutCubic);

    _pingDotCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _pingDot = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _pingDotCtrl, curve: Curves.easeInOut));

    _sanctionCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _sanctionGlow = Tween<double>(begin: 0.2, end: 0.6)
        .animate(CurvedAnimation(parent: _sanctionCtrl, curve: Curves.easeInOut));

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _fetchServerInfo();
    _startPingLoop();

    _entranceCtrl.forward();
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _bgCtrl.dispose();
    _entranceCtrl.dispose();
    _pingDotCtrl.dispose();
    _sanctionCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchServerInfo() async {
    try {
      final res = await http.get(Uri.parse(
          '$baseUrl/getServerInfo?key=${widget.sessionKey}')).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200 && mounted) {
        setState(() { serverInfo = jsonDecode(res.body); });
      }
    } catch (_) {
      // Tetap pakai fallback
    }
  }

  void _startPingLoop() {
    _checkPing();
    _pingTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkPing());
  }

  Future<void> _checkPing() async {
    final start = DateTime.now();
    try {
      final res = await http.get(Uri.parse(
              '$baseUrl/ping?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 3));
      final ms = DateTime.now().difference(start).inMilliseconds;
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _apiOnline  = true;
          _pingMs     = ms;
          _pingStatus = '${ms}ms';
        });
      } else {
        throw Exception();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _apiOnline = false;
          _pingMs = 0;
          _pingStatus = 'Offline';
        });
      }
    }
  }

  Color get _pingColor {
    if (!_apiOnline) return kComicRed;
    if (_pingMs < 200) return kComicGreen;
    if (_pingMs < 500) return kComicOrange;
    return kComicOrange;
  }

  String get _pingLabel {
    if (!_apiOnline) return 'OFFLINE';
    if (_pingMs < 200) return 'EXCELLENT';
    if (_pingMs < 500) return 'GOOD';
    return 'SLOW';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: NebulaPageBody(child: Stack(
        children: [
          Positioned.fill(child: _AnimatedBg(controller: _bgCtrl)),
          SafeArea(
            child: FadeTransition(
              opacity: _entrance,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
                children: [
                  _buildHeroHeader(),
                  const SizedBox(height: 20),
                  _buildStatusCardModern(),
                  const SizedBox(height: 24),
                  _buildModernSectionHeader(),
                  const SizedBox(height: 16),
                  ..._rules.asMap().entries.map((e) =>
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ModernRuleCard(
                        rule: e.value,
                        number: e.key + 1,
                        isExpanded: _expandedRule == e.key,
                        onTap: () => setState(() {
                          _expandedRule = _expandedRule == e.key ? null : e.key;
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildSanctionCardModern(),
                  const SizedBox(height: 24),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      )),
    );
  }

  // ─── Hero Header ──────────────────────────────────────────────────────────
  Widget _buildHeroHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Text(
            'Peraturan &\nInformasi',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.2,
              letterSpacing: -0.5,
              fontFamily: 'Astral',
              shadows: [
                Shadow(color: kComicRed, blurRadius: 0, offset: const Offset(2, 2)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Patuhi aturan untuk kenyamanan bersama',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
            ),
          ),
        ],
      ),
    );
  }

  // ─── Status Card ──────────────────────────────────────────────────────────
  Widget _buildStatusCardModern() {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, __) => Container(
        padding: const EdgeInsets.all(16),
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: kBorderThick,
          shadowOffset: kShadowLg,
          radius: kRadiusXl,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: comicBox(
                    bg: _apiOnline ? kComicGreen : kComicRed,
                    borderWidth: kBorderMd,
                    shadowOffset: kShadowSm,
                    radius: kRadiusMd,
                  ),
                  child: Icon(
                    _apiOnline ? Icons.check_circle_rounded : Icons.error_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('API SERVER',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              fontFamily: 'Astral')),
                      const SizedBox(height: 4),
                      Text(_apiOnline ? 'Online' : 'Offline',
                          style: TextStyle(
                              color: _apiOnline ? kComicGreen : kComicRed,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral')),
                    ],
                  ),
                ),
                Container(
                  width: 60, height: 60,
                  decoration: comicCircle(
                    bg: kComicCream2,
                    borderWidth: kBorderThick,
                    shadowOffset: kShadowSm,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 44, height: 44,
                        child: CircularProgressIndicator(
                          value: _apiOnline ? (_pingMs / 500).clamp(0.0, 1.0) : 0,
                          strokeWidth: 3.5,
                          backgroundColor: kComicCream,
                          color: _pingColor,
                        ),
                      ),
                      Text(_apiOnline ? '$_pingMs' : '0',
                          style: TextStyle(
                              color: _pingColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral')),
                    ],
                  ),
                ),
              ],
            ),
            if (!_apiOnline) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: comicBox(
                  bg: kComicRed,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                  radius: kRadiusMd,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Koneksi ke server terputus',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral')),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Section Header ───────────────────────────────────────────────────────
  Widget _buildModernSectionHeader() {
    return Row(
      children: [
        Container(
          width: 6, height: 32,
          decoration: comicBox(
            bg: kComicRed,
            borderWidth: 2,
            shadowOffset: 2,
            radius: 3,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PERATURAN',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    fontFamily: 'Astral')),
            Text('Tap untuk melihat detail',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral')),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: comicBox(
            bg: kComicYellow,
            borderWidth: kBorderThin,
            shadowOffset: 2,
            radius: kRadiusSm,
          ),
          child: Text('${_rules.length} ATURAN',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Astral')),
        ),
      ],
    );
  }

  // ─── Sanction Card ────────────────────────────────────────────────────────
  Widget _buildSanctionCardModern() {
    return AnimatedBuilder(
      animation: _sanctionCtrl,
      builder: (_, __) => Container(
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: kBorderHeavy,
          shadowOffset: kShadowLg,
          radius: kRadiusXl,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(kRadiusXl - kBorderHeavy),
          child: Stack(
            children: [
              Positioned(
                right: -20, top: -20,
                child: Icon(Icons.gavel_rounded,
                    size: 100, color: kComicRed.withOpacity(0.1)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: comicBox(
                            bg: kComicRed,
                            borderWidth: kBorderMd,
                            shadowOffset: kShadowSm,
                            radius: kRadiusMd,
                          ),
                          child: const Icon(Icons.warning_rounded,
                              color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('SANKSI TEGAS',
                              style: TextStyle(
                                  color: kComicRed,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                  fontFamily: 'Astral')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: comicBox(
                        bg: kComicRed,
                        borderWidth: kBorderMd,
                        shadowOffset: kShadowSm,
                        radius: kRadiusMd,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.block_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Akun akan DIHAPUS secara permanen',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Astral'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _sanctionChip(Icons.account_balance_wallet_rounded, 'Tanpa refund'),
                        _sanctionChip(Icons.sync_disabled_rounded, 'Tanpa kompensasi'),
                        _sanctionChip(Icons.person_off_rounded, 'Permanent ban'),
                      ],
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

  Widget _sanctionChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: comicBox(
        bg: kComicCream2,
        borderWidth: kBorderThin,
        shadowOffset: 2,
        radius: kRadiusPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kComicRed, size: 12),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Astral')),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: kBorderThick,
          shadowOffset: kShadowMd,
          radius: kRadiusLg,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_moon_rounded, color: kComicBlue, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Dengan menggunakan aplikasi ini, pengguna dianggap telah '
                'menyetujui seluruh peraturan yang berlaku.',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    height: 1.5,
                    fontFamily: 'Astral'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          height: 3, width: 30,
          decoration: comicBox(
            bg: kComicRed,
            borderWidth: 0,
            shadowOffset: 0,
            radius: 2,
          ),
        ),
        const SizedBox(width: 10),
        Text('X-ONXY',
            style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                fontFamily: 'Astral')),
        const SizedBox(width: 10),
        Container(
          height: 3, width: 30,
          decoration: comicBox(
            bg: kComicRed,
            borderWidth: 0,
            shadowOffset: 0,
            radius: 2,
          ),
        ),
      ]),
    ]);
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      centerTitle: true,
      title: const SizedBox.shrink(),
    );
  }
}

// ─── Modern Rule Card (Accordion) — Comic Style ────────────────────────────
class _ModernRuleCard extends StatelessWidget {
  final _Rule rule;
  final int number;
  final bool isExpanded;
  final VoidCallback onTap;

  const _ModernRuleCard({
    required this.rule,
    required this.number,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = rule.color;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: isExpanded ? kBorderHeavy : kBorderThick,
          shadowOffset: isExpanded ? kShadowLg : kShadowMd,
          radius: kRadiusXl,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 38, height: 38,
                    decoration: comicBox(
                      bg: color,
                      borderWidth: kBorderThin,
                      shadowOffset: 2,
                      radius: kRadiusSm,
                    ),
                    child: Center(
                      child: Text('$number',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Astral')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 38, height: 38,
                    decoration: comicBox(
                      bg: kComicCream2,
                      borderWidth: kBorderThin,
                      shadowOffset: 2,
                      radius: kRadiusSm,
                    ),
                    child: Icon(rule.icon, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(rule.title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                        )),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: comicCircle(
                        bg: isExpanded ? color : kComicCream2,
                        borderWidth: 2,
                        shadowOffset: 2,
                      ),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          color: isExpanded || AppThemeHelper.isDarkComicTheme ? Colors.white : kComicBlack,
                          size: 18),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: comicBox(
                    bg: kComicCream2,
                    borderWidth: kBorderMd,
                    shadowOffset: kShadowSm,
                    radius: kRadiusMd,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 4, height: 34,
                        decoration: comicBox(
                          bg: color,
                          borderWidth: 0,
                          shadowOffset: 0,
                          radius: 2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(rule.desc,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                height: 1.5,
                                fontFamily: 'Astral')),
                      ),
                    ],
                  ),
                ),
              ),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Animated Background ──────────────────────────────────────────────────────
class _AnimatedBg extends StatelessWidget {
  final AnimationController controller;
  const _AnimatedBg({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) =>
          CustomPaint(painter: _BgPainter(controller.value)),
    );
  }
}

class _BgPainter extends CustomPainter {
  final double t;
  _BgPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = kComicBlack.withOpacity(0.08)
      ..strokeWidth = 0.6;
    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        kComicRed.withOpacity(0.05 + math.sin(t * math.pi * 2) * 0.02),
        Colors.transparent,
      ], radius: 0.9).createShader(Rect.fromCircle(
          center: Offset(size.width / 2, size.height * 0.15),
          radius: size.width * 0.7));
    canvas.drawCircle(
        Offset(size.width / 2, size.height * 0.15), size.width * 0.7, glow);
  }

  @override
  bool shouldRepaint(_BgPainter old) => old.t != t;
}