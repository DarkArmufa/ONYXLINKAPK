import 'dart:convert';
import '../../core/widgets/nebula_holo_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../api_config.dart';
import 'bug_sender.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../core/config/sender_global_policy.dart';
import 'package:flutter_animate/flutter_animate.dart';

// ─── ROLE HELPERS ─────────────────────────────────────────────────────────────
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

// ❌ HAPUS return type Color → kComicRed itu getter, tapi dipake di runtime function
// Function ini OK karena bukan const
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

class CustomPayloadPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listBugNumber;
  final List<Map<String, dynamic>> listBugGroup;

  const CustomPayloadPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
    required this.listBug,
    List<Map<String, dynamic>>? listBugNumber,
    List<Map<String, dynamic>>? listBugGroup,
  })  : listBugNumber = listBugNumber ?? listBug,
        listBugGroup  = listBugGroup  ?? const [];

  @override
  State<CustomPayloadPage> createState() => _CustomPayloadPageState();
}

class _CustomPayloadPageState extends State<CustomPayloadPage>
    with TickerProviderStateMixin {
  final TextEditingController _targetController = TextEditingController();
  final TextEditingController _delayController =
      TextEditingController(text: "1000");
  final TextEditingController _countController =
      TextEditingController(text: "1");

  final List<Map<String, dynamic>> _selectedBugs = [];
  bool _isSending = false;

  // Sender mode: 'private' atau 'global'
  String _selectedSender = 'private';
  List<String> _globalSenders = [];
  int _globalSenderCount = 0;

  // Private sender count (live dari API)
  int _privateSenderOnline = 0;
  int _privateSenderTotal = 0;
  bool _loadingSender = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Animasi dekoratif menggunakan controller yang sudah ada.

  // Palet antrean mengikuti tema, sama seperti homepage.
  List<List<Color>> get _bugPalettes {
    final Color accent = AppThemeController.current.primary;
    return [
      [accent, accent],
      [Color.lerp(accent, const Color(0xFF218CD5), .28)!, accent],
      [Color.lerp(accent, const Color(0xFF25B98B), .25)!, accent],
      [Color.lerp(accent, const Color(0xFF825CE7), .28)!, accent],
      [Color.lerp(accent, const Color(0xFFE69C42), .28)!, accent],
    ];
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _fetchPrivateSenderCount();
    if (canUseSenderGlobal(widget.role)) {
      _loadGlobalSenders();
    }
  }

  Future<void> _fetchPrivateSenderCount() async {
    if (!mounted || _loadingSender) return;
    setState(() => _loadingSender = true);
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/mySender?key=${Uri.encodeQueryComponent(widget.sessionKey)}'),
        headers: const {'Accept': 'application/json', 'Cache-Control': 'no-cache'},
      ).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['valid'] == true) {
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
              ? privateData.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : <Map<String, dynamic>>[];
          final online = senders.where((s) {
            final status = (s['status'] ?? s['connectionStatus'] ?? '').toString().toLowerCase();
            return status == 'online' || status == 'connected' || s['isActive'] == true;
          }).length;
          if (mounted) setState(() { _privateSenderOnline = online; _privateSenderTotal = senders.length; });
        }
      }
    } catch (_) {}
    finally { if (mounted) setState(() => _loadingSender = false); }
  }

  Future<void> _loadGlobalSenders() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/getPublicSenders?key=${widget.sessionKey}'),
        headers: {'Content-Type': 'application/json'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true && data['senders'] != null) {
          // API returns: [{session, isActive, status, ...}]
          final senderList = data['senders'] as List;
          final activeSenders = senderList
              .where((s) => s is Map && s['isActive'] == true &&
                  (s['status'] ?? '').toString().toLowerCase() == 'online')
              .map((s) {
                final raw = s['session']?.toString() ?? s['number']?.toString() ?? '';
                final digits = raw.replaceAll(RegExp(r'\D'), '');
                if (digits.length <= 5) return '***';
                return '${digits.substring(0, 3)}xxxxxx${digits.substring(digits.length - 2)}';
              })
              .where((s) => s.isNotEmpty)
              .cast<String>()
              .toList();
          if (mounted) {
            setState(() {
              _globalSenders = activeSenders;
              _globalSenderCount = activeSenders.length;
            });
          }
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _targetController.dispose();
    _delayController.dispose();
    _countController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ─── helpers ───────────────────────────────────────────────────────────────

  String? formatPhoneNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return null;
    return cleaned.startsWith('+') ? cleaned.substring(1) : cleaned;
  }

  List<Color> _bugGradient(int index) {
    final palettes = _bugPalettes;
    return palettes[index % palettes.length];
  }

  // ─── sender check ─────────────────────────────────────────────────────────

  Future<bool> _hasSender() async {
    final role = widget.role.trim().toLowerCase();
    final isFreeOrMember = role == 'free' || role == 'member';

    // Jika user pilih Global → fetch langsung dari server
    if (_selectedSender == 'global' && !isFreeOrMember) {
      try {
        final res = await http.get(
          Uri.parse('$baseUrl/getPublicSenders?key=${widget.sessionKey}'),
          headers: {'Content-Type': 'application/json'},
        ).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          if (data['valid'] == true && data['senders'] != null) {
            // API returns: [{session, isActive, status, ...}]
            final senderList = data['senders'] as List;
            final hasActive = senderList.any((s) =>
                s is Map && s['isActive'] == true &&
                (s['status'] ?? '').toString().toLowerCase() == 'online');
            await _loadGlobalSenders(); // Update cache
            return hasActive;
          }
        }
      } catch (_) {}
      return _globalSenderCount > 0;
    }

    // Cek sender Private
    // API /mySender returns: { valid, connections: {private:[...], global:[]}, senderList:[...], total }
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/mySender?key=${widget.sessionKey}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          if (data['total'] != null && (data['total'] as int) > 0) return true;
          if (data['senderList'] != null && (data['senderList'] as List).isNotEmpty) return true;
          final conns = data['connections'];
          if (conns is Map && conns['private'] != null && (conns['private'] as List).isNotEmpty) return true;
        }
      }
    } catch (_) {}

    // Role FREE & MEMBER: hanya private, tidak ada global
    if (isFreeOrMember) return false;

    // Role lain: fallback ke global jika private kosong
    return _globalSenderCount > 0;
  }

  void _showProfessionalDialog(
    String title,
    String message,
    dynamic icon,
    Color color, {
    VoidCallback? onPressed,
    String buttonLabel = 'MENGERTI',
  }) {
    final theme = AppThemeController.current;
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(.55),
      builder: (dialogContext) => Dialog(
        backgroundColor: theme.card,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
          side: BorderSide(color: theme.border.withOpacity(.56)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 66, height: 66,
              decoration: BoxDecoration(
                color: color.withOpacity(.13),
                borderRadius: BorderRadius.circular(21),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center,
              style: TextStyle(color: theme.text, fontSize: 20,
                fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center,
              style: TextStyle(color: theme.muted, fontSize: 13, height: 1.5)),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  if (onPressed != null) onPressed();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: theme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: Text(buttonLabel, style: const TextStyle(
                  fontWeight: FontWeight.w900, letterSpacing: .6)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ─── send ──────────────────────────────────────────────────────────────────

  Future<void> _sendSequentialPayload() async {
    // ── cek sender ──
    final hasSender = await _hasSender();
    if (!hasSender) {
      final isGlobal = _selectedSender == 'global';
      _showProfessionalDialog(
        "Sender Required",
        isGlobal
            ? "Tidak ada sender global aktif saat ini. Hubungi admin atau gunakan sender private."
            : "Kamu belum punya sender private aktif. Tambahkan sender terlebih dahulu sebelum mengirim payload.",
        Icons.wifi_find_rounded,
        kComicOrange,
        buttonLabel: isGlobal ? 'MENGERTI' : 'TAMBAH SENDER',
        onPressed: isGlobal ? null : () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BugSenderPage(
                sessionKey: widget.sessionKey,
                username: widget.username,
                role: widget.role,
              ),
            ),
          );
        },
      );
      return;
    }

    final target = formatPhoneNumber(_targetController.text.trim());
    if (target == null || target.length < 10) {
      _toast('Format nomor tidak valid', kComicOrange); return;
    }
    if (_selectedBugs.isEmpty) {
      _toast('Pilih minimal satu bug', kComicOrange); return;
    }
    final delay = int.tryParse(_delayController.text) ?? 1000;
    final count = int.tryParse(_countController.text) ?? 1;
    if (delay < 0 || delay > 60000) {
      _toast('Delay harus 0-60000 ms', kComicOrange); return;
    }
    if (count < 1 || count > 100) {
      _toast('Count harus 1-100', kComicOrange); return;
    }

    setState(() => _isSending = true);
    try {
      final payload = {
        'key': widget.sessionKey,
        'target': target,
        'delay': delay,
        'count': count,
        'bugs': _selectedBugs.map((b) => b['bug_id']).toList(),
        'mode': 'sequential',
        'sequence_order': _selectedBugs.map((b) => b['bug_id']).toList(),
        'senderMode': _selectedSender,
      };
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/custom-payload'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final bugCount = _selectedBugs.length;
          _targetController.clear();
          setState(() => _selectedBugs.clear());
          _showSuccessSheet(target, count, delay, bugCount);
        } else {
          _toast(data['message'] ?? 'Gagal mengirim', kComicRed);
        }
      } else {
        _toast('Server error ${response.statusCode}', kComicRed);
      }
    } catch (e) {
      _toast('Koneksi error: $e', kComicRed);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _toast(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontFamily: 'Astral')),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _showSuccessSheet(String target, int count, int delay, int bugCount) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SuccessSheet(
        target: target,
        count: count,
        delay: delay,
        bugCount: bugCount,
        onClose: () => Navigator.pop(context),
        role: widget.role,
      ),
    );
  }

  void _openBugPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) => _BugPickerSheet(
          allBugs: {
            for (var b in [
              ...widget.listBugNumber,
            ])
              (b['bug_id'] as String? ?? ''): b,
          }.values.toList(),
          selectedBugs: _selectedBugs,
          bugGradient: _bugGradient,
          onAdd: (bug, index) {
            if (!_selectedBugs.any((s) => s['bug_id'] == bug['bug_id'])) {
              setState(() {
                _selectedBugs.add({
                  'bug_id': bug['bug_id'],
                  'bug_name': bug['bug_name'],
                  'colorIndex': index,
                });
              });
              setSheetState(() {});
            }
          },
          onRemove: (bugId) {
            setState(() {
              _selectedBugs.removeWhere((s) => s['bug_id'] == bugId);
            });
            setSheetState(() {});
          },
        ),
      ),
    );
  }

  // Tampilan nomor mengikuti palet Comic Pop.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        final accent = theme.primary;
        return Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          body: NebulaPageBody(child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.background,
                        Color.lerp(theme.background, accent, 0.075)!,
                        theme.background,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -95, right: -90,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, __) => Transform.scale(
                      scale: 0.96 + (_pulseAnimation.value - 0.96) * 0.9,
                      child: Container(
                        width: 275, height: 275,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            accent.withOpacity(0.14),
                            accent.withOpacity(0.0),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _buildHeader(),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildIntroCard()
                                .animate().fade(duration: 320.ms)
                                .slideY(begin: 0.07, end: 0, duration: 400.ms),
                            const SizedBox(height: 16),
                            _buildSenderSelectorCard()
                                .animate(delay: 50.ms).fade(duration: 340.ms)
                                .slideY(begin: 0.07, end: 0, duration: 410.ms),
                            const SizedBox(height: 14),
                            _buildTargetCard()
                                .animate(delay: 60.ms).fade(duration: 360.ms)
                                .slideY(begin: 0.07, end: 0, duration: 420.ms),
                            const SizedBox(height: 14),
                            _buildBugQueueCard()
                                .animate(delay: 100.ms).fade(duration: 380.ms)
                                .slideY(begin: 0.07, end: 0, duration: 430.ms),
                            const SizedBox(height: 14),
                            _buildConfigRow()
                                .animate(delay: 160.ms).fade(duration: 380.ms)
                                .slideY(begin: 0.07, end: 0, duration: 430.ms),
                            const SizedBox(height: 18),
                            _buildSendButton()
                                .animate(delay: 220.ms).fade(duration: 380.ms)
                                .slideY(begin: 0.07, end: 0, duration: 430.ms),
                            const SizedBox(height: 14),
                            _buildStatusBar()
                                .animate(delay: 260.ms).fade(duration: 380.ms),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )),
        );
      },
    );
  }

  Widget _buildIntroCard() {
    final theme = AppThemeController.current;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF111B36),
            Color.lerp(const Color(0xFF15264B), theme.primary, 0.43)!,
            const Color(0xFF19233D),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(
          color: theme.primary.withOpacity(.18),
          blurRadius: 24, offset: const Offset(0, 10),
        )],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          children: [
            Positioned(
              right: -40, top: -60,
              child: Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(.10), width: 22),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.12),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Colors.white.withOpacity(.14)),
                        ),
                        child: const Text('X-ONXY • NUMBER MODE', style: TextStyle(
                          color: Color(0xFF9AE9FF), fontSize: 9,
                          fontWeight: FontWeight.w800, letterSpacing: 1,
                        )),
                      ),
                      const SizedBox(height: 13),
                      const Text('Payload Workspace', style: TextStyle(
                        color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900,
                        letterSpacing: -.4,
                      )),
                      const SizedBox(height: 6),
                      Text('Kelola konfigurasi nomor dalam satu halaman.',
                        style: TextStyle(color: Colors.white.withOpacity(.80), fontSize: 11.5)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(.2)),
                  ),
                  child: const Icon(Icons.layers_rounded, color: Colors.white, size: 26),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  // ─── header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final theme = AppThemeController.current;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: theme.card,
        border: Border(bottom: BorderSide(color: theme.border.withOpacity(.55))),
      ),
      child: Row(
        children: [
          Material(
            color: theme.primary.withOpacity(.10),
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(15),
              child: SizedBox(
                width: 44, height: 44,
                child: Icon(Icons.arrow_back_ios_new_rounded,
                  color: theme.primary, size: 18),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CUSTOM PAYLOAD', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.text, fontSize: 17,
                    fontWeight: FontWeight.w900, letterSpacing: .3)),
                const SizedBox(height: 3),
                Text('Khusus nomor • X-ONXY', style: TextStyle(
                  color: theme.muted, fontWeight: FontWeight.w600, fontSize: 10)),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, child) => Transform.scale(
              scale: _selectedBugs.isEmpty ? 1.0 : _pulseAnimation.value,
              child: child,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.primary.withOpacity(.10),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: theme.primary.withOpacity(.22)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.layers_outlined, color: theme.primary, size: 16),
                const SizedBox(width: 6),
                Text('${_selectedBugs.length}', style: TextStyle(
                  color: theme.text, fontSize: 15, fontWeight: FontWeight.w900)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ─── target input ──────────────────────────────────────────────────────────

  Widget _buildSenderSelectorCard() {
    final theme = AppThemeController.current;
    final canGlobal = canUseSenderGlobal(widget.role);
    final privateIsOnline = _privateSenderOnline > 0;

    return _modernCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionHeader(Icons.wifi_tethering_rounded, 'TIPE SENDER',
          subtitle: 'Pilih sender private atau global'),
        const SizedBox(height: 14),
        Row(children: [
          // ── PRIVATE BUTTON ───────────────────────────────────────────
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedSender = 'private'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
                decoration: BoxDecoration(
                  color: _selectedSender == 'private' ? theme.primary : theme.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedSender == 'private' ? theme.primary : theme.border.withOpacity(.65),
                    width: 1.8,
                  ),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.lock_rounded,
                    color: _selectedSender == 'private' ? Colors.white : theme.primary, size: 20),
                  const SizedBox(height: 4),
                  Text('PRIVATE',
                    style: TextStyle(
                      color: _selectedSender == 'private' ? Colors.white : theme.text,
                      fontWeight: FontWeight.w900, fontSize: 11,
                    )),
                  const SizedBox(height: 2),
                  // Tampilkan jumlah sender private
                  _loadingSender
                      ? SizedBox(height: 10, width: 10,
                          child: CircularProgressIndicator(strokeWidth: 1.5,
                            color: _selectedSender == 'private' ? Colors.white : theme.primary))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 6, height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: privateIsOnline ? const Color(0xFF2DC879) : Colors.red,
                            )),
                          const SizedBox(width: 4),
                          Text(
                            _privateSenderTotal == 0 ? 'Kosong' : '$_privateSenderOnline/$_privateSenderTotal',
                            style: TextStyle(
                              color: _selectedSender == 'private'
                                  ? Colors.white.withOpacity(.85)
                                  : theme.muted,
                              fontSize: 9, fontWeight: FontWeight.w700,
                            )),
                        ]),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // ── GLOBAL BUTTON ────────────────────────────────────────────
          Expanded(
            child: GestureDetector(
              onTap: canGlobal
                  ? () => setState(() => _selectedSender = 'global')
                  : () => _showProfessionalDialog(
                        'Akses Ditolak',
                        'Sender Global hanya tersedia untuk role VIP ke atas.',
                        Icons.block_rounded,
                        const Color(0xFFE05050),
                      ),
              child: Opacity(
                opacity: canGlobal ? 1.0 : 0.45,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
                  decoration: BoxDecoration(
                    color: _selectedSender == 'global' && canGlobal ? theme.primary : theme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _selectedSender == 'global' && canGlobal
                          ? theme.primary : theme.border.withOpacity(.65),
                      width: 1.8,
                    ),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(canGlobal ? Icons.public_rounded : Icons.lock_outline_rounded,
                      color: _selectedSender == 'global' && canGlobal ? Colors.white : theme.primary, size: 20),
                    const SizedBox(height: 4),
                    Text('GLOBAL',
                      style: TextStyle(
                        color: _selectedSender == 'global' && canGlobal ? Colors.white : theme.text,
                        fontWeight: FontWeight.w900, fontSize: 11,
                      )),
                    const SizedBox(height: 2),
                    if (!canGlobal)
                      Text('VIP+', style: TextStyle(color: theme.muted, fontSize: 9, fontWeight: FontWeight.w700))
                    else
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 6, height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _globalSenderCount > 0 ? const Color(0xFF2DC879) : Colors.grey,
                          )),
                        const SizedBox(width: 4),
                        Text(
                          _globalSenderCount == 0 ? 'Kosong' : '$_globalSenderCount aktif',
                          style: TextStyle(
                            color: _selectedSender == 'global' && canGlobal
                                ? Colors.white.withOpacity(.85)
                                : theme.muted,
                            fontSize: 9, fontWeight: FontWeight.w700,
                          )),
                      ]),
                  ]),
                ),
              ),
            ),
          ),
        ]),

        // ── PRIVATE DETAIL ───────────────────────────────────────────
        if (_selectedSender == 'private') ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: theme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.border.withOpacity(.55)),
            ),
            child: Row(children: [
              Icon(Icons.info_outline_rounded, size: 14, color: theme.muted),
              const SizedBox(width: 8),
              Expanded(child: Text(
                _privateSenderTotal == 0
                    ? 'Belum ada sender private. Tambahkan sender terlebih dahulu.'
                    : '$_privateSenderOnline sender online · $_privateSenderTotal terdaftar',
                style: TextStyle(color: theme.muted, fontSize: 10.5, fontWeight: FontWeight.w600),
              )),
              GestureDetector(
                onTap: _fetchPrivateSenderCount,
                child: Icon(Icons.refresh_rounded, size: 16, color: theme.primary),
              ),
            ]),
          ),
        ],

        // ── GLOBAL DETAIL (mirip homepage) ───────────────────────────
        if (_selectedSender == 'global' && canGlobal) ...[
          const SizedBox(height: 10),
          if (_globalSenders.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.border.withOpacity(.55)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.format_list_bulleted_rounded, color: theme.primary, size: 13),
                  const SizedBox(width: 6),
                  Text('${_globalSenders.length} sender aktif',
                    style: TextStyle(color: theme.text, fontSize: 11, fontWeight: FontWeight.w900)),
                ]),
                const SizedBox(height: 8),
                ..._globalSenders.take(5).map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    Container(width: 6, height: 6,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF2DC879))),
                    const SizedBox(width: 8),
                    Text(s, style: TextStyle(color: theme.text, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                )),
                if (_globalSenders.length > 5)
                  Text('+ ${_globalSenders.length - 5} lainnya...',
                    style: TextStyle(color: theme.muted, fontSize: 10)),
              ]),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.border.withOpacity(.55)),
              ),
              child: Row(children: [
                Icon(Icons.info_outline_rounded, size: 14, color: theme.muted),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Tidak ada sender global aktif saat ini.',
                  style: TextStyle(color: theme.muted, fontSize: 10.5, fontWeight: FontWeight.w600),
                )),
              ]),
            ),
        ],
      ]),
    );
  }

  Widget _buildTargetCard() {
    final theme = AppThemeController.current;
    return _modernCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionHeader(Icons.phone_android_rounded, 'NOMOR TARGET',
          subtitle: 'Masukkan nomor dengan kode negara'),
        const SizedBox(height: 14),
        TextField(
          controller: _targetController,
          keyboardType: TextInputType.phone,
          style: TextStyle(color: theme.text, fontSize: 17, fontWeight: FontWeight.w800),
          cursorColor: theme.primary,
          decoration: InputDecoration(
            hintText: '62xxxxxxxxxx',
            hintStyle: TextStyle(color: theme.muted.withOpacity(.72), fontSize: 15),
            prefixIcon: Icon(Icons.call_rounded, color: theme.primary, size: 20),
            filled: true,
            fillColor: theme.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: theme.border.withOpacity(.7)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: theme.primary, width: 1.8),
            ),
          ),
        ),
      ]),
    );
  }

  // ─── bug queue card ────────────────────────────────────────────────────────

  Widget _buildBugQueueCard() {
    final theme = AppThemeController.current;
    return _modernCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: _sectionHeader(Icons.layers_rounded, 'ANTRIAN PAYLOAD',
              subtitle: '${_selectedBugs.length} item dipilih')),
            if (_selectedBugs.isNotEmpty)
              TextButton.icon(
                onPressed: () => setState(() => _selectedBugs.clear()),
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('Reset'),
                style: TextButton.styleFrom(foregroundColor: theme.primary),
              ),
          ]),
          const SizedBox(height: 16),
          if (_selectedBugs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 19),
              decoration: BoxDecoration(
                color: theme.background,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: theme.border.withOpacity(.65)),
              ),
              child: Column(children: [
                Icon(Icons.view_list_rounded, size: 29, color: theme.primary.withOpacity(.62)),
                const SizedBox(height: 6),
                Text('Belum ada payload di antrean',
                  style: TextStyle(color: theme.text, fontWeight: FontWeight.w800, fontSize: 12)),
                const SizedBox(height: 3),
                Text('Pilihan akan muncul di sini',
                  style: TextStyle(color: theme.muted, fontSize: 10.5)),
              ]),
            )
          else ...[
            SizedBox(
              height: 52,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                buildDefaultDragHandles: false,
                itemCount: _selectedBugs.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex--;
                    final item = _selectedBugs.removeAt(oldIndex);
                    _selectedBugs.insert(newIndex, item);
                  });
                },
                proxyDecorator: (child, index, animation) => child,
                itemBuilder: (ctx, i) {
                  final bug = _selectedBugs[i];
                  final colors = _bugGradient(bug['colorIndex'] ?? i);
                  return ReorderableDragStartListener(
                    key: ValueKey(bug['bug_id']),
                    index: i,
                    child: Container(
                      margin: EdgeInsets.only(right: i < _selectedBugs.length - 1 ? 8 : 0),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: colors[0].withOpacity(.12),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: colors[0].withOpacity(.45)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        CircleAvatar(radius: 12, backgroundColor: colors[0],
                          child: Text('${i + 1}', style: const TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900))),
                        const SizedBox(width: 8),
                        Text('${bug['bug_name'] ?? 'Payload'}', style: TextStyle(
                          color: theme.text, fontWeight: FontWeight.w800, fontSize: 11)),
                        const SizedBox(width: 7),
                        GestureDetector(
                          onTap: () => setState(() => _selectedBugs.removeAt(i)),
                          child: Icon(Icons.close_rounded, size: 17, color: theme.muted),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text('Tahan & geser untuk mengubah urutan',
              style: TextStyle(color: theme.muted, fontSize: 10.5)),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openBugPicker,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
              label: const Text('Tambah Payload'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── config row ────────────────────────────────────────────────────────────

  Widget _buildConfigRow() {
    return Row(children: [
      Expanded(child: _buildConfigTile(
        label: 'DELAY', sub: 'Interval (ms)',
        controller: _delayController,
        colors: [AppThemeController.current.primary, AppThemeController.current.primary],
        icon: Icons.timer_outlined,
      )),
      const SizedBox(width: 12),
      Expanded(child: _buildConfigTile(
        label: 'COUNT', sub: 'Pengulangan',
        controller: _countController,
        colors: [AppThemeController.current.primary, AppThemeController.current.primary],
        icon: Icons.repeat_rounded,
      )),
    ]);
  }

  Widget _buildConfigTile({
    required String label,
    required String sub,
    required TextEditingController controller,
    required List<Color> colors,
    required dynamic icon,
  }) {
    final theme = AppThemeController.current;
    return _modernCard(
      padding: const EdgeInsets.all(15),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: theme.primary, size: 18),
          const SizedBox(width: 7),
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: theme.text, fontSize: 11, fontWeight: FontWeight.w900))),
        ]),
        const SizedBox(height: 4),
        Text(sub, style: TextStyle(color: theme.muted, fontSize: 10)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(color: theme.text, fontSize: 23, fontWeight: FontWeight.w900),
          cursorColor: theme.primary,
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.background,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide(color: theme.border.withOpacity(.7)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide(color: theme.primary, width: 1.8),
            ),
          ),
        ),
      ]),
    );
  }

  // ─── send button ───────────────────────────────────────────────────────────

  Widget _buildSendButton() {
    final theme = AppThemeController.current;
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) => Transform.scale(
        scale: _isSending ? 1.0 : _pulseAnimation.value,
        child: child,
      ),
      child: Container(
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _isSending
                ? [theme.primary.withOpacity(.70), theme.primary.withOpacity(.82)]
                : [const Color(0xFF1A2853), theme.primary],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: theme.primary.withOpacity(.22),
            blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: _isSending ? null : _sendSequentialPayload,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: _isSending
                    ? const Row(key: ValueKey('loading'),
                        mainAxisAlignment: MainAxisAlignment.center, children: [
                        SizedBox(height: 18, width: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.3)),
                        SizedBox(width: 11),
                        Text('MENGIRIM...', style: TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
                      ])
                    : const Row(key: ValueKey('idle'),
                        mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 21),
                        SizedBox(width: 11),
                        Text('KIRIM PAYLOAD', style: TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900,
                          letterSpacing: 1)),
                      ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── status bar ────────────────────────────────────────────────────────────

  Widget _buildStatusBar() {
    final theme = AppThemeController.current;
    final ready = _selectedBugs.isNotEmpty && !_isSending;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: theme.border.withOpacity(.55)),
      ),
      child: Row(children: [
        Container(
          width: 9, height: 9,
          decoration: BoxDecoration(
            color: _isSending ? Colors.orange : ready ? const Color(0xFF23B88A) : theme.muted,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(
          _isSending ? 'Mengirim payload...'
              : _selectedBugs.isEmpty ? 'Belum ada payload dipilih'
              : '${_selectedBugs.length} payload • ${_delayController.text} ms • ${_countController.text}x',
          style: TextStyle(color: theme.text, fontSize: 11.5, fontWeight: FontWeight.w700),
        )),
        if (ready)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF23B88A).withOpacity(.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: const Text('READY', style: TextStyle(
              color: Color(0xFF169E76), fontSize: 9, fontWeight: FontWeight.w900)),
          ),
      ]),
    );
  }

  Widget _sectionHeader(IconData icon, String title, {String? subtitle}) {
    final theme = AppThemeController.current;
    return Row(children: [
      Container(
        width: 41, height: 41,
        decoration: BoxDecoration(
          color: theme.primary.withOpacity(.11),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: theme.primary, size: 20),
      ),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: theme.text, fontSize: 13, fontWeight: FontWeight.w900)),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: theme.muted, fontSize: 10.5)),
        ],
      ])),
    ]);
  }

  Widget _modernCard({required Widget child, EdgeInsets padding = const EdgeInsets.all(17)}) {
    final theme = AppThemeController.current;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.border.withOpacity(.54)),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(.045),
          blurRadius: 18, offset: const Offset(0, 7),
        )],
      ),
      child: child,
    );
  }


}

// ═══════════════════════════════════════════════════════════════════════════════
// Bug Picker Bottom Sheet
// ═══════════════════════════════════════════════════════════════════════════════

class _BugPickerSheet extends StatelessWidget {
  final List<Map<String, dynamic>> allBugs;
  final List<Map<String, dynamic>> selectedBugs;
  final List<Color> Function(int) bugGradient;
  final void Function(Map<String, dynamic>, int) onAdd;
  final void Function(String) onRemove;

  const _BugPickerSheet({
    required this.allBugs,
    required this.selectedBugs,
    required this.bugGradient,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final height = MediaQuery.of(context).size.height;
    return Container(
      constraints: BoxConstraints(maxHeight: height * .74),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(29),
        border: Border.all(color: theme.border.withOpacity(.65)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.19),
          blurRadius: 26, offset: const Offset(0, 9))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 11),
          Container(width: 44, height: 5,
            decoration: BoxDecoration(color: theme.muted.withOpacity(.38),
              borderRadius: BorderRadius.circular(99))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
            child: Row(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: theme.primary.withOpacity(.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.layers_rounded, color: theme.primary, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PILIH PAYLOAD',
                    style: TextStyle(color: theme.text, fontSize: 16,
                      fontWeight: FontWeight.w900, letterSpacing: .2)),
                  const SizedBox(height: 3),
                  Text('${selectedBugs.length} dipilih • ${allBugs.length} tersedia',
                    style: TextStyle(color: theme.muted, fontSize: 11)),
                ],
              )),
              Material(
                color: theme.primary.withOpacity(.1),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 38, height: 38,
                    child: Icon(Icons.close_rounded, color: theme.primary, size: 21)),
                ),
              ),
            ]),
          ),
          Divider(height: 1, color: theme.border.withOpacity(.55)),
          Flexible(
            child: allBugs.isEmpty
                ? Center(child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Text('Belum ada payload tersedia',
                      style: TextStyle(color: theme.muted, fontWeight: FontWeight.w700)),
                  ))
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                    itemCount: allBugs.length,
                    itemBuilder: (ctx, i) {
                      final bug = allBugs[i];
                      final isSelected = selectedBugs.any(
                        (selected) => selected['bug_id'] == bug['bug_id']);
                      final accent = theme.primary;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(19),
                            onTap: () {
                              if (isSelected) {
                                onRemove(bug['bug_id']);
                              } else {
                                onAdd(bug, i);
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
                              decoration: BoxDecoration(
                                color: isSelected ? accent.withOpacity(.105) : theme.background,
                                borderRadius: BorderRadius.circular(19),
                                border: Border.all(
                                  color: isSelected ? accent.withOpacity(.65)
                                      : theme.border.withOpacity(.65),
                                  width: isSelected ? 1.4 : 1,
                                ),
                              ),
                              child: Row(children: [
                                Container(
                                  width: 43, height: 43,
                                  decoration: BoxDecoration(
                                    color: accent.withOpacity(.13),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(Icons.layers_outlined, color: accent, size: 21),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${bug['bug_name'] ?? 'Payload'}',
                                      maxLines: 2, overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: theme.text, fontSize: 12.5,
                                        fontWeight: FontWeight.w900, height: 1.3)),
                                    const SizedBox(height: 4),
                                    Text('${bug['bug_id'] ?? ''}',
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: theme.muted, fontSize: 10.5)),
                                  ],
                                )),
                                const SizedBox(width: 9),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: Container(
                                    key: ValueKey(isSelected),
                                    width: 32, height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected ? accent : theme.card,
                                      border: Border.all(color: isSelected ? accent
                                          : theme.border.withOpacity(.8)),
                                    ),
                                    child: Icon(isSelected ? Icons.check_rounded
                                        : Icons.add_rounded, size: 19,
                                      color: isSelected ? Colors.white : theme.primary),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Success Bottom Sheet
// ═══════════════════════════════════════════════════════════════════════════════

class _SuccessSheet extends StatelessWidget {
  final String target;
  final int count;
  final int delay;
  final int bugCount;
  final VoidCallback onClose;
  final String role;

  const _SuccessSheet({
    required this.target,
    required this.count,
    required this.delay,
    required this.bugCount,
    required this.onClose,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: theme.border.withOpacity(.55)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.16),
          blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 70, height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF23B88A).withOpacity(.13),
          ),
          child: const Icon(Icons.check_circle_rounded,
            color: Color(0xFF23B88A), size: 40),
        ),
        const SizedBox(height: 16),
        Text('PAYLOAD TERKIRIM', style: TextStyle(
          color: theme.text, fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Sekuens berhasil dikirim',
          style: TextStyle(color: theme.muted, fontSize: 12.5)),
        const SizedBox(height: 19),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.background,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: theme.border.withOpacity(.55)),
          ),
          child: Column(children: [
            _infoRow(Icons.phone_iphone_rounded, 'Target', target),
            _infoRow(Icons.layers_outlined, 'Payload', '$bugCount payload'),
            _infoRow(Icons.repeat_rounded, 'Ulangan', '${count}x'),
            _infoRow(Icons.timer_outlined, 'Interval', '${delay}ms'),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onClose,
            style: FilledButton.styleFrom(
              backgroundColor: theme.primary, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            child: const Text('SELESAI', style: TextStyle(
              fontWeight: FontWeight.w900, letterSpacing: .7)),
          ),
        ),
        const SizedBox(height: 13),
        Text('© ${_roleDisplayName(role)} • Custom Payload',
          style: TextStyle(color: theme.muted, fontSize: 10)),
      ]),
    );
  }


  Widget _infoRow(dynamic icon, String label, String value) {
    final theme = AppThemeController.current;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        Icon(icon, color: theme.primary, size: 17),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(
          color: theme.muted, fontSize: 12, fontWeight: FontWeight.w700))),
        Flexible(child: Text(value, textAlign: TextAlign.end,
          maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: theme.text, fontSize: 12,
            fontWeight: FontWeight.w800))),
      ]),
    );
  }
}