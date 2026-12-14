import 'dart:async';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/theme/app_theme.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api_config.dart';
import '../../core/config/sender_global_policy.dart';

// ─── PHONE MASKING HELPER ─────────────────────────────────────────────────────
/// Masking untuk tampilan nomor global (bukan pengganti proteksi API).
/// Menggunakan panjang tetap agar jumlah digit tengah tidak ikut terungkap.
String maskPhoneNumber(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length <= 5) return '***';
  return '${digits.substring(0, 3)}xxxxxx${digits.substring(digits.length - 2)}';
}

// ─── ROLE HELPER ──────────────────────────────────────────────────────────────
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

Color roleColor(String role) {
  switch (role.toLowerCase()) {
    case 'developer': return _C.blueLight;
    case 'moderator': return _C.blueLight;
    case 'admin_atas': return _C.blueLight;
    case 'high_admin': return _C.blueLight;
    case 'staff': return _C.blueLight;
    case 'founder':   return _C.blueLight;
    case 'kingz':     return _C.blueLight;
    case 'high owner':return _C.blueLight;
    case 'owner':     return _C.blueLight;
    case 'tk':        return _C.blueLight;
    case 'admin':     return _C.blueLight;
    case 'reseller':  return _C.blueLight;
    case 'vip':       return _C.blueLight;
    case 'member':    return _C.blueLight;
    default:          return _C.blueLight;
  }
}

IconData roleIcon(String role) {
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

String roleDisplayName(String role) {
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

// ─── GALAXY SENDER DESIGN SYSTEM ───────────────────────────────────────────
// The sender UI palette is intentionally local to this page. It does not
// overwrite the app-wide theme chosen from the normal Theme settings screen.
class _SenderPalette {
  final String id, name, subtitle;
  final Color bg, primary, secondary, glow, surface, card, border;
  const _SenderPalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.bg,
    required this.primary,
    required this.secondary,
    required this.glow,
    required this.surface,
    required this.card,
    required this.border,
  });
}

class _C {
  static const palettes = <_SenderPalette>[
    _SenderPalette(
      id: 'galaxy', name: 'Galaxy Violet', subtitle: 'Biru kosmik · ungu neon',
      bg: Color(0xFF05091F), primary: Color(0xFF487BFF),
      secondary: Color(0xFF9A55FF), glow: Color(0xFF4BDBFF),
      surface: Color(0xFF121C3D), card: Color(0xE6121B3C),
      border: Color(0xFF465D9F),
    ),
    _SenderPalette(
      id: 'nebula', name: 'Blue Nebula', subtitle: 'Biru malam · cyan',
      bg: Color(0xFF031326), primary: Color(0xFF068BEF),
      secondary: Color(0xFF2251C8), glow: Color(0xFF42E6FA),
      surface: Color(0xFF10283D), card: Color(0xE60C213A),
      border: Color(0xFF356B93),
    ),
    _SenderPalette(
      id: 'aurora', name: 'Aurora Orbit', subtitle: 'Toska · emerald',
      bg: Color(0xFF031B1D), primary: Color(0xFF009FAD),
      secondary: Color(0xFF1CB781), glow: Color(0xFF7EFCD0),
      surface: Color(0xFF0E3234), card: Color(0xE60B2A30),
      border: Color(0xFF398781),
    ),
    _SenderPalette(
      id: 'supernova', name: 'Pink Supernova', subtitle: 'Magenta · violet',
      bg: Color(0xFF19091E), primary: Color(0xFFE54CA4),
      secondary: Color(0xFF7556E9), glow: Color(0xFFFF9AE9),
      surface: Color(0xFF301C3B), card: Color(0xE6271737),
      border: Color(0xFF9B558F),
    ),
  ];

  static int selected = 0;
  static _SenderPalette get palette => palettes[selected];
  static Color get bg => palette.bg;
  static Color get surface => palette.surface;
  static Color get card => palette.card;
  static Color get border => palette.border.withOpacity(0.72);
  static Color get borderLit => palette.glow;
  static Color get blue => palette.primary;
  static Color get blueMid => palette.primary;
  static Color get blueLight => palette.glow;
  static Color get blueFrost => palette.secondary;
  static const Color green = Color(0xFF35D69E);
  static const Color greenDim = Color(0xFF1AB77E);
  static const Color red = Color(0xFFFF728D);
  static const Color amber = Color(0xFFFFC66B);
  static Color text = AppThemeController.current.text;
  static Color textSub = AppThemeController.current.text;
  static Color textDim = AppThemeController.current.muted;

  static LinearGradient get btnGrad => LinearGradient(
    colors: [palette.primary, palette.secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient globalGrad = LinearGradient(
    colors: [Color(0xFFF3A44E), Color(0xFFFFC66B)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient btnRedGrad = LinearGradient(
    colors: [Color(0xFFDD426C), Color(0xFFFF718E)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
}

// ─── Page ─────────────────────────────────────────────────────────────────────
class BugSenderPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const BugSenderPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<BugSenderPage> createState() => _BugSenderPageState();
}

class _BugSenderPageState extends State<BugSenderPage>
    with TickerProviderStateMixin {
  
  // ✅ FIX: Pisahkan private & global
  List<dynamic> privateSenderList = [];
  List<dynamic> globalSenderList = [];
  Map<String, dynamic> freeGlobalOverview = const {};
  String? freeGlobalOverviewError;
  List<dynamic> senderList = [];  // combined untuk backward compat
  
  bool isLoading = false;
  bool isRefreshing = false;
  String? errorMessage;

  // ✅ FIX: Tab controller untuk Private/Global
  String _currentTab = 'private';  // 'private' atau 'global'
  
  // ✅ FIX: Auto-refresh timer
  Timer? _refreshTimer;
  bool _fetchInProgress = false;

  // FIX: Auto-delete offline sender setelah 5 detik

  // Animasi
  late AnimationController _bgOrbitCtrl;
  late AnimationController _headerCtrl;
  late AnimationController _fabPulseCtrl;
  late AnimationController _listCtrl;

  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;
  late Animation<double> _fabScale;
  late Animation<double> _fabGlow;

  @override
  void initState() {
    super.initState();

    _bgOrbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _headerFade  = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOutCubic));

    _fabPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _fabScale = Tween<double>(begin: 1.0, end: 1.08)
        .animate(CurvedAnimation(parent: _fabPulseCtrl, curve: Curves.easeInOut));
    _fabGlow  = Tween<double>(begin: 0.3, end: 0.7)
        .animate(CurvedAnimation(parent: _fabPulseCtrl, curve: Curves.easeInOut));

    _listCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );

    _headerCtrl.forward();
    _loadSenderPalette();
    _fetchSenders();

    // Poll the API every 5 seconds while this page is mounted (no overlapping requests).
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && !isLoading && !_fetchInProgress) {
        _fetchSenders(silent: true);
      }
    });

    // Jangan hapus kredensial saat koneksi putus sementara.
    // Pengguna dapat memilih tombol Hapus pada kartu sender masing-masing.
  }

  @override
  void dispose() {
    _bgOrbitCtrl.dispose();
    _headerCtrl.dispose();
    _fabPulseCtrl.dispose();
    _listCtrl.dispose();
    _refreshTimer?.cancel();  // ✅ FIX
    super.dispose();
  }

  Future<void> _loadSenderPalette() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('xonxy_sender_palette') ?? 'galaxy';
      final i = _C.palettes.indexWhere((palette) => palette.id == id);
      if (mounted && i >= 0) setState(() => _C.selected = i);
    } catch (e) {
      debugPrint('Sender palette load skipped: $e');
    }
  }

  Future<void> _chooseSenderPalette(int index) async {
    if (index < 0 || index >= _C.palettes.length) return;
    setState(() => _C.selected = index);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('xonxy_sender_palette', _C.palettes[index].id);
    } catch (e) {
      debugPrint('Sender palette save skipped: $e');
    }
  }

  void _showPaletteSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: _C.border),
            boxShadow: [BoxShadow(color: _C.blue.withOpacity(.2), blurRadius: 34)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(
                height: 4, width: 42,
                decoration: BoxDecoration(color: _C.textDim.withOpacity(.6), borderRadius: BorderRadius.circular(10)),
              )),
              const SizedBox(height: 24),
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: _C.blue.withOpacity(.18), borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.palette_outlined, color: _C.blueLight),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Tema Angkasa', style: TextStyle(color: _C.text, fontFamily: 'Astral', fontSize: 19, fontWeight: FontWeight.w800)),
                  Text('Pilih suasana favoritmu', style: TextStyle(color: _C.textSub, fontFamily: 'Astral', fontSize: 12)),
                ]),
              ]),
              const SizedBox(height: 20),
              ...List.generate(_C.palettes.length, (i) {
                final theme = _C.palettes[i];
                final active = i == _C.selected;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _chooseSenderPalette(i);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: active ? theme.primary.withOpacity(.14) : Colors.white.withOpacity(.035),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: active ? theme.glow.withOpacity(.75) : _C.border.withOpacity(.4)),
                        ),
                        child: Row(children: [
                          Container(
                            width: 48, height: 48,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [theme.bg, theme.primary, theme.secondary], begin: Alignment.topLeft, end: Alignment.bottomRight),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: theme.glow.withOpacity(.7)),
                            ),
                            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 23),
                          ),
                          const SizedBox(width: 14),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(theme.name, style: TextStyle(color: _C.text, fontFamily: 'Astral', fontSize: 14, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(theme.subtitle, style: TextStyle(color: _C.textSub, fontFamily: 'Astral', fontSize: 11)),
                          ])),
                          Icon(active ? Icons.check_circle_rounded : Icons.circle_outlined,
                            color: active ? theme.glow : _C.textDim, size: 22),
                        ]),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              Center(child: Text('Pilihan disimpan otomatis untuk halaman ini',
                style: TextStyle(color: _C.textDim, fontFamily: 'Astral', fontSize: 11))),
            ],
          ),
        ),
      ),
    );
  }

  // ─── API ────────────────────────────────────────────────────────────────────
  Future<void> _fetchSenders({bool silent = false}) async {
    if (_fetchInProgress) return;
    _fetchInProgress = true;
    if (!silent) {
      setState(() { 
        isLoading = true; 
        errorMessage = null; 
      });
    }
    
    try {
      // ─── FETCH PRIVATE SENDERS ───────────────────────────────
      final privateUrl = "$baseUrl/mySender?key=${widget.sessionKey}";
      debugPrint("[BUG SENDER] Memuat daftar private");
      
      final privateRes = await http.get(
        Uri.parse(privateUrl),
        headers: {'Content-Type': 'application/json', 'Cache-Control': 'no-cache'},
      ).timeout(const Duration(seconds: 7));
      
      List<dynamic> privateConns = [];
      
      if (privateRes.statusCode != 200) {
        throw StateError('HTTP ${privateRes.statusCode} saat membaca status sender');
      }
      if (privateRes.statusCode == 200) {
        final data = jsonDecode(privateRes.body);
        if (data is! Map || data['valid'] != true) {
          throw StateError('Data status sender tidak valid');
        }
        
        if (data["connections"] != null) {
          if (data["connections"] is Map) {
            final connMap = data["connections"] as Map;
            if (connMap["private"] != null) {
              privateConns = connMap["private"] as List<dynamic>;
            }
          } else if (data["connections"] is List) {
            privateConns = data["connections"] as List<dynamic>;
          }
        } else if (data["senderList"] != null) {
          privateConns = data["senderList"] as List<dynamic>;
        } else if (data["data"] != null) {
          privateConns = data["data"] as List<dynamic>;
        }
      }

      // ─── FETCH GLOBAL SENDERS ────────────────────────────────
      // Role FREE & MEMBER: tidak ada akses global sama sekali.
      // Semua role lain yang canViewGlobalSender = true: ambil daftar global.
      List<dynamic> globalConns = [];
      if (canViewGlobalSender) {
      final globalUrl = "$baseUrl/getPublicSenders?key=${widget.sessionKey}";
      debugPrint("[BUG SENDER] Memuat daftar global");
      
      final globalRes = await http.get(
        Uri.parse(globalUrl),
        headers: {'Content-Type': 'application/json', 'Cache-Control': 'no-cache'},
      ).timeout(const Duration(seconds: 4));
      
      if (globalRes.statusCode == 200) {
        final data = jsonDecode(globalRes.body);
        
        if (data['valid'] == true && data['senders'] != null) {
          final senders = List<dynamic>.from(data['senders']);
          
          // ✅ FIX: Server /getPublicSenders mengembalikan:
          //   { session, isActive: true/false, status: 'online'/'offline' }
          globalConns = senders.map((s) {
            // Field nama sesi — server pakai key 'session'
            final session = s['session']?.toString() 
                         ?? s['number']?.toString() 
                         ?? s['sessionName']?.toString() 
                         ?? s['id']?.toString()
                         ?? '';
            
            // Only show green when both current server fields agree.
            final isActive = s['isActive'] == true &&
                (s['status'] ?? '').toString().toLowerCase() == 'online';

            debugPrint("[GLOBAL SENDER] status=${s['status']}, active=$isActive");

            return {
              'sessionName': session,
              'number'     : session,
              'id'         : session,
              'status'     : isActive ? 'connected'
                  : (s['status'] == 'connecting' ? 'connecting' : 'disconnected'),
              'isActive'   : isActive,
              'isPublic'   : true,
              'type'       : 'global',
              'offlineMinutes': s['offlineMinutes'],
              'offlineSince'  : s['offlineSince'],
            };
          }).where((s) => s['sessionName'].toString().isNotEmpty).toList();
        }
      }

      } // canViewGlobalSender

      // A sender is ACTIVE only if the API confirms both isActive and online.
      // Offline, connecting and missing statuses must not be forced to green.
      privateConns = privateConns.whereType<Map>().map((c) {
        final map = Map<String, dynamic>.from(c);
        final status = (map['status'] ?? '').toString().toLowerCase();
        final online = map['isActive'] == true &&
            (status == 'online' || status == 'connected');
        map['type'] = 'private';
        map['status'] = online ? 'connected'
            : status == 'connecting' ? 'connecting' : 'disconnected';
        map['isActive'] = online;
        return map;
      }).toList();

      print("📡 [BUG SENDER] Private: ${privateConns.length}, Global: ${globalConns.length}");

      if (mounted) {
        setState(() {
          privateSenderList = privateConns;
          globalSenderList = globalConns;
          senderList = [...privateConns, ...globalConns];
          errorMessage = null;
        });
        _listCtrl.forward(from: 0);
      }
      
    } catch (e) {
      debugPrint("[BUG SENDER] Gagal mengambil daftar sender");
      if (mounted) {
        // Server unavailable: invalidate previously green indicators.
        setState(() {
          privateSenderList = privateSenderList.map((item) {
            final m = Map<String, dynamic>.from(item as Map);
            m['isActive'] = false;
            m['status'] = 'unknown';
            return m;
          }).toList();
          globalSenderList = globalSenderList.map((item) {
            final m = Map<String, dynamic>.from(item as Map);
            m['isActive'] = false;
            m['status'] = 'unknown';
            return m;
          }).toList();
          senderList = [...privateSenderList, ...globalSenderList];
          if (!silent && senderList.isEmpty) {
            errorMessage = "Tidak dapat memuat daftar sender. Periksa koneksi atau server.";
          }
        });
      }
    } finally {
      _fetchInProgress = false;
      if (mounted) {
        setState(() { 
          isLoading = false; 
          isRefreshing = false; 
        });
      }
    }
  }

  Future<void> _refreshSenders() async {
    setState(() => isRefreshing = true);
    await _fetchSenders();
  }

  // ─── CEK IZIN AKSES ──────────────────────────────────────────────────────
  // ─── ROLE CAPABILITY GETTERS ─────────────────────────────────────────────
  // Role FREE: hanya sender Private. Tab Global tersembunyi sepenuhnya.
  // Role MEMBER: hanya sender Private (kuota global = 0 di backend).
  // Semua role lain: bisa pakai sender Private DAN Global.
  bool get isFreeRole => widget.role.trim().toLowerCase() == 'free';
  bool get isMemberRole => widget.role.trim().toLowerCase() == 'member';

  // Free: tidak bisa lihat/akses global sama sekali
  // Member: tidak bisa akses global (kuota 0 di backend)
  // Semua lain: bisa lihat & pakai global
  bool get canViewGlobalSender => !isFreeRole && !isMemberRole && canUseSenderGlobal(widget.role);

  // Tidak ada free global overview lagi - free tidak punya akses global apapun
  bool get isFreeGlobalOverview => false;

  // Developer & Staff: bisa pilih PRIVATE atau GLOBAL bebas
  bool get canManageGlobalSender {
    final role = widget.role.toLowerCase();
    return ['developer', 'staff'].contains(role);
  }

  // VIP: bisa tambah sender GLOBAL langsung (selain private murni)
  bool get isVip {
    return widget.role.toLowerCase() == 'vip';
  }

  // Role yang tambah sender masuk ke global pool:
  // high_admin, admin_atas, moderator, founder, kingz, high owner, owner, tk, admin, reseller
  bool get canAddSenderAsGlobal {
    final role = widget.role.toLowerCase();
    return ['high_admin', 'admin_atas', 'moderator', 'founder', 'kingz', 'high owner', 'owner', 'tk', 'admin', 'reseller'].contains(role);
  }

  // Semua role bisa tambah sender (termasuk vip, tapi free hanya private)
  bool get canAddAnySender => true;

  // FIX: Semua role boleh hapus sender private milik sendiri.
  // Hanya developer/staff/admin ke atas yang boleh hapus sender global.
  bool get canDeleteSender => true;

  bool get canDeleteGlobalSender {
    // Sinkron dengan daftar role pengelola global di API.
    final role = widget.role.trim().toLowerCase().replaceAll(RegExp(r'[_-]+'), ' ');
    return ['developer', 'founder', 'kingz', 'high owner', 'owner', 'tk']
        .contains(role);
  }

  Future<void> _addSender(String number, {String type = 'private'}) async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse("$baseUrl/getPairing?key=${widget.sessionKey}&number=$number&type=$type")
      ).timeout(const Duration(seconds: 30));
      
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["valid"] == true) {
          _showPairingCodeDialog(number, data['pairingCode'] ?? data['code'] ?? '000000');
        } else {
          _toast(data['message'] ?? "Gagal generate kode", error: true);
        }
      } else {
        _toast("Server error: ${res.statusCode}", error: true);
      }
    } catch (e) {
      _toast("Connection failed: ${e.toString()}", error: true);
    } finally {
      setState(() => isLoading = false);
      _fetchSenders();
    }
  }

  Future<void> _deleteSender(String senderId, {String type = 'private'}) async {
    // Sender global hanya boleh dihapus oleh role dengan izin manage global.
    if (type == 'global' && !canDeleteGlobalSender) {
      _toast('Role ${roleDisplayName(widget.role)} tidak punya izin hapus Sender Global!', error: true);
      return;
    }

    setState(() => isLoading = true);
    try {
      final uri = Uri.parse("$baseUrl/deleteSender").replace(queryParameters: {
        'key': widget.sessionKey,
        'id': senderId,
        'type': type,
      });
      final res = await http.delete(uri).timeout(const Duration(seconds: 15));
      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) { /* Backend lama bisa mengembalikan HTML 404. */ }

      if (res.statusCode == 200 && data['valid'] == true) {
        _toast('Sender ${type == 'global' ? maskPhoneNumber(senderId) : senderId} berhasil dihapus');
        await _fetchSenders();
      } else if (res.statusCode == 404) {
        _toast(data['message']?.toString() ??
            'Endpoint Hapus belum tersedia atau sender sudah hilang. Update API lalu refresh.', error: true);
        await _fetchSenders();
      } else {
        _toast(data['message']?.toString() ??
            'Gagal menghapus sender (HTTP ${res.statusCode})', error: true);
      }
    } catch (e) {
      _toast('Gagal terhubung ke API: $e', error: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _reconnectSender(String senderId, {String type = 'private'}) async {
    setState(() => isLoading = true);
    try {
      // Coba endpoint reconnect/restart sender
      final uri = Uri.parse("$baseUrl/reconnectSender").replace(queryParameters: {
        'key': widget.sessionKey,
        'session': senderId,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}

      if (res.statusCode == 200 && data['valid'] == true) {
        _toast('Sender ${maskPhoneNumber(senderId)} sedang direkoneksi...');
        await Future.delayed(const Duration(seconds: 2));
        await _fetchSenders();
      } else if (res.statusCode == 410 || res.statusCode == 404) {
        _toast(data['message']?.toString() ??
            'Sesi WhatsApp tidak tersedia. Tambahkan ulang sender melalui pairing.', error: true);
        await _fetchSenders();
      } else {
        _toast(data['message']?.toString() ?? 'Gagal reconnect sender (HTTP ${res.statusCode})', error: true);
      }
    } catch (e) {
      _toast('Gagal terhubung ke API: $e', error: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
      _fetchSenders();
    }
  }

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontFamily: 'Astral'))),
      ]),
      backgroundColor: error ? _C.red : _C.greenDim,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 3),
    ));
  }

  // ─── Dialogs ────────────────────────────────────────────────────────────────
  void _showAddSenderDialog() {
    final phoneCtrl = TextEditingController();
    // developer & staff: bisa pilih PRIVATE atau GLOBAL bebas
    // vip: bisa pilih PRIVATE (tetap private, tidak masuk global) atau GLOBAL langsung
    // role lain selain Member: PRIVATE diarahkan juga ke global pool; Member tetap PRIVATE
    final isDeveloperOrStaff = canManageGlobalSender;
    String selectedType = 'private';

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: FadeTransition(opacity: anim, child: child),
      ),
      pageBuilder: (ctx, _, __) => StatefulBuilder(
        builder: (ctx2, setStateDialog) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: _DialogShell(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  _DialogIcon(icon: Icons.add_link_rounded, color: _C.blueMid),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tambah Sender',
                          style: TextStyle(color: _C.text, fontSize: 17,
                              fontWeight: FontWeight.w700, fontFamily: 'Astral')),
                      Text('Pilih tipe & nomor WhatsApp',
                          style: TextStyle(color: _C.textSub, fontSize: 12, fontFamily: 'Astral')),
                    ],
                  ),
                ]),
                const SizedBox(height: 20),
                // ─── Pilihan tipe sender berdasarkan role ───────────────────
                // Developer & Staff: bebas pilih PRIVATE atau GLOBAL
                // VIP: bisa pilih PRIVATE (murni) atau GLOBAL langsung
                // Role lain selain Member: PRIVATE → global pool; Member tetap PRIVATE
                if (isDeveloperOrStaff || isVip) ...[
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _C.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _C.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setStateDialog(() => selectedType = 'private'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: selectedType == 'private'
                                    ? _C.blueMid.withOpacity(0.2)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: selectedType == 'private'
                                    ? Border.all(color: _C.blueMid.withOpacity(0.5))
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.person_rounded,
                                    color: selectedType == 'private'
                                        ? _C.blueMid : _C.textDim,
                                    size: 16),
                                  const SizedBox(width: 6),
                                  Text('PRIVATE',
                                    style: TextStyle(
                                      color: selectedType == 'private'
                                          ? _C.blueMid : _C.textDim,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Astral',
                                    )),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setStateDialog(() => selectedType = 'global'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: selectedType == 'global'
                                    ? _C.amber.withOpacity(0.2)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: selectedType == 'global'
                                    ? Border.all(color: _C.amber.withOpacity(0.5))
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.public_rounded,
                                    color: selectedType == 'global'
                                        ? _C.amber : _C.textSub,
                                    size: 16),
                                  const SizedBox(width: 6),
                                  Text('GLOBAL',
                                    style: TextStyle(
                                      color: selectedType == 'global'
                                          ? _C.amber : _C.textSub,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Astral',
                                    )),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Info khusus VIP: jelaskan perbedaan private vs global
                  if (isVip) ...[
                    const SizedBox(height: 8),
                    StatefulBuilder(
                      builder: (_, __) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _C.blueMid.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _C.blueMid.withOpacity(0.25)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: _C.blueMid, size: 14),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                selectedType == 'private'
                                    ? 'PRIVATE: Sender hanya milikmu, tidak masuk pool global'
                                    : 'GLOBAL: Sender masuk pool bersama & nomor disembunyikan',
                                style: TextStyle(
                                  color: _C.blueMid,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Astral',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ] else ...[
                  // Info dual untuk role lainnya, sedangkan Member hanya PRIVATE
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: _C.amber.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.amber.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.public_rounded, color: _C.amber, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            (isFreeRole || isMemberRole)
                                ? 'Role ${roleDisplayName(widget.role)} hanya dapat menggunakan Sender PRIVATE. Akses Global dinonaktifkan.'
                                : 'Sender masuk di tab Private (milikmu) & Global (pool bersama)',
                            style: TextStyle(
                              color: _C.amber,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Astral',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _InputField(
                  controller: phoneCtrl,
                  label: 'Nomor Telepon',
                  hint: '628xxx',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: _OutlineBtn(
                    label: 'Batal',
                    onTap: () => Navigator.pop(ctx),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _GradBtn(
                    label: 'Generate',
                    icon: Icons.link_rounded,
                    onTap: () {
                      final num = phoneCtrl.text.trim();
                      if (num.isEmpty) {
                        _toast('Masukkan nomor telepon', error: true);
                        return;
                      }
                      Navigator.pop(ctx);
                      // developer/staff: bebas pilih private atau global
                      // VIP: bebas pilih private (murni) atau global
                      // Role FREE & MEMBER: selalu private
                      // Role lain (non-free, non-member): dual (masuk private & global pool)
                      final actualType = (isFreeRole || isMemberRole)
                          ? 'private'
                          : ((isDeveloperOrStaff || isVip)
                              ? selectedType
                              : 'dual');
                      _addSender(num, type: actualType);
                    },
                  )),
                ]),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _C.bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _C.border),
                  ),
                  child: Row(
                    children: [
                      Icon(roleIcon(widget.role), color: roleColor(widget.role), size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Role: ${roleDisplayName(widget.role)}',
                        style: TextStyle(
                          color: roleColor(widget.role),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Astral',
                        ),
                      ),
                      const Spacer(),
                      if (isDeveloperOrStaff)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _C.green.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Can Add Global',
                            style: TextStyle(
                              color: _C.green,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Astral',
                            ),
                          ),
                        )
                      else if (isVip)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _C.blueLight.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'VIP Private/Global',
                            style: TextStyle(
                              color: _C.blueLight,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Astral',
                            ),
                          ),
                        )
                      else if (canAddSenderAsGlobal)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _C.amber.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Private + Global',
                            style: TextStyle(
                              color: _C.amber,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Astral',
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
      ),
    );
  }

  void _showPairingCodeDialog(String number, String code) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 400),
      transitionBuilder: (_, anim, __, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: anim, child: child),
      ),
      pageBuilder: (ctx, _, __) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: _PairingDialog(
          number: number,
          code: code,
          onClose: () {
            Navigator.pop(ctx);
            _fetchSenders();
          },
        ),
      ),
    );
  }

  Future<void> _showDeleteConfirm(Map<String, dynamic> sender) async {
    final isGlobalSender = sender['type'] == 'global' || sender['isPublic'] == true;
    if (isGlobalSender && !canDeleteGlobalSender) {
      _toast('Role ${roleDisplayName(widget.role)} tidak punya izin hapus Sender Global!', error: true);
      return;
    }

    final senderName = (sender['sessionName'] ?? sender['number'] ?? sender['id'] ?? 'Unknown').toString();
    // Nomor global tidak boleh muncul mentah di dialog konfirmasi.
    final isGlobal = sender['type'] == 'global';
    final displayName = (isGlobal || sender['isPublic'] == true)
        ? maskPhoneNumber(senderName) : senderName;

    final confirmed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 280),
      transitionBuilder: (_, anim, __, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: anim, child: child),
      ),
      pageBuilder: (ctx, _, __) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: _DialogShell(
          accentColor: _C.red,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DialogIcon(icon: Icons.delete_forever_rounded, color: _C.red),
              const SizedBox(height: 16),
              Text('Hapus Sender?',
                  style: TextStyle(color: _C.text, fontSize: 18,
                      fontWeight: FontWeight.w700, fontFamily: 'Astral')),
              const SizedBox(height: 10),
              Text(
                "Sender '$displayName' ${isGlobal ? '(GLOBAL)' : '(PRIVATE)'} akan dihapus permanen.",
                textAlign: TextAlign.center,
                style: TextStyle(color: _C.textSub, fontSize: 13, height: 1.5, fontFamily: 'Astral'),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: _OutlineBtn(
                  label: 'Batal',
                  onTap: () => Navigator.pop(ctx, false),
                )),
                const SizedBox(width: 12),
                Expanded(child: _GradBtn(
                  label: 'Hapus',
                  icon: Icons.delete_outline_rounded,
                  gradient: _C.btnRedGrad,
                  onTap: () => Navigator.pop(ctx, true),
                )),
              ]),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      final id = (sender['id'] ?? senderName).toString();
      await _deleteSender(id, type: isGlobal ? 'global' : 'private');
    }
  }

  // ─── Widgets ─────────────────────────────────────────────────────────────────
  Widget _buildSenderCard(Map<String, dynamic> sender, int index) {
    final rawName = (sender['sessionName'] ?? sender['number'] ?? sender['id'] ?? 'WhatsApp Sender').toString();
    final isGlobalSender = sender['type'] == 'global' || sender['isPublic'] == true;
    // Masking nomor untuk sender global: 628xxxxxx87
    final name = isGlobalSender ? maskPhoneNumber(rawName) : rawName;
    // ✅ FIX: Cek status dari server, bukan selalu true
    // Status sudah dinormalisasi di _fetchSenders menjadi 'connected'/'disconnected'
    final isConn = sender['status'] == 'connected' && sender['isActive'] == true;
    final isConnecting = sender['status'] == 'connecting';
    final isUnknown = sender['status'] == 'unknown';
    final isGlobal = sender['type'] == 'global' || sender['isPublic'] == true;

    final senderId = (sender['id'] ?? sender['sessionName'] ?? sender['number'] ?? '').toString();
    final senderType = isGlobal ? 'global' : 'private';

    final offlineMins = sender['offlineMinutes'] is int 
        ? sender['offlineMinutes'] as int 
        : null;

    // FIX: semua role bisa hapus private sender milik sendiri;
    // global sender hanya untuk role dengan izin manage global.
    final canDeleteThis = isGlobal ? canDeleteGlobalSender : true;

    return _StaggerItem(
      index: index,
      child: _SenderCard(
        name: name,
        isConnected: isConn,
        isConnecting: isConnecting,
        isUnknown: isUnknown,
        isGlobal: isGlobal,
        role: widget.role,
        canDelete: canDeleteThis,
        onRefresh: _refreshSenders,
        onDelete: () => _showDeleteConfirm(sender),
        onReconnect: (isConn || isConnecting || isUnknown) ? null
            : () => _reconnectSender(senderId, type: senderType),
        offlineMinutes: offlineMins,
      ),
    );
  }

  Widget _buildEmptyState() {
    return _EmptyState(
      onAdd: _showAddSenderDialog,
      role: widget.role,
      isGlobalTab: _currentTab == 'global',
    );
  }

  Widget _buildErrorState() {
    return _ErrorState(
      message: errorMessage ?? 'Unknown error',
      onRetry: _fetchSenders,
    );
  }

  Widget _buildLoading() {
    return const Center(child: _DotsLoader());
  }

  // ✅ FIX: Tab selector Private vs Global
  Widget _buildTabSelector() {
    final privateCount = privateSenderList.length;
    final globalCount = globalSenderList.length;
    
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.border.withOpacity(.8)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.22), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          // ─── TAB PRIVATE ───────────────────
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _currentTab = 'private'),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: _currentTab == 'private' ? _C.btnGrad : null,
                  color: _currentTab == 'private' ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: _currentTab == 'private'
                      ? [
                          BoxShadow(
                            color: _C.blueMid.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_rounded,
                      color: _currentTab == 'private' ? Colors.white : _C.textSub,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Private ($privateCount)',
                      style: TextStyle(
                        color: _currentTab == 'private' ? Colors.white : _C.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Astral',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // ─── TAB GLOBAL ────────────────────
          Expanded(
            child: GestureDetector(
              onTap: () {
                 if (!canViewGlobalSender) {
                   _toast(senderGlobalPolicyMessage(widget.role), error: true);
                   return;
                 }
                 setState(() => _currentTab = 'global');
               },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: _currentTab == 'global' ? _C.globalGrad : null,
                  color: _currentTab == 'global' ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: _currentTab == 'global'
                      ? [
                          BoxShadow(
                            color: _C.amber.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.public_rounded,
                      color: _currentTab == 'global' ? Colors.white : _C.textSub,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      canViewGlobalSender ? 'Global ($globalCount)' : 'Global (Terkunci)',
                      style: TextStyle(
                        color: _currentTab == 'global' ? Colors.white : _C.textSub,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Astral',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeGlobalOverview() {
    final total = (freeGlobalOverview['total'] as num?)?.toInt() ?? 0;
    final online = (freeGlobalOverview['online'] as num?)?.toInt() ?? 0;
    final offline = (freeGlobalOverview['offline'] as num?)?.toInt() ?? 0;
    Widget stat(String title, int value, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(.4)),
        ),
        child: Column(children: [
          Text('$value', style: TextStyle(color: color, fontSize: 25, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(title, style: TextStyle(color: _C.textSub, fontSize: 11)),
        ]),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.public_rounded, color: _C.amber, size: 46),
        const SizedBox(height: 14),
        Text('Status Sender Global',
          style: TextStyle(color: _C.text, fontWeight: FontWeight.bold, fontSize: 19)),
        const SizedBox(height: 8),
        Text('Role Free hanya dapat memantau status agregat. Tidak ada akses ke nomor atau pengiriman melalui sender global.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _C.textSub, fontSize: 12, height: 1.5)),
        const SizedBox(height: 20),
        if (freeGlobalOverviewError != null)
          Text(freeGlobalOverviewError!,
            style: TextStyle(color: _C.red, fontSize: 12), textAlign: TextAlign.center)
        else Row(children: [
          stat('Total', total, _C.blueLight),
          const SizedBox(width: 8),
          stat('Online', online, _C.green),
          const SizedBox(width: 8),
          stat('Offline', offline, _C.red),
        ]),
        const SizedBox(height: 22),
        _OutlineBtn(label: 'Refresh status', onTap: _refreshSenders),
      ]),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _C.bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
      backgroundColor: const Color(0xD9141A27),
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: NebulaPageBody(child: Stack(
        children: [
          Positioned.fill(child: _AnimatedBg(controller: _bgOrbitCtrl)),
          SafeArea(
            child: _buildBody(),
          ),
          if (isLoading && senderList.isNotEmpty)
            Positioned(
              top: kToolbarHeight + MediaQuery.of(context).padding.top + 12,
              left: 0, right: 0,
              child: const Center(child: _ThinProgress()),
            ),
        ],
      )),
      floatingActionButton: _buildFAB(),
    ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: _AppBarBtn(
        icon: Icons.arrow_back_ios_new_rounded,
        onTap: () => Navigator.pop(context),
      ),
      title: FadeTransition(
        opacity: _headerFade,
        child: SlideTransition(
          position: _headerSlide,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bug Sender',
                  style: TextStyle(
                    color: _C.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    fontFamily: 'Astral',
                  )),
              Text('${senderList.length} sender • ${roleDisplayName(widget.role)}',
                  style: TextStyle(color: _C.textSub, fontSize: 11, fontFamily: 'Astral')),
            ],
          ),
        ),
      ),
      actions: [
        _AppBarBtn(
          icon: Icons.palette_outlined,
          onTap: _showPaletteSheet,
        ),
        const SizedBox(width: 6),
        _AppBarBtn(
          icon: Icons.refresh_rounded,
          onTap: isLoading ? null : _refreshSenders,
          spinning: isRefreshing,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildBody() {
    if (isLoading && senderList.isEmpty) return _buildLoading();
    if (errorMessage != null && senderList.isEmpty) return _buildErrorState();
    
    // ✅ FIX: Ambil list sesuai tab
    final currentList = _currentTab == 'private' ? privateSenderList : globalSenderList;

    return RefreshIndicator(
      color: _C.blueMid,
      backgroundColor: _C.card,
      onRefresh: _refreshSenders,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // ─── TAB SELECTOR ────────────────────────
          SliverToBoxAdapter(
            child: _buildTabSelector(),
          ),
          
          if (isFreeGlobalOverview)
            SliverFillRemaining(hasScrollBody: false, child: _buildFreeGlobalOverview())
          else ...[
          // ─── STAT STRIP ──────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _StatStrip(
                total: currentList.length,
                role: widget.role,
                isGlobal: _currentTab == 'global',
              ),
            ),
          ),
          
          // ─── LIST SENDER ─────────────────────────
          if (currentList.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildSenderCard(
                      Map<String, dynamic>.from(currentList[i]), i),
                  childCount: currentList.length,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFAB() {
    if (isFreeGlobalOverview) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _fabPulseCtrl,
      builder: (_, child) => Transform.scale(
        scale: _fabScale.value,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: _C.btnGrad,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _C.blueMid.withOpacity(_fabGlow.value),
                blurRadius: 22,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              splashColor: Colors.white24,
              onTap: _showAddSenderDialog,
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SENDER CARD — Updated dengan badge PRIVATE/GLOBAL
// ═══════════════════════════════════════════════════════════════════════════
class _SenderCard extends StatefulWidget {
  final String name;
  final bool isConnected;
  final bool isConnecting;
  final bool isUnknown;
  final bool isGlobal;
  final String role;
  final bool canDelete;
  final VoidCallback onRefresh;
  final VoidCallback onDelete;
  final VoidCallback? onReconnect;
  final int? offlineMinutes; // ✅ info berapa menit offline dari server

  const _SenderCard({
    required this.name,
    required this.isConnected,
    required this.isConnecting,
    required this.isUnknown,
    required this.isGlobal,
    required this.role,
    required this.canDelete,
    required this.onRefresh,
    required this.onDelete,
    this.onReconnect,
    this.offlineMinutes,
  });

  @override
  State<_SenderCard> createState() => _SenderCardState();
}

class _SenderCardState extends State<_SenderCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _dot;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _dot = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Warna border beda untuk global
    final borderColor = widget.isGlobal ? _C.amber : _C.border;
    final topGradient = widget.isGlobal 
        ? const [Colors.transparent, _C.amber, Colors.transparent]
        : [Colors.transparent, _C.blueMid, Colors.transparent];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_C.card, _C.surface.withOpacity(.91)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor.withOpacity(.55)),
        boxShadow: [
          BoxShadow(
            color: (widget.isGlobal ? _C.amber : _C.blue).withOpacity(0.07),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            Container(
              height: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: topGradient),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: (widget.isGlobal ? _C.amber : _C.blue).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: borderColor),
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Icon(
                                widget.isGlobal ? Icons.public_rounded : FontAwesomeIcons.whatsapp,
                                color: widget.isGlobal ? _C.amber : _C.blueLight,
                                size: 24,
                              ),
                            ),
                            Positioned(
                              right: 5, bottom: 5,
                              child: AnimatedBuilder(
                                animation: _dot,
                                builder: (_, __) => Container(
                                  width: 10, height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: widget.isConnected
                                        ? _C.green.withOpacity(_dot.value)
                                        : _C.red,
                                    boxShadow: widget.isConnected
                                        ? [BoxShadow(
                                            color: _C.green.withOpacity(
                                                _dot.value * 0.6),
                                            blurRadius: 6,
                                          )]
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(widget.name,
                                      style: TextStyle(
                                          color: _C.text,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'Astral')),
                                ),
                                // ✅ FIX: Badge tipe sender
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: widget.isGlobal
                                        ? _C.amber.withOpacity(0.15)
                                        : _C.blueMid.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: widget.isGlobal
                                          ? _C.amber.withOpacity(0.4)
                                          : _C.blueMid.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Text(
                                    widget.isGlobal ? 'GLOBAL' : 'PRIVATE',
                                    style: TextStyle(
                                      color: widget.isGlobal ? _C.amber : _C.blueMid,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      fontFamily: 'Astral',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(children: [
                              AnimatedBuilder(
                                animation: _dot,
                                builder: (_, __) => Container(
                                  width: 6, height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: widget.isConnected
                                        ? _C.green.withOpacity(_dot.value)
                                        : _C.red,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.isConnected
                                    ? 'Connected'
                                    : widget.isConnecting
                                        ? 'Connecting...'
                                        : widget.isUnknown
                                            ? 'Status tidak diketahui'
                                            : widget.offlineMinutes != null
                                                ? 'Offline ${widget.offlineMinutes}m'
                                                : 'Disconnected',
                                style: TextStyle(
                                  color: widget.isConnected ? _C.green
                                      : widget.isConnecting ? _C.amber
                                      : widget.isUnknown ? _C.textSub : _C.red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'Astral',
                                ),
                              ),
                            ]),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: widget.isConnected ? _C.green.withOpacity(0.1)
                              : widget.isConnecting ? _C.amber.withOpacity(0.1)
                              : widget.isUnknown ? _C.textSub.withOpacity(0.1)
                              : _C.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: widget.isConnected ? _C.green.withOpacity(0.3)
                                : widget.isConnecting ? _C.amber.withOpacity(0.3)
                                : widget.isUnknown ? _C.textSub.withOpacity(0.3)
                                : _C.red.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          widget.isConnected ? 'ACTIVE'
                              : widget.isConnecting ? 'CONNECTING'
                              : widget.isUnknown ? 'UNKNOWN' : 'OFFLINE',
                          style: TextStyle(
                            color: widget.isConnected ? _C.green
                                : widget.isConnecting ? _C.amber
                                : widget.isUnknown ? _C.textSub : _C.red,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 1,
                    color: borderColor.withOpacity(0.5),
                  ),
                  const SizedBox(height: 14),
                  // FIX: Susun tombol berdasarkan status.
                  // Hapus SELALU muncul jika canDelete, terlepas dari status koneksi.
                  Row(children: [
                    if (!widget.isConnected && !widget.isConnecting && widget.onReconnect != null) ...[
                      // Status OFFLINE: Reconnect + Hapus
                      Expanded(
                        child: _CardBtn(
                          label: 'Reconnect',
                          icon: Icons.power_settings_new_rounded,
                          isReconnect: true,
                          onTap: widget.onReconnect!,
                        ),
                      ),
                    ] else ...[
                      // Status CONNECTED atau CONNECTING: Refresh saja
                      Expanded(
                        child: _CardBtn(
                          label: 'Refresh',
                          icon: Icons.refresh_rounded,
                          onTap: widget.onRefresh,
                        ),
                      ),
                    ],
                    if (widget.canDelete) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CardBtn(
                          label: 'Hapus',
                          icon: Icons.delete_outline_rounded,
                          isDestructive: true,
                          onTap: widget.onDelete,
                        ),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Card Button ──────────────────────────────────────────────────────────────
class _CardBtn extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool isDestructive;
  final bool isReconnect; // ✅ FIX: amber style untuk reconnect
  final VoidCallback onTap;

  const _CardBtn({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
    this.isReconnect = false,
  });

  @override
  State<_CardBtn> createState() => _CardBtnState();
}

class _CardBtnState extends State<_CardBtn> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isDestructive 
        ? _C.red 
        : widget.isReconnect 
            ? _C.amber 
            : _C.blueLight;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        height: 42,
        decoration: BoxDecoration(
          color: _pressed ? color.withOpacity(0.15) : color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _pressed ? color.withOpacity(0.5) : color.withOpacity(0.2),
          ),
        ),
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 130),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(widget.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Astral',
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Pairing Code Dialog ──────────────────────────────────────────────────────
class _PairingDialog extends StatefulWidget {
  final String number;
  final String code;
  final VoidCallback onClose;

  const _PairingDialog({
    required this.number,
    required this.code,
    required this.onClose,
  });

  @override
  State<_PairingDialog> createState() => _PairingDialogState();
}

class _PairingDialogState extends State<_PairingDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowCtrl;
  late Animation<double> _glow;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glow = Tween<double>(begin: 0.3, end: 0.9)
        .animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _DialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _glow,
            builder: (_, __) => Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _C.blue.withOpacity(0.12),
                boxShadow: [
                  BoxShadow(
                    color: _C.blueMid.withOpacity(_glow.value * 0.4),
                    blurRadius: 30,
                    spreadRadius: 0,
                  ),
                ],
                border: Border.all(
                    color: _C.blueMid.withOpacity(_glow.value * 0.5)),
              ),
              child: Icon(Icons.phonelink_lock_rounded,
                  color: _C.blueLight, size: 28),
            ),
          ),
          const SizedBox(height: 16),
          Text('Kode Pairing',
              style: TextStyle(
                  color: _C.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Astral')),
          const SizedBox(height: 6),
          Text('Nomor: ${widget.number}',
              style: TextStyle(color: _C.textSub, fontSize: 13, fontFamily: 'Astral')),
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: _glow,
            builder: (_, __) => Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 24),
              decoration: BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _C.blueMid.withOpacity(_glow.value * 0.6),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _C.blueMid.withOpacity(_glow.value * 0.25),
                    blurRadius: 20,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Text(
                widget.code,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _C.blueMid.withOpacity(0.9 + _glow.value * 0.1),
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 10,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _CopyBtn(
            code: widget.code,
            onCopied: () => setState(() => _copied = true),
            copied: _copied,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _C.blue.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _C.border),
            ),
            child: Row(children: [
              Icon(Icons.info_outline_rounded, color: _C.textSub, size: 15),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Buka WhatsApp → Linked Devices → Link a device → Enter code',
                  style: TextStyle(color: _C.textSub, fontSize: 11, height: 1.4, fontFamily: 'Astral'),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          _GradBtn(
            label: 'Selesai & Refresh',
            icon: Icons.check_rounded,
            fullWidth: true,
            onTap: widget.onClose,
          ),
        ],
      ),
    );
  }
}

// ─── Copy Button ──────────────────────────────────────────────────────────────
class _CopyBtn extends StatelessWidget {
  final String code;
  final VoidCallback onCopied;
  final bool copied;

  const _CopyBtn({
    required this.code,
    required this.onCopied,
    required this.copied,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: _PressableInk(
        onTap: copied ? null : () async {
          await Clipboard.setData(ClipboardData(text: code));
          onCopied();
        },
        borderRadius: 12,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: copied ? _C.green.withOpacity(0.12) : _C.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: copied ? _C.green.withOpacity(0.4) : _C.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  copied ? Icons.check_rounded : Icons.copy_rounded,
                  key: ValueKey(copied),
                  color: copied ? _C.green : _C.textSub,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  copied ? 'Disalin!' : 'Salin Kode',
                  key: ValueKey(copied),
                  style: TextStyle(
                    color: copied ? _C.green : _C.textSub,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    fontFamily: 'Astral',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Stat Strip ──────────────────────────────────────────────────────────────
class _StatStrip extends StatelessWidget {
  final int total;
  final String role;
  final bool isGlobal;

  const _StatStrip({
    required this.total,
    required this.role,
    this.isGlobal = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isGlobal ? _C.amber : _C.blueLight;
    final icon = isGlobal ? Icons.public_rounded : Icons.wifi_tethering_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.card, _C.surface.withOpacity(.88)],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: (isGlobal ? _C.amber : _C.borderLit).withOpacity(.5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.16), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withOpacity(.13),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(.5)),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 11),
          Text('$total sender ${isGlobal ? "global" : "private"}',
              style: TextStyle(
                  color: _C.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Astral')),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _C.blue.withOpacity(0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.blueLight.withOpacity(0.38)),
            ),
            child: Row(
              children: [
                Icon(roleIcon(role), color: _C.blueLight, size: 10),
                const SizedBox(width: 4),
                Text(
                  roleDisplayName(role).toUpperCase(),
                  style: TextStyle(
                    color: _C.blueLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    fontFamily: 'Astral',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stagger Item ────────────────────────────────────────────────────────────
class _StaggerItem extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggerItem({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + (index * 70).clamp(0, 500)),
      curve: Curves.easeOutCubic,
      builder: (_, v, ch) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 20 * (1 - v)), child: ch),
      ),
      child: child,
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────
class _EmptyState extends StatefulWidget {
  final VoidCallback onAdd;
  final String role;
  final bool isGlobalTab;  // ✅ NEW

  const _EmptyState({
    required this.onAdd, 
    required this.role,
    this.isGlobalTab = false,
  });

  @override
  State<_EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<_EmptyState>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _float;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _float = Tween<double>(begin: -5, end: 5)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final isGlobal = widget.isGlobalTab;
    final accent = isGlobal ? _C.amber : _C.blueLight;
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxHeight < 480;
      return Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, compact ? 8 : 18, 20, 92),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _float,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, _float.value), child: child),
                    child: _OrbitSenderArt(isGlobal: isGlobal, compact: compact),
                  ),
                  SizedBox(height: compact ? 14 : 24),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accent.withOpacity(.37)),
                      color: accent.withOpacity(.08),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.auto_awesome_rounded, color: accent, size: 12),
                      const SizedBox(width: 5),
                      Text(isGlobal ? 'GLOBAL CONNECTION' : 'PRIVATE CONNECTION',
                        style: TextStyle(color: accent, fontSize: 9,
                          letterSpacing: 2.0, fontWeight: FontWeight.w800,
                          fontFamily: 'Astral')),
                    ]),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    isGlobal ? 'Belum Ada Global Sender' : 'Belum Ada Sender',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _C.text, fontSize: compact ? 21 : 25,
                      fontWeight: FontWeight.w800, letterSpacing: -0.6,
                      fontFamily: 'Astral',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isGlobal
                        ? 'Belum ada koneksi global aktif.\nTambahkan sender untuk mulai terhubung.'
                        : 'Tambahkan WhatsApp sender pertamamu\nuntuk mulai mengirim pesan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _C.textSub, fontSize: 13.5,
                      height: 1.6, fontFamily: 'Astral',
                    ),
                  ),
                  SizedBox(height: compact ? 20 : 28),
                  Container(
                    width: 242,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: isGlobal ? _C.globalGrad : _C.btnGrad,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(
                        color: (isGlobal ? _C.amber : _C.blue).withOpacity(.42),
                        blurRadius: 23, offset: const Offset(0, 8),
                      )],
                      border: Border.all(color: Colors.white.withOpacity(.25)),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: widget.onAdd,
                        borderRadius: BorderRadius.circular(18),
                        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.add_rounded, color: Colors.white, size: 24),
                          SizedBox(width: 9),
                          Text('Tambah Sender', style: TextStyle(
                            color: Colors.white, fontSize: 15,
                            fontWeight: FontWeight.w800, fontFamily: 'Astral')),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _OrbitSenderArt extends StatelessWidget {
  final bool isGlobal;
  final bool compact;
  const _OrbitSenderArt({required this.isGlobal, required this.compact});

  @override
  Widget build(BuildContext context) {
    final accent = isGlobal ? _C.amber : _C.blueLight;
    final extent = compact ? 148.0 : 194.0;
    return SizedBox(
      width: extent + 44, height: extent + 25,
      child: CustomPaint(
        painter: _OrbitPainter(accent),
        child: Center(child: Container(
          width: extent * .76, height: extent * .76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-.35, -.4), radius: 1.1,
              colors: [accent.withOpacity(.28), _C.blue.withOpacity(.28), _C.bg],
              stops: const [0, .62, 1],
            ),
            border: Border.all(color: accent.withOpacity(.78), width: 1.4),
            boxShadow: [
              BoxShadow(color: accent.withOpacity(.28), blurRadius: 38, spreadRadius: 8),
              BoxShadow(color: _C.blue.withOpacity(.2), blurRadius: 18),
            ],
          ),
          child: Center(child: Icon(
            isGlobal ? Icons.public_rounded : FontAwesomeIcons.whatsapp,
            color: accent, size: extent * .3,
          )),
        )),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  final Color color;
  _OrbitPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = Rect.fromCenter(center: center, width: size.width * .94, height: size.height * .34);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.27);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawOval(outer, Paint()
      ..color = color.withOpacity(.63)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke);
    canvas.drawOval(outer.inflate(8), Paint()
      ..color = color.withOpacity(.13)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke);
    canvas.restore();
    // Small orbiting satellites and a softly illuminated pedestal.
    final r = size.width * .41;
    for (var i = 0; i < 3; i++) {
      final a = (i * 2.15) + .55;
      final c = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r * .34);
      canvas.drawCircle(c, i == 0 ? 5 : 2.4, Paint()..color = color.withOpacity(.7));
    }
    final floor = Offset(center.dx, size.height * .91);
    canvas.drawOval(Rect.fromCenter(center: floor, width: size.width * .8, height: 14), Paint()
      ..shader = RadialGradient(colors: [color.withOpacity(.43), Colors.transparent])
        .createShader(Rect.fromCircle(center: floor, radius: size.width * .4)));
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.color != color;
}

// ─── Error State ──────────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: _C.red.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(color: _C.red.withOpacity(0.3)),
              ),
              child: const Icon(Icons.wifi_off_rounded, color: _C.red, size: 30),
            ),
            const SizedBox(height: 24),
            Text('Koneksi Gagal',
                style: TextStyle(
                    color: _C.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Astral')),
            const SizedBox(height: 10),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: _C.textSub, fontSize: 13, height: 1.5, fontFamily: 'Astral')),
            const SizedBox(height: 32),
            _GradBtn(
              label: 'Coba Lagi',
              icon: Icons.refresh_rounded,
              onTap: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Reusable primitives ─────────────────────────────────────────────────────
class _DialogShell extends StatelessWidget {
  final Widget child;
  final Color? accentColor;

  const _DialogShell({required this.child, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? _C.blueMid;
    return Container(
      constraints: const BoxConstraints(maxWidth: 380),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 50,
            spreadRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: child,
    );
  }
}

class _DialogIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _DialogIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46, height: 46,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _GradBtn extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final LinearGradient? gradient;
  final bool fullWidth;

  const _GradBtn({
    required this.label,
    required this.onTap,
    this.icon,
    this.gradient,
    this.fullWidth = false,
  });

  @override
  State<_GradBtn> createState() => _GradBtnState();
}

class _GradBtnState extends State<_GradBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) { setState(() => _down = false); widget.onTap(); },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 46,
          width: widget.fullWidth ? double.infinity : null,
          padding: widget.fullWidth ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            gradient: widget.gradient ?? _C.btnGrad,
            borderRadius: BorderRadius.circular(13),
            boxShadow: _down ? [] : [
              BoxShadow(
                color: _C.blueMid.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: Colors.white, size: 17),
                const SizedBox(width: 8),
              ],
              Text(widget.label,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    letterSpacing: 0.3,
                    fontFamily: 'Astral',
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineBtn extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineBtn({required this.label, required this.onTap});

  @override
  State<_OutlineBtn> createState() => _OutlineBtnState();
}

class _OutlineBtnState extends State<_OutlineBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) { setState(() => _down = false); widget.onTap(); },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 46,
        decoration: BoxDecoration(
          color: _down ? _C.border.withOpacity(0.5) : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _down ? _C.textDim : _C.border),
        ),
        child: Center(
          child: Text(widget.label,
              style: TextStyle(
                  color: _C.textSub,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  fontFamily: 'Astral')),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final TextInputType keyboardType;

  const _InputField({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(
          color: _C.text, fontSize: 14, fontWeight: FontWeight.w500, fontFamily: 'Astral'),
      cursorColor: _C.blueMid,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: _C.textSub, fontSize: 13, fontFamily: 'Astral'),
        hintStyle: TextStyle(color: _C.textDim, fontFamily: 'Astral'),
        floatingLabelStyle:
            TextStyle(color: _C.blueMid, fontSize: 12, fontFamily: 'Astral'),
        prefixIcon: Icon(icon, color: _C.textSub, size: 18),
        filled: true,
        fillColor: _C.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _C.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _C.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _C.blueMid, width: 1.5)),
      ),
    );
  }
}

class _AppBarBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool spinning;

  const _AppBarBtn({required this.icon, this.onTap, this.spinning = false});

  @override
  State<_AppBarBtn> createState() => _AppBarBtnState();
}

class _AppBarBtnState extends State<_AppBarBtn>
    with SingleTickerProviderStateMixin {
  bool _down = false;
  late AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void didUpdateWidget(_AppBarBtn old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !old.spinning) {
      _spinCtrl.repeat();
    } else if (!widget.spinning) {
      _spinCtrl.stop();
      _spinCtrl.reset();
    }
  }

  @override
  void dispose() { _spinCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) { setState(() => _down = false); widget.onTap?.call(); },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 40, height: 40,
        margin: const EdgeInsets.only(top: 4, bottom: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _down ? [_C.blue.withOpacity(.5), _C.surface] : [_C.surface, _C.card],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.borderLit.withOpacity(.45)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.12), blurRadius: 8)],
        ),
        child: AnimatedBuilder(
          animation: _spinCtrl,
          builder: (_, child) => Transform.rotate(
            angle: _spinCtrl.value * math.pi * 2,
            child: child,
          ),
          child: Icon(widget.icon,
              color: widget.onTap == null ? _C.textDim : _C.textSub,
              size: 18),
        ),
      ),
    );
  }
}

class _DotsLoader extends StatefulWidget {
  const _DotsLoader();

  @override
  State<_DotsLoader> createState() => _DotsLoaderState();
}

class _DotsLoaderState extends State<_DotsLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final t = ((_c.value - i / 3) % 1.0).clamp(0.0, 1.0);
          final scale = math.sin(t * math.pi);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Transform.scale(
              scale: 0.4 + scale * 0.6,
              child: Container(
                width: 9, height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _C.blueMid.withOpacity(0.4 + scale * 0.6),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ThinProgress extends StatelessWidget {
  const _ThinProgress();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      height: 2,
      child: LinearProgressIndicator(
        backgroundColor: _C.border,
        color: _C.blueMid,
        borderRadius: BorderRadius.all(Radius.circular(2)),
      ),
    );
  }
}

class _PressableInk extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;

  const _PressableInk({
    required this.child,
    this.onTap,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        splashColor: _C.blue.withOpacity(0.15),
        child: child,
      ),
    );
  }
}

// ─── Animated lightweight cosmic background ─────────────────────────────────
// CustomPaint avoids full-screen bitmap assets. Deterministic star positions
// keep animation subtle and prevent random repaint flickering.
class _AnimatedBg extends StatelessWidget {
  final AnimationController controller;
  const _AnimatedBg({required this.controller});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: AnimatedBuilder(
      animation: controller,
      builder: (_, __) => CustomPaint(
        painter: _BgPainter(controller.value, _C.palette),
      ),
    ));
  }
}

class _BgPainter extends CustomPainter {
  final double t;
  final _SenderPalette palette;
  _BgPainter(this.t, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [palette.bg, Color.lerp(palette.bg, palette.secondary, .14)!, palette.bg],
      stops: const [0, .62, 1],
    ).createShader(rect));

    void nebula(Offset origin, double radius, Color tint, double opacity) {
      final disk = Rect.fromCircle(center: origin, radius: radius);
      canvas.drawCircle(origin, radius, Paint()..shader = RadialGradient(
        colors: [tint.withOpacity(opacity), tint.withOpacity(opacity * .27), Colors.transparent],
        stops: const [0, .4, 1],
      ).createShader(disk));
    }

    nebula(Offset(size.width * 1.05, size.height * .38), size.width * .75, palette.secondary, .28);
    nebula(Offset(-size.width * .08, size.height * .70), size.width * .70, palette.primary, .19);
    nebula(Offset(size.width * .6, size.height * .97), size.width * .72, palette.glow, .11);

    final rand = math.Random(462);
    for (var i = 0; i < 85; i++) {
      final p = Offset(rand.nextDouble() * size.width, rand.nextDouble() * size.height);
      final radius = .45 + rand.nextDouble() * 1.0;
      final shimmer = .55 + .35 * math.sin((t * math.pi * 2) + i * 2.2);
      canvas.drawCircle(p, radius, Paint()..color = Colors.white.withOpacity((.16 + shimmer * .45).clamp(0.0, 1.0).toDouble()));
      if (i % 19 == 0) {
        final glintPaint = Paint()..color = palette.glow.withOpacity(.22 + .12 * shimmer)..strokeWidth = .65;
        canvas.drawLine(p.translate(-4, 0), p.translate(4, 0), glintPaint);
        canvas.drawLine(p.translate(0, -4), p.translate(0, 4), glintPaint);
      }
    }

    // A planet on the lower edge: subtle enough not to compete with actions.
    final planetCenter = Offset(size.width * .02, size.height * 1.07);
    final planetRadius = size.width * .6;
    canvas.drawCircle(planetCenter, planetRadius, Paint()..shader = RadialGradient(
      center: const Alignment(-.52, -.6), radius: 1.14,
      colors: [palette.secondary.withOpacity(.40), palette.bg.withOpacity(.83), palette.bg],
      stops: const [0, .6, 1],
    ).createShader(Rect.fromCircle(center: planetCenter, radius: planetRadius)));
    canvas.drawCircle(planetCenter, planetRadius, Paint()
      ..color = palette.glow.withOpacity(.18)..strokeWidth = 1.1..style = PaintingStyle.stroke);

    // A faint orbit near the top third gives depth without an opaque grid.
    final center = Offset(size.width * .7, size.height * .32);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.35);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: size.width * .9, height: 100), Paint()
      ..color = palette.glow.withOpacity(.065)..strokeWidth = 1.2..style = PaintingStyle.stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BgPainter old) => old.t != t || old.palette.id != palette.id;
}
