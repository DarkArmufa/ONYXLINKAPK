import 'dart:async';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/widgets/theme_backdrop.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../api_config.dart';
import '../../core/config/sender_global_policy.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/banner_video_card.dart';
import 'package:flutter_animate/flutter_animate.dart';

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
  'free'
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

Color _roleColor(String role) {
  switch (role.toLowerCase()) {
    case 'developer':
      return kComicRed;
    case 'moderator':
      return kComicRed;
    case 'admin_atas':
      return kComicRed;
    case 'high_admin':
      return kComicRed;
    case 'mafia':
      return kComicRed;
    case 'staff':
      return kComicRed;
    case 'founder':
      return kComicRed;
    case 'kingz':
      return kComicRed;
    case 'high owner':
      return kComicRed;
    case 'owner':
      return kComicRed;
    case 'tk':
      return kComicRed;
    case 'admin':
      return kComicRed;
    case 'reseller':
      return kComicRed;
    case 'vip':
      return kComicRed;
    case 'member':
      return kComicRed;
    default:
      return kComicRed;
  }
}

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

/// Masking hanya untuk tampilan: 3 digit awal + 6 x + 2 digit akhir.
String _maskPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length <= 5) return '***';
  return '${digits.substring(0, 3)}xxxxxx${digits.substring(digits.length - 2)}';
}

// Hak akses tampilan mengikuti config.js di API.
// Member (kuota 0) tidak boleh memilih Sender Global; validasi utama tetap di server.
bool _canAccessGlobalSender(String role) => canUseSenderGlobal(role);

// ─── FILTER BUG PER MODE ──────────────────────────────────────────
const List<String> _numberOnlyBugs = [
  'click',
  'blankui',
  'force_close',
  'crashXdelay',
  'lockno',
];

const List<String> _groupOnlyBugs = [
  'delay_grup',
  'ban_group',
  'lock_group',
];

// ─── HOME PAGE ────────────────────────────────────────────────────────────
class HomePage extends StatefulWidget {
  final String username;
  final String password;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugNumber;
  final List<Map<String, dynamic>> listBugGroup;
  final String role;
  final String expiredDate;

  const HomePage({
    super.key,
    required this.username,
    required this.password,
    required this.sessionKey,
    required this.listBug,
    List<Map<String, dynamic>>? listBugNumber,
    List<Map<String, dynamic>>? listBugGroup,
    required this.role,
    required this.expiredDate,
  })  : listBugNumber = listBugNumber ?? listBug,
        listBugGroup = listBugGroup ?? const [];

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _glowController;
  late AnimationController _resultCtrl;
  late Animation<double> _resultFade;
  late Animation<Offset> _resultSlide;

  final targetController = TextEditingController();
  final PageController _bugPageController =
      PageController(viewportFraction: 0.85);

  String? _selectedBugId;
  bool _isSending = false;
  String? _responseMessage;
  int _currentBugPage = 0;

  String _selectedBugMode = "number";

  List<Map<String, dynamic>> _senderList = [];
  List<String> _globalSenders = [];
  bool _isLoadingSenders = false;
  int _privateSenderCount = 0;
  int _privateSenderRegisteredCount = 0;
  int _globalSenderCount = 0;
  bool _loadingSender = false;
  Timer? _senderTimer;

  String _selectedSender = 'private';
  bool get canAccessGlobalSender => _canAccessGlobalSender(widget.role);

  Map<String, AnimationController> _bugAnimations = {};
  Map<String, double> _bugOffsets = {};

  // Katalog mengikuti respons index.js, bukan daftar ID lokal.
  List<Map<String, dynamic>> get _filteredBugs {
    if (_selectedBugMode == 'group') return widget.listBugGroup;
    return widget.listBugNumber;
  }

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _resultCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _resultFade = CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOut);
    _resultSlide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(
            CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOutCubic));

    _fetchSenderData();

    // UI status checker: fast refresh, without triggering reconnect/sends.
    // The backend is authoritative about whether WhatsApp is online.
    _senderTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _fetchSenderData();
    });

    // ✅ Default bug dari listBugNumber (tab nomor aktif pertama)
    final _initList =
        widget.listBugNumber.isNotEmpty ? widget.listBugNumber : widget.listBug;
    if (_initList.isNotEmpty) {
      _selectedBugId = _initList[0]['bug_id'] as String? ?? '0';
    }

    // Inisialisasi animasi untuk semua bug (gabungan agar tidak error)
    final _allBugs = {
      for (var b in [
        ...widget.listBug,
        ...widget.listBugNumber,
        ...widget.listBugGroup
      ])
        (b['bug_id'] as String? ?? '0'): b,
    }.values.toList();

    for (var bug in _allBugs) {
      final bugId = bug['bug_id'] as String? ?? '0';
      if (_bugAnimations.containsKey(bugId)) continue;
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 500),
      );
      _bugAnimations[bugId] = controller;
      _bugOffsets[bugId] = 0.0;

      controller.addListener(() {
        setState(() {
          _bugOffsets[bugId] = controller.value;
        });
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _glowController.dispose();
    _resultCtrl.dispose();
    targetController.dispose();
    _bugPageController.dispose();
    _senderTimer?.cancel();
    for (var controller in _bugAnimations.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // True only when the API confirms an online session. Saved session files
  // are not evidence of a live WhatsApp connection.
  bool _isSenderOnline(Map<String, dynamic> sender) {
    final status = (sender['status'] ?? sender['connectionStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (status.isNotEmpty) {
      return status == 'online' || status == 'connected';
    }
    return sender['isActive'] == true || sender['connected'] == true;
  }

  void _clearSenderCounts() {
    if (!mounted) return;
    setState(() {
      _senderList = [];
      _privateSenderCount = 0;
      _privateSenderRegisteredCount = 0;
      _globalSenders = [];
      _globalSenderCount = 0;
    });
  }

  Future<void> _fetchSenderData() async {
    if (!mounted || _loadingSender) return;
    setState(() => _loadingSender = true);

    try {
      final url =
          '$baseUrl/mySender?key=${Uri.encodeQueryComponent(widget.sessionKey)}';
      final response = await http.get(
        Uri.parse(url),
        headers: const {
          'Accept': 'application/json',
          'Cache-Control': 'no-cache'
        },
      ).timeout(const Duration(seconds: 7));

      if (response.statusCode != 200) {
        _clearSenderCounts();
        return;
      }
      final data = jsonDecode(response.body);
      if (data is! Map || data['valid'] != true) {
        _clearSenderCounts();
        return;
      }

      final dynamic connections = data['connections'];
      dynamic privateData;
      if (connections is Map) {
        privateData = connections['private'];
      } else if (connections is List) {
        privateData = connections;
      } else {
        privateData = data['senderList'] ?? data['data'];
      }
      final List<Map<String, dynamic>> senders = privateData is List
          ? privateData
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _senderList = senders;
        _privateSenderRegisteredCount = senders.length;
        _privateSenderCount = senders.where(_isSenderOnline).length;
      });
      await _fetchGlobalSenders();
    } catch (_) {
      // Never leave a stale green count when the backend is unreachable.
      _clearSenderCounts();
      debugPrint('[HOME] Sender check failed, displaying offline');
    } finally {
      if (mounted) setState(() => _loadingSender = false);
    }
  }

  Future<void> _fetchGlobalSenders() async {
    if (!canAccessGlobalSender) {
      if (mounted) {
        setState(() {
          _globalSenders = [];
          _globalSenderCount = 0;
          _selectedSender = 'private';
        });
      }
      return;
    }
    try {
      final url = "$baseUrl/getPublicSenders?key=${widget.sessionKey}";

      final res = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        if (data['valid'] == true && data['senders'] != null) {
          final senders = List<dynamic>.from(data['senders']);
          final senderNames = senders
              .where((s) =>
                  s is Map &&
                  s['isActive'] == true &&
                  (s['status'] ?? '').toString().toLowerCase() == 'online')
              .map((s) =>
                  s['session']?.toString() ??
                  s['number']?.toString() ??
                  s['sessionName']?.toString() ??
                  '')
              .where((s) => s.isNotEmpty)
              .map((s) => _maskPhone(s)) // Sembunyikan nomor: 628xxxxxx87
              .toList();

          if (mounted) {
            setState(() {
              _globalSenders = senderNames.cast<String>();
              _globalSenderCount = _globalSenders.length;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _globalSenders = [];
              _globalSenderCount = 0;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _globalSenders = [];
            _globalSenderCount = 0;
          });
        }
      }
    } catch (e) {
      debugPrint('[HOME] Gagal mengambil daftar global');
      if (mounted) {
        setState(() {
          _globalSenders = [];
          _globalSenderCount = 0;
        });
      }
    }
  }

  String? formatPhoneNumber(String input) {
    String cleaned = input.replaceAll(RegExp(r'[^\d+]'), '');
    // Auto-tambah + jika dimulai dengan 62 (format Indonesia tanpa +)
    if (cleaned.startsWith('62')) {
      cleaned = '+$cleaned';
    }
    if (!cleaned.startsWith('+') || cleaned.length < 8) return null;
    return cleaned;
  }

  bool isValidGroupLink(String input) {
    return input.contains('chat.whatsapp.com') && input.contains('https://');
  }

  void _setResponse(String type, String msg) {
    if (!mounted) return;
    setState(() => _responseMessage = '$type|$msg');
    _resultCtrl.forward(from: 0);
  }

  Future<void> _sendBug() async {
    final rawInput = targetController.text.trim();
    final key = widget.sessionKey;

    if (_selectedBugMode == "group") {
      if (!isValidGroupLink(rawInput) && !rawInput.endsWith('@g.us')) {
        _showAlert("❌ Link Group Tidak Valid",
            "Masukkan link grup WhatsApp yang valid.\nContoh: https://chat.whatsapp.com/...");
        return;
      }
    } else {
      if (formatPhoneNumber(rawInput) == null) {
        _showAlert("❌ Nomor Tidak Valid",
            "Gunakan format internasional atau awali dengan 62.\nContoh: +62812xxxxxxxx atau 62812xxxxxxxx");
        return;
      }
    }

    // Gunakan nomor yang sudah diformat (+ prefix otomatis jika 62xxx)
    final formattedNumber = _selectedBugMode == 'number'
        ? (formatPhoneNumber(rawInput) ?? rawInput)
        : rawInput;

    if (_selectedSender == 'global' && !canAccessGlobalSender) {
      _showAlert("❌ Akses Ditolak", senderGlobalPolicyMessage(widget.role));
      return;
    }
    // Kuota konfigurasi sender tidak memberi izin mengirim payload bug.
    if (_selectedSender == 'global' &&
        ['member', 'free'].contains(widget.role.trim().toLowerCase())) {
      _showAlert('Fitur Tidak Tersedia',
          'Pengiriman payload bug melalui Sender Global tidak tersedia.');
      return;
    }

    if (_selectedBugId == null || _selectedBugId!.isEmpty) {
      _showAlert("❌ No Bug Selected", "Pilih 1 bug untuk dikirim.");
      return;
    }

    if (_selectedSender == 'private' && _privateSenderCount == 0) {
      _showAlert("❌ No Private Sender",
          "Tidak ada private sender tersedia.\nTambahkan sender di Menu Bug Sender.");
      return;
    }
    if (_selectedSender == 'global' && _globalSenderCount == 0) {
      _showAlert("❌ No Global Sender", "Tidak ada global sender tersedia.");
      return;
    }

    setState(() {
      _isSending = true;
      _responseMessage = null;
    });
    _resultCtrl.reset();

    try {
      final encodedTarget = Uri.encodeComponent(formattedNumber);

      final String endpoint = _selectedBugMode == "group"
          ? "$baseUrl/sendBugGroup"
          : "$baseUrl/sendBugNumber";

      final url = '$endpoint'
          '?key=$key'
          '&target=$encodedTarget'
          '&bug=${_selectedBugId}'
          '&senderMode=$_selectedSender';

      print(
          '📤 [HOME] Sending to: $endpoint | mode=$_selectedBugMode | target=$formattedNumber');

      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
      final data = jsonDecode(res.body);

      if (data['valid'] == false) {
        _setResponse('error', data['message'] ?? 'Gagal mengirim. Coba lagi.');
      } else if (data['cooldown'] == true) {
        final wait = data['wait'] ?? 0;
        _setResponse('warning', 'Cooldown aktif! Tunggu $wait detik lagi.');
      } else if (data['sended'] == true) {
        final role = data['role'] ?? widget.role;
        final mode = data['mode'] ?? _selectedBugMode;
        final modeLabel = mode == 'group' ? 'GROUP' : 'NOMOR';
        _setResponse('success',
            'Bug [$modeLabel] berhasil dikirim ke $formattedNumber! [${_roleDisplayName(role)}]');
        targetController.clear();
      } else {
        _setResponse('error', data['message'] ?? 'Gagal mengirim. Coba lagi.');
      }
    } on Exception catch (e) {
      if (e.toString().contains('TimeoutException')) {
        _setResponse('error', 'Request timeout. Periksa koneksi internet.');
      } else {
        _setResponse('error', 'Koneksi error: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // Use a normal modal barrier instead of a fullscreen opaque cream Container.
  // The old wrapper washed out the entire homepage behind every alert.
  void _showAlert(String title, String msg) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.72),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF101B35),
        surfaceTintColor: Colors.transparent,
        elevation: 16,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFF5C8EFF), width: 1.5),
        ),
        title: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                color: Color(0xFF92C8FF), size: 23),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title.replaceFirst('❌ ', ''),
                style: TextStyle(
                  color: inkOnCard,
                  fontFamily: 'Astral',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          msg,
          style: const TextStyle(
            color: Color(0xFFD6E4FA),
            fontFamily: 'Astral',
            fontWeight: FontWeight.w600,
            height: 1.5,
            fontSize: 13,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 15),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFF386FEF),
              minimumSize: const Size(94, 43),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // Satu palet dari AppThemeController: komik = merah, krem, garis hitam.
  // Mode Future/Original tetap menggunakan style lembut sebelumnya.
  BoxDecoration _modernBox({
    required Color bg,
    double borderWidth = 1,
    double shadowOffset = 2,
    double radius = 18,
  }) {
    final theme = AppThemeController.current;
    if (AppThemeHelper.isNebulaTheme) {
      return NebulaHoloDecor.panel(color: bg, radius: radius);
    }
    if (theme.isComic) {
      return comicBox(
        bg: bg,
        borderWidth: borderWidth < 2 ? 2.5 : borderWidth,
        shadowOffset: shadowOffset,
        radius: radius,
      );
    }
    final isNeutral = bg == kComicCream || bg == kComicCream2;
    final isAction = bg == kComicBlue;
    final bool onDark = theme.brightness == Brightness.dark;
    final surface = isNeutral
        ? (bg == kComicCream ? theme.card : theme.surface)
        : (isAction
            ? (onDark
                ? Color.lerp(theme.surface, theme.primary, 0.54)!
                : theme.primary)
            : (bg == kComicRed
                ? theme.accentRed
                : (bg == kComicGreen
                    ? (AppThemeHelper.isCrimsonTheme
                        ? theme.accentOrange
                        : theme.primary)
                    : (bg == kComicYellow ? theme.secondary : bg))));
    final accentBorder = isAction
        ? theme.primary.withOpacity(0.70)
        : theme.primary.withOpacity(0.16);
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
          color: isNeutral || isAction ? accentBorder : bg.withOpacity(0.48),
          width: isAction ? 1.5 : 1.0),
      boxShadow: [
        BoxShadow(
          color: isAction
              ? theme.primary.withOpacity(0.19)
              : theme.border.withOpacity(0.065),
          blurRadius: isAction ? 19 : 13,
          offset: Offset(0, shadowOffset.clamp(1.0, 7.0).toDouble()),
        ),
      ],
    );
  }

  BoxDecoration _modernCircle({
    required Color bg,
    double borderWidth = 1,
    double shadowOffset = 2,
  }) {
    final theme = AppThemeController.current;
    if (AppThemeHelper.isNebulaTheme) {
      return NebulaHoloDecor.panel(color: bg, circle: true, vivid: true);
    }
    if (theme.isComic) {
      return comicCircle(
          bg: bg,
          borderWidth: borderWidth < 2 ? 2.5 : borderWidth,
          shadowOffset: shadowOffset);
    }
    if (AppThemeHelper.isModernTheme) {
      final solid = bg == kComicRed
          ? theme.accentRed
          : (bg == kComicGreen
              ? (AppThemeHelper.isCrimsonTheme ? theme.accentOrange : theme.primary)
              : (bg == kComicYellow
                  ? theme.secondary
                  : (bg == kComicBlue
                      ? (AppThemeHelper.isCrimsonTheme ? theme.accentBlue : theme.primary)
                      : (bg == kComicCream2 ? theme.surface : bg))));
      final tinted = solid == theme.surface;
      return BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tinted
              ? [theme.card, theme.surface]
              : [solid, Color.lerp(solid, Colors.white, .18)!],
        ),
        border: Border.all(color: theme.border.withOpacity(.85)),
        boxShadow: [
          BoxShadow(
              color: solid.withOpacity(tinted ? .06 : .26),
              blurRadius: 14,
              offset: Offset(0, shadowOffset < 3 ? 3 : 6)),
        ],
      );
    }
    final accent = theme.primary;
    final color = bg == kComicCream2
        ? theme.surface
        : bg == kComicBlue
            ? Color.lerp(const Color(0xFF142447), accent, 0.54)!
            : bg;
    return BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: accent.withOpacity(0.23)),
      boxShadow: [
        BoxShadow(
            color: accent.withOpacity(0.10),
            blurRadius: 13,
            offset: const Offset(0, 4))
      ],
    );
  }

  Widget _comicCard({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
    BorderRadius? borderRadius,
    double? borderWidth,
    double? shadowOffset,
    Color? bgColor,
    Color borderColor = kComicBlack,
  }) {
    final theme = AppThemeController.current;
    final r = borderRadius ?? BorderRadius.circular(24);
    return Container(
      padding: padding,
      decoration: AppThemeHelper.isNebulaTheme
          ? NebulaHoloDecor.panel(color: bgColor ?? theme.card, radius: 24)
          : AppThemeHelper.isModernTheme
              ? BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: theme.brightness == Brightness.dark
                        ? [
                            Color.lerp(theme.card, theme.primary, .06)!,
                            theme.card,
                          ]
                        : [Colors.white, Color.lerp(Colors.white, theme.primary, .05)!],
                  ),
                  borderRadius: r,
                  border: Border.all(
                      color: theme.border
                          .withOpacity(theme.brightness == Brightness.dark ? .9 : .75),
                      width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: theme.brightness == Brightness.dark
                          ? Colors.black.withOpacity(.40)
                          : theme.primary.withOpacity(.10),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    )
                  ],
                )
              : theme.isComic
              ? comicBox(
                  bg: bgColor ?? theme.card,
                  border: borderColor,
                  borderWidth: borderWidth ?? kBorderThick,
                  shadowOffset: shadowOffset ?? kShadowMd,
                  radius: 24)
              : BoxDecoration(
                  color: bgColor ?? theme.card,
                  borderRadius: r,
                  border: Border.all(
                      color: theme.primary.withOpacity(0.18), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: theme.border.withOpacity(0.075),
                      blurRadius: 23,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
      child: ClipRRect(borderRadius: BorderRadius.circular(20), child: child),
    );
  }

  // Visual HOME di lib/home_page.dart (tidak disisipkan ke dashboard).
  // Hanya presentasi yang berubah; data, tombol, dan logika tetap sama.
  Widget _buildTopAppBar() {
    final theme = AppThemeController.current;
    final accent = theme.primary;
    final comic = theme.isComic;
    final nebula = AppThemeHelper.isNebulaTheme;
    final modern = AppThemeHelper.isModernTheme;
    final topText = modern
        ? theme.text
        : (comic ? theme.text : inkOnCard);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: modern
          ? BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.brightness == Brightness.dark
                    ? [
                        theme.card,
                        Color.lerp(theme.card, accent, .30)!,
                        Color.lerp(theme.card, theme.secondary, .16)!,
                      ]
                    : [
                        theme.card,
                        Color.lerp(theme.card, accent, .10)!,
                      ],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: theme.border.withOpacity(.9)),
              boxShadow: [
                BoxShadow(
                  color: theme.brightness == Brightness.dark
                      ? Colors.black.withOpacity(.42)
                      : accent.withOpacity(.14),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            )
          : nebula
          ? NebulaHoloDecor.panel(radius: 20, vivid: true, dark: true)
          : comic
              ? comicBox(
                  bg: theme.card, borderWidth: 3.2, shadowOffset: 5, radius: 26)
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF111C3C),
                      Color.lerp(const Color(0xFF243263), accent, 0.43)!,
                      const Color(0xFF142346),
                    ],
                    stops: const [0.0, 0.57, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white.withOpacity(0.10)),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.17),
                      blurRadius: 24,
                      offset: const Offset(0, 9),
                    )
                  ],
                ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _glowController,
            builder: (context, child) => Transform.scale(
              scale: 0.98 + (_glowController.value * 0.045),
              child: child,
            ),
            child: Container(
              width: 49,
              height: 49,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: modern
                      ? [theme.primary, theme.secondary]
                      : [accent, comic ? accent : const Color(0xFF8881F6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(modern ? 18 : 17),
                border: Border.all(
                    color: modern
                        ? theme.border.withOpacity(.9)
                        : (comic
                            ? theme.border
                            : Colors.white.withOpacity(0.23)),
                    width: modern ? 1 : (comic ? 2.5 : 1)),
                boxShadow: modern
                    ? [
                        BoxShadow(
                          color: theme.primary.withOpacity(.38),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(modern ? 17 : 16),
                child: Image.asset(
                  'assets/images/logo.jpg',
                  width: 49,
                  height: 49,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.bolt_rounded,
                    color: inkOnCard,
                    size: 27,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('X-ONXY',
                    style: TextStyle(
                      color: topText,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      letterSpacing: 1.2,
                    )),
                const SizedBox(height: 3),
                Text('PERSONAL WORKSPACE',
                    style: TextStyle(
                      color: topText.withOpacity(0.69),
                      fontWeight: FontWeight.w700,
                      fontSize: 9,
                      letterSpacing: 1.45,
                    )),
              ],
            ),
          ),
          if (nebula) const NebulaProjection(size: 70),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return _comicCard(
      child: Column(
        children: [
          Row(children: [
            Icon(Icons.auto_awesome_rounded,
                color: AppThemeController.current.primary, size: 16),
            const SizedBox(width: 6),
            Text('HOME / WORKSPACE',
                style: TextStyle(
                    color: AppThemeController.current.text,
                    fontSize: 10,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w900)),
            const Spacer(),
            Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                    color: Color(0xFF25C78B), shape: BoxShape.circle)),
            const SizedBox(width: 5),
            const Text('READY',
                style: TextStyle(
                    color: Color(0xFF118760),
                    fontSize: 9,
                    fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 13),
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: _modernCircle(
                  bg: kComicCream2,
                  borderWidth: kBorderThick,
                  shadowOffset: kShadowSm,
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Icon(Icons.person, color: inkOnCard, size: 32),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.username.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppThemeHelper.isModernTheme
                            ? AppThemeController.current.text
                            : inkOnCard,
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _roleDisplayName(widget.role).toUpperCase(),
                      style: TextStyle(
                        color: AppThemeHelper.isModernTheme
                            ? AppThemeController.current.primary
                            : (AppThemeController.current.isComic
                                ? AppThemeController.current.primary
                                : Color.lerp(inkOnCard,
                                    AppThemeController.current.primary, 0.50)!),
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: _modernBox(
                  bg: AppThemeHelper.isModernTheme
                      ? AppThemeController.current.primary
                      : kComicYellow,
                  borderWidth: kBorderThin,
                  shadowOffset: 2,
                  radius: kRadiusPill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time_rounded,
                        color: AppThemeHelper.isModernTheme
                            ? Colors.white
                            : inkOnCard,
                        size: 13),
                    const SizedBox(width: 5),
                    Text(
                      widget.expiredDate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppThemeHelper.isModernTheme
                            ? Colors.white
                            : inkOnCard,
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            decoration: _modernBox(
              bg: kComicCream2,
              borderWidth: kBorderThin,
              shadowOffset: 2,
              radius: kRadiusLg,
            ),
            child: Row(
              children: [
                _buildStatItem(
                    Icons.bug_report_rounded,
                    kComicRed,
                    '${widget.listBugNumber.length + widget.listBugGroup.length}',
                    'Total Bugs'),
                _buildStatDivider(),
                _buildStatItem(
                    Icons.bolt_rounded, kComicBlue, 'GACOR', 'Success Rate'),
                _buildStatDivider(),
                _buildStatItem(Icons.check_circle_rounded, kComicGreen,
                    'ACTIVE', 'Status'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      IconData icon, Color color, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: _modernCircle(
              bg: color,
              borderWidth: kBorderMd,
              shadowOffset: kShadowSm,
            ),
            child: Icon(icon,
                color: AppThemeHelper.isModernTheme
                    ? Colors.white
                    : inkOnCard,
                size: 20),
          ),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  color: inkOnCard,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  fontFamily: 'Astral')),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  color: inkOnCard,
                  fontWeight: FontWeight.w900,
                  fontSize: 9,
                  fontFamily: 'Astral')),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(width: 2, height: 52, color: kComicBlack.withOpacity(0.2));
  }

  Widget _buildNomorDanBugPanel() {
    final filteredBugs = _filteredBugs;

    return _comicCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.phone_android_rounded, color: inkOnCard, size: 18),
              const SizedBox(width: 8),
              Text(
                'TARGET',
                style: TextStyle(
                  color: inkOnCard,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(4),
            decoration: _modernBox(
              bg: kComicCream2,
              borderWidth: kBorderMd,
              shadowOffset: 3,
              radius: kRadiusLg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildModeTabBig(
                    'NOMOR',
                    Icons.phone_rounded,
                    _selectedBugMode == 'number',
                    () {
                      setState(() {
                        _selectedBugMode = 'number';
                        targetController.clear();
                        final filtered = _filteredBugs;
                        if (filtered.isNotEmpty) {
                          _selectedBugId = filtered[0]['bug_id'] as String?;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildModeTabBig(
                    'GROUP',
                    Icons.groups_rounded,
                    _selectedBugMode == 'group',
                    () {
                      setState(() {
                        _selectedBugMode = 'group';
                        targetController.clear();
                        final filtered = _filteredBugs;
                        if (filtered.isNotEmpty) {
                          _selectedBugId = filtered[0]['bug_id'] as String?;
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: _modernBox(
              bg: kComicCream2,
              borderWidth: kBorderMd,
              shadowOffset: kShadowSm,
              radius: kRadiusMd,
            ),
            child: TextField(
              controller: targetController,
              style: TextStyle(
                color: inkOnCard,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
              cursorColor:
                  AppThemeHelper.isNarutoTheme ? inkOnCard : inkOnNeutral,
              keyboardType: _selectedBugMode == "number"
                  ? TextInputType.phone
                  : TextInputType.url,
              decoration: InputDecoration(
                hintText: _selectedBugMode == "number"
                    ? '62xxxxxxxxxx'
                    : 'https://chat.whatsapp.com/...',
                hintStyle: TextStyle(
                  color: inkOnCard
                      .withOpacity(AppThemeHelper.isNarutoTheme ? 0.86 : 0.55),
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Icon(
                    _selectedBugMode == "number"
                        ? Icons.language_rounded
                        : Icons.link_rounded,
                    color: inkOnCard,
                    size: 20,
                  ),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 50, minHeight: 50),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(Icons.bug_report, color: inkOnCard, size: 20),
              const SizedBox(width: 8),
              Text(
                'PILIH BUG',
                style: TextStyle(
                  color: inkOnCard,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: _modernBox(
                  bg: kComicBlue,
                  borderWidth: 2,
                  shadowOffset: 2,
                  radius: kRadiusPill,
                ),
                child: Text(
                  '${filteredBugs.length} BUG',
                  style: TextStyle(
                    color: AppThemeHelper.isModernTheme
                        ? Colors.white
                        : inkOnCard,
                    fontFamily: 'Astral',
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: filteredBugs.isEmpty
                ? Center(
                    child: Text(
                      'Tidak ada bug untuk mode ini',
                      style: TextStyle(
                        color: (AppThemeHelper.isNarutoTheme
                                ? Colors.white
                                : inkOnNeutral)
                            .withOpacity(0.55),
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: filteredBugs.length,
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) {
                      final bug = filteredBugs[index];
                      final bugId = bug['bug_id'] as String? ?? '$index';
                      final bugName = bug['bug_name'] as String? ?? 'BUG';
                      final isSelected = _selectedBugId == bugId;

                      final offsetY = _bugOffsets[bugId] ?? 0.0;

                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: () {
                            final controller = _bugAnimations[bugId];
                            if (controller != null) {
                              controller.forward(from: 0).then((_) {
                                controller.reverse();
                              });
                            }
                            setState(() {
                              _selectedBugId = bugId;
                            });
                          },
                          child: Transform.translate(
                            offset: Offset(0, -offsetY * 20),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: 200,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 16),
                              decoration: _modernBox(
                                bg: isSelected ? kComicBlue : kComicCream,
                                borderWidth:
                                    isSelected ? kBorderHeavy : kBorderThick,
                                shadowOffset:
                                    isSelected ? kShadowLg : kShadowMd,
                                radius: kRadiusMd,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.shield_rounded,
                                    color: (AppThemeHelper.isNarutoTheme ||
                                            isSelected)
                                        ? inkOnCard
                                        : inkOnNeutral,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          bugName,
                                          style: TextStyle(
                                            color:
                                                (AppThemeHelper.isNarutoTheme ||
                                                        isSelected)
                                                    ? inkOnCard
                                                    : inkOnNeutral,
                                            fontFamily: 'Astral',
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13,
                                            letterSpacing: 0.5,
                                          ),
                                          overflow: TextOverflow.visible,
                                          maxLines: 1,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          bugId.toLowerCase(),
                                          style: TextStyle(
                                            color: AppThemeHelper.isNarutoTheme
                                                ? inkOnCard
                                                : (isSelected
                                                    ? Colors.white70
                                                    : inkOnNeutral
                                                        .withOpacity(0.6)),
                                            fontFamily: 'Astral',
                                            fontWeight: FontWeight.w900,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      Icons.check_circle,
                                      color: kComicGreen,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(filteredBugs.length, (i) {
              final bug = filteredBugs[i];
              final bugId = bug['bug_id'] as String? ?? '$i';
              final isActive = _selectedBugId == bugId;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: isActive ? 20 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? AppThemeController.current.primary : comicSurface,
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
        ],
      ),
    );
  }

  Widget _buildModeTabBig(
    String label,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: AppThemeController.current.isComic
              ? (isSelected && AppThemeHelper.isNarutoTheme
                  ? Color.lerp(AppThemeController.current.card,
                      AppThemeController.current.primary, .35)!
                  : (isSelected
                      ? AppThemeController.current.primary
                      : AppThemeController.current.card))
              : (isSelected
                  ? (AppThemeController.current.brightness == Brightness.dark
                      ? Color.lerp(const Color(0xFF172749),
                          AppThemeController.current.primary, 0.54)!
                      : AppThemeController.current.primary)
                  : AppThemeController.current.surface),
          borderRadius: BorderRadius.circular(kRadiusMd),
          border: Border.all(
            color: AppThemeController.current.isComic
                ? AppThemeController.current.border
                : AppThemeController.current.primary
                    .withOpacity(isSelected ? 0.65 : 0.18),
            width: AppThemeController.current.isComic
                ? 2.5
                : (isSelected ? 1.6 : 1.0),
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeController.current.isComic
                  ? AppThemeController.current.border
                  : AppThemeController.current.primary
                      .withOpacity(isSelected ? 0.17 : 0.06),
              offset: AppThemeController.current.isComic
                  ? const Offset(4, 4)
                  : const Offset(0, 5),
              blurRadius: AppThemeController.current.isComic ? 0 : 12,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : inkOnNeutral,
              size: isSelected ? 22 : 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : inkOnNeutral,
                fontSize: isSelected ? 15 : 14,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSenderPanel() {
    return _comicCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.swap_horiz_rounded, color: inkOnCard, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'PILIH SENDER',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: inkOnCard,
                    fontFamily: 'Astral',
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  _fetchSenderData();
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: _modernBox(
                    bg: kComicCream2,
                    borderWidth: kBorderMd,
                    shadowOffset: 2,
                    radius: kRadiusSm,
                  ),
                  child: (_isLoadingSenders || _loadingSender)
                      ? Padding(
                          padding: const EdgeInsets.all(5),
                          child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: AppThemeController.current.primary),
                        )
                      : Icon(Icons.refresh_rounded,
                          color: inkOnCard, size: 16),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: _modernBox(
                  bg: AppThemeHelper.isModernTheme
                      ? AppThemeController.current.primary
                      : kComicYellow,
                  borderWidth: kBorderThin,
                  shadowOffset: 2,
                  radius: kRadiusPill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: kComicBlack,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _loadingSender
                          ? '-- sender'
                          : '${_privateSenderCount + _globalSenderCount} online',
                      style: TextStyle(
                          color: AppThemeHelper.isModernTheme
                              ? Colors.white
                              : inkOnCard,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                          fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedSender = 'private';
                      _responseMessage = null;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 120,
                    decoration: _modernBox(
                      bg: _selectedSender == 'private'
                          ? kComicBlue
                          : kComicCream,
                      borderWidth: _selectedSender == 'private'
                          ? kBorderHeavy
                          : kBorderThick,
                      shadowOffset:
                          _selectedSender == 'private' ? kShadowLg : kShadowMd,
                      radius: kRadiusLg,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_rounded,
                          color: AppThemeHelper.isNarutoTheme ||
                                  _selectedSender == 'private'
                              ? inkOnCard
                              : inkOnNeutral,
                          size: 30,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pribadi',
                          style: TextStyle(
                            color: AppThemeHelper.isNarutoTheme ||
                                    _selectedSender == 'private'
                                ? inkOnCard
                                : inkOnNeutral,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _privateSenderCount == 0
                            ? Text(
                                _privateSenderRegisteredCount > 0
                                    ? '$_privateSenderRegisteredCount offline'
                                    : '✕ Kosong',
                                style: TextStyle(
                                  color: _selectedSender == 'private'
                                      ? Colors.white70
                                      : kComicRed,
                                  fontFamily: 'Astral',
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                ),
                              )
                            : Text(
                                '$_privateSenderCount online',
                                style: TextStyle(
                                  color: AppThemeHelper.isNarutoTheme ||
                                          _selectedSender == 'private'
                                      ? inkOnCard
                                      : inkOnNeutral,
                                  fontFamily: 'Astral',
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10,
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!canAccessGlobalSender) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: const Color(0xFF192A4B),
                          content: Text(senderGlobalPolicyMessage(widget.role),
                              style: TextStyle(color: inkOnCard)),
                          duration: const Duration(seconds: 4),
                        ),
                      );
                      return;
                    }
                    setState(() {
                      _selectedSender = 'global';
                      _responseMessage = null;
                    });
                    _fetchGlobalSenders();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 120,
                    decoration: _modernBox(
                      bg: _selectedSender == 'global'
                          ? kComicBlue
                          : kComicCream,
                      borderWidth: _selectedSender == 'global'
                          ? kBorderHeavy
                          : kBorderThick,
                      shadowOffset:
                          _selectedSender == 'global' ? kShadowLg : kShadowMd,
                      radius: kRadiusLg,
                    ),
                    child: Stack(
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(width: double.infinity),
                            Icon(
                              Icons.public_rounded,
                              color: AppThemeHelper.isNarutoTheme ||
                                      _selectedSender == 'global'
                                  ? inkOnCard
                                  : inkOnNeutral,
                              size: 30,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Global',
                              style: TextStyle(
                                color: (AppThemeHelper.isNarutoTheme ||
                                        _selectedSender == 'global')
                                    ? inkOnCard
                                    : inkOnNeutral,
                                fontFamily: 'Astral',
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _globalSenderCount == 0
                                ? Text(
                                    '✕ Kosong',
                                    style: TextStyle(
                                      color: _selectedSender == 'global'
                                          ? Colors.white70
                                          : kComicRed,
                                      fontFamily: 'Astral',
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                    ),
                                  )
                                : Text(
                                    '$_globalSenderCount sender',
                                    style: TextStyle(
                                      color: (AppThemeHelper.isNarutoTheme ||
                                              _selectedSender == 'global')
                                          ? inkOnCard
                                          : inkOnNeutral,
                                      fontFamily: 'Astral',
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                    ),
                                  ),
                          ],
                        ),
                        if (!canAccessGlobalSender)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: _modernCircle(
                                bg: kComicYellow,
                                borderWidth: 2,
                                shadowOffset: 2,
                              ),
                              child: Icon(Icons.lock_rounded,
                                  color: inkOnCard, size: 11),
                            ),
                          ),
                        if (_selectedSender == 'global' &&
                            _globalSenderCount > 0)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: _modernBox(
                                bg: kComicGreen,
                                borderWidth: 2,
                                shadowOffset: 2,
                                radius: kRadiusSm,
                              ),
                              child: Text(
                                'ON',
                                style: TextStyle(
                                  color: inkOnCard,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Astral',
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_selectedSender == 'global' && _globalSenders.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: _modernBox(
                bg: kComicCream2,
                borderWidth: kBorderMd,
                shadowOffset: kShadowSm,
                radius: kRadiusMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.format_list_bulleted_rounded,
                        color: inkOnCard, size: 13),
                    const SizedBox(width: 6),
                    Text('${_globalSenders.length} sender aktif',
                        style: TextStyle(
                            color: inkOnCard,
                            fontSize: 11,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900)),
                  ]),
                  const SizedBox(height: 8),
                  ...(_globalSenders.take(5).map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(children: [
                          Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle, color: kComicBlue)),
                          const SizedBox(width: 8),
                          Text(s,
                              style: TextStyle(
                                  color: inkOnCard,
                                  fontSize: 11,
                                  fontFamily: 'Astral',
                                  fontWeight: FontWeight.w900)),
                        ]),
                      ))),
                  if (_globalSenders.length > 5)
                    Text('+ ${_globalSenders.length - 5} lainnya...',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 10,
                            fontFamily: 'Astral',
                            fontWeight: FontWeight.w900)),
                ],
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                    canAccessGlobalSender
                        ? Icons.info_outline_rounded
                        : Icons.lock_outline_rounded,
                    color: const Color(0xFFBBD8FF),
                    size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    canAccessGlobalSender
                        ? 'Sender global mengikuti kebijakan dan kuota API.'
                        : 'Global tidak tersedia untuk role ${_roleDisplayName(widget.role)}. Gunakan sender pribadi yang tersambung.',
                    style: const TextStyle(
                      color: Color(0xFFD5E6FF),
                      fontFamily: 'Astral',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSendButton() {
    final Color accent = AppThemeController.current.primary;
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) => Transform.scale(
        scale: _isSending ? 1.0 : 0.992 + _pulseController.value * 0.008,
        child: child,
      ),
      child: Container(
        height: 60,
        decoration: AppThemeController.current.isComic
            ? comicBox(
                bg: accent,
                radius: 20,
                borderWidth: kBorderHeavy,
                shadowOffset: kShadowLg)
            : BoxDecoration(
                gradient: LinearGradient(colors: [
                  const Color(0xFF18284C),
                  Color.lerp(const Color(0xFF243C66), accent, 0.63)!,
                ]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: accent.withOpacity(0.22),
                      blurRadius: 20,
                      offset: const Offset(0, 8))
                ],
              ),
        child: ElevatedButton(
          onPressed: _isSending ? null : _sendBug,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: _isSending
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: inkOnCard, strokeWidth: 2.5))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                      Icon(Icons.rocket_launch_rounded,
                          color: inkOnCard, size: 19),
                      SizedBox(width: 9),
                      Text('KIRIM BUG',
                          style: TextStyle(
                              color: inkOnCard,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              letterSpacing: 1.5)),
                    ]),
        ),
      ),
    );
  }

  Widget _buildResponseMessage() {
    if (_responseMessage == null) return const SizedBox.shrink();

    final parts = _responseMessage!.split('|');
    final type = parts[0];
    final msg = parts.length > 1 ? parts[1] : '';

    Color color;
    IconData icon;
    String title;
    switch (type) {
      case 'success':
        color = kComicGreen;
        icon = Icons.check_circle_outline;
        title = 'Berhasil';
        break;
      case 'warning':
        color = kComicOrange;
        icon = Icons.warning_rounded;
        title = 'Peringatan';
        break;
      default:
        color = kComicRed;
        icon = Icons.error_outline;
        title = 'Gagal';
    }

    return FadeTransition(
      opacity: _resultFade,
      child: SlideTransition(
        position: _resultSlide,
        child: Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: _modernBox(
            bg: kComicCream,
            borderWidth: kBorderThick,
            shadowOffset: kShadowMd,
            radius: kRadiusLg,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: _modernCircle(
                  bg: color,
                  borderWidth: 2,
                  shadowOffset: 2,
                ),
                child: Icon(icon, color: inkOnCard, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            color: color,
                            fontFamily: 'Astral',
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(msg,
                        style: TextStyle(
                            color: inkOnCard,
                            fontFamily: 'Astral',
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            height: 1.4)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() => _responseMessage = null);
                  _resultCtrl.reset();
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: _modernCircle(
                    bg: kComicCream2,
                    borderWidth: 2,
                    shadowOffset: 2,
                  ),
                  child:
                      Icon(Icons.close_rounded, color: inkOnCard, size: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(children: [
            if (AppThemeHelper.isNebulaTheme)
              const Positioned.fill(child: ThemeBackdrop())
            else if (AppThemeHelper.isComicPopTheme)
              const Positioned.fill(child: ThemeBackdrop())
            else if (theme.isComic)
              const Positioned.fill(child: ThemeBackdrop())
            else
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.background,
                        theme.surface,
                        theme.background
                      ],
                      stops: const [0.0, 0.48, 1.0],
                    ),
                  ),
                ),
              ),
            if (theme.isComic && !AppThemeHelper.isComicPopTheme)
              Positioned.fill(
                  child: ColoredBox(color: theme.background.withOpacity(.58)))
            else if (!AppThemeHelper.isNebulaTheme)
              Positioned(
                  right: -85,
                  top: 80,
                  child: IgnorePointer(
                      child: Container(
                    height: 230,
                    width: 230,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            theme.primary.withOpacity(.14),
                            theme.primary.withOpacity(0.0)
                          ],
                        )),
                  ))),
            SafeArea(
                child: Column(children: [
              _buildTopAppBar()
                  .animate()
                  .fade(duration: 360.ms)
                  .slideY(begin: -.12, end: 0),
              Expanded(
                  child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader()
                          .animate(delay: 80.ms)
                          .fade(duration: 450.ms)
                          .slideY(
                              begin: .10, end: 0, curve: Curves.easeOutCubic),
                      const SizedBox(height: 14),
                      const BannerVideoCard()
                          .animate(delay: 120.ms)
                          .fade(duration: 420.ms)
                          .slideY(
                              begin: .08, end: 0, curve: Curves.easeOutCubic),
                      const SizedBox(height: 14),
                      _buildNomorDanBugPanel()
                          .animate(delay: 150.ms)
                          .fade(duration: 450.ms)
                          .slideY(
                              begin: .10, end: 0, curve: Curves.easeOutCubic),
                      const SizedBox(height: 18),
                      _buildSenderPanel()
                          .animate(delay: 220.ms)
                          .fade(duration: 450.ms)
                          .slideY(
                              begin: .10, end: 0, curve: Curves.easeOutCubic),
                      const SizedBox(height: 24),
                      _buildSendButton()
                          .animate(delay: 280.ms)
                          .fade(duration: 450.ms)
                          .slideY(
                              begin: .10, end: 0, curve: Curves.easeOutCubic),
                      _buildResponseMessage(),
                      const SizedBox(height: 24),
                    ]),
              )),
            ])),
          ]),
        );
      },
    );
  }
}
