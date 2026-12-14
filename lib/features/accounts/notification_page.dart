import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import '../../api_config.dart';
import '../../core/theme/comic_theme.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ROLE HELPERS
// ═══════════════════════════════════════════════════════════════════════════
const String _DEV_ROLE = 'developer';

bool _isDeveloper(String role) => role.toLowerCase() == _DEV_ROLE;

// ═══════════════════════════════════════════════════════════════════════════
// NOTIFICATION MODEL
// ═══════════════════════════════════════════════════════════════════════════
class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String category;
  final String fromUser;
  final String? imageUrl;
  final String? actionUrl;
  final DateTime createdAt;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.fromUser,
    this.imageUrl,
    this.actionUrl,
    required this.createdAt,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notifikasi',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'info',
      fromUser: json['fromUser']?.toString() ?? 'developer',
      imageUrl: json['imageUrl']?.toString(),
      actionUrl: json['actionUrl']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isRead: json['isRead'] == true,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// NOTIFICATION PAGE
// ═══════════════════════════════════════════════════════════════════════════
class NotificationPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;
  const NotificationPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<NotificationModel> _notifications = [];
  bool _loading = true;
  String _filterCategory = 'all';
  Timer? _pollTimer;
  final Set<String> _deletedIds = {};

  bool get _isDev => _isDeveloper(widget.role);

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _loadNotifications(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════
  // LOAD NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════
  Future<void> _loadNotifications({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);

    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/notifications/list?key=${widget.sessionKey}'),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          final list = List<dynamic>.from(data['notifications'] ?? []);
          final notifs = list
              .map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e)))
              .where((n) => !_deletedIds.contains(n.id))
              .toList();

          notifs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          setState(() {
            _notifications = notifs;
            _loading = false;
          });
        } else {
          if (mounted) setState(() => _loading = false);
        }
      } else {
        if (mounted && !silent) setState(() => _loading = false);
      }
    } catch (e) {
      debugPrint('❌ Notification load error: $e');
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // MARK AS READ
  // ═══════════════════════════════════════════════════════════════════════
  Future<void> _markAsRead(NotificationModel notif) async {
    if (notif.isRead) return;
    setState(() => notif.isRead = true);

    try {
      await http.post(
        Uri.parse('$baseUrl/api/notifications/read?key=${widget.sessionKey}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': notif.id}),
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('❌ Mark read error: $e');
    }
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      for (var n in _notifications) {
        n.isRead = true;
      }
    });

    try {
      await http.post(
        Uri.parse('$baseUrl/api/notifications/read-all?key=${widget.sessionKey}'),
      ).timeout(const Duration(seconds: 5));
      _showSnack('✅ Semua notif ditandai sudah dibaca', kComicGreen);
    } catch (e) {
      debugPrint('❌ Mark all read error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DELETE NOTIFICATION (hanya developer)
  // ═══════════════════════════════════════════════════════════════════════
  Future<void> _deleteNotification(NotificationModel notif) async {
    if (!_isDev) {
      _showSnack('❌ Hanya Developer yang bisa hapus notif', kComicRed);
      return;
    }

    setState(() {
      _deletedIds.add(notif.id);
      _notifications.removeWhere((n) => n.id == notif.id);
    });

    try {
      await http.delete(
        Uri.parse('$baseUrl/api/notifications/delete?key=${widget.sessionKey}&id=${notif.id}'),
      ).timeout(const Duration(seconds: 5));
      _showSnack('🗑️ Notif dihapus', kComicRed);
    } catch (e) {
      debugPrint('❌ Delete error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SEND NOTIFICATION (hanya developer)
  // ═══════════════════════════════════════════════════════════════════════
  void _openSendDialog() {
    if (!_isDev) {
      _showSnack('❌ Hanya Developer yang bisa kirim notif', kComicRed);
      return;
    }

    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    final imgCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    String selectedCat = 'info';
    bool isSending = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: kComicCream,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: kComicBlack, width: 3),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 14,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Grabber
                Center(
                  child: Container(
                    width: 40, height: 5,
                    decoration: BoxDecoration(
                      color: kComicBlack,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Title
                Row(children: [
                  Icon(Icons.campaign_rounded, color: kComicRed, size: 22),
                  const SizedBox(width: 8),
                  Text('KIRIM NOTIFIKASI', style: TextStyle(
                    fontFamily: 'Astral',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                    letterSpacing: 1,
                  )),
                ]),
                const SizedBox(height: 6),
                Text('Dikirim oleh: ${widget.username} · Developer',
                  style: TextStyle(
                    fontFamily: 'Astral',
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withOpacity(0.6),
                  )),
                const SizedBox(height: 16),

                // Category picker
                Text('KATEGORI', style: TextStyle(
                  fontFamily: 'Astral',
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1.2,
                )),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _catChip('info', 'INFO', kComicGreen, selectedCat, (v) =>
                    setSheetState(() => selectedCat = v)),
                  _catChip('warning', 'PERINGATAN', kComicOrange, selectedCat, (v) =>
                    setSheetState(() => selectedCat = v)),
                  _catChip('update', 'UPDATE', kComicBlue, selectedCat, (v) =>
                    setSheetState(() => selectedCat = v)),
                  _catChip('urgent', 'PENTING', kComicRed, selectedCat, (v) =>
                    setSheetState(() => selectedCat = v)),
                ]),
                const SizedBox(height: 16),

                // Title input
                _inputField(titleCtrl, 'Judul Notifikasi', 'Contoh: Update Server'),
                const SizedBox(height: 10),

                // Message input
                _inputField(msgCtrl, 'Isi Pesan', 'Tulis pesan lengkap...', maxLines: 4),
                const SizedBox(height: 10),

                // Image URL (optional)
                _inputField(imgCtrl, 'URL Gambar (opsional)', 'https://...'),
                const SizedBox(height: 10),

                // Action URL (optional)
                _inputField(urlCtrl, 'URL Aksi (opsional)', 'https://...'),
                const SizedBox(height: 20),

                // Send button
                GestureDetector(
                  onTap: isSending ? null : () async {
                    if (titleCtrl.text.trim().isEmpty ||
                        msgCtrl.text.trim().isEmpty) {
                      _showSnack('❌ Judul & pesan wajib diisi!', kComicRed);
                      return;
                    }

                    setSheetState(() => isSending = true);

                    final ok = await _sendNotification(
                      title: titleCtrl.text.trim(),
                      message: msgCtrl.text.trim(),
                      category: selectedCat,
                      imageUrl: imgCtrl.text.trim(),
                      actionUrl: urlCtrl.text.trim(),
                    );

                    if (mounted) {
                      Navigator.pop(ctx);
                      if (ok) {
                        _showSnack('✅ Notif berhasil dikirim ke semua user!', kComicGreen);
                        _loadNotifications();
                      } else {
                        _showSnack('❌ Gagal kirim notif', kComicRed);
                      }
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    decoration: comicBox(
                      bg: isSending ? AppThemeController.current.muted : kComicRed,
                      borderWidth: 2.5,
                      shadowOffset: kShadowMd,
                      radius: kRadiusLg,
                    ),
                    child: Center(
                      child: isSending
                        ? SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.send_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Text('KIRIM KE SEMUA USER', style: TextStyle(
                                fontFamily: 'Astral',
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              )),
                            ],
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _sendNotification({
    required String title,
    required String message,
    required String category,
    required String imageUrl,
    required String actionUrl,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/notifications/send?key=${widget.sessionKey}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'message': message,
          'category': category,
          'imageUrl': imageUrl.isEmpty ? null : imageUrl,
          'actionUrl': actionUrl.isEmpty ? null : actionUrl,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body);
      return data['valid'] == true || data['success'] == true;
    } catch (e) {
      debugPrint('❌ Send notif error: $e');
      return false;
    }
  }

  Widget _catChip(String key, String label, Color color, String selected,
      Function(String) onPick) {
    final active = selected == key;
    return GestureDetector(
      onTap: () => onPick(key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: comicBox(
          bg: active ? color : kComicCream2,
          borderWidth: 2,
          shadowOffset: active ? 2 : 1,
          radius: kRadiusPill,
        ),
        child: Text(label, style: TextStyle(
          fontFamily: 'Astral',
          color: active || AppThemeHelper.isDarkComicTheme ? Colors.white : kComicBlack,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        )),
      ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String label, String hint,
      {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: TextStyle(
        fontFamily: 'Astral',
        fontSize: 13,
        fontWeight: FontWeight.w900,
        color: Colors.white,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(
          fontFamily: 'Astral',
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
        hintStyle: TextStyle(
          fontFamily: 'Astral',
          fontSize: 11,
          color: Colors.white.withOpacity(0.4),
        ),
        filled: true,
        fillColor: kComicCream2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          borderSide: BorderSide(color: kComicRed, width: 3),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // SHOW DETAIL
  // ═══════════════════════════════════════════════════════════════════════
  void _showDetail(NotificationModel notif) {
    _markAsRead(notif);

    showModalBottomSheet(
      context: context,
      backgroundColor: kComicCream,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: kComicBlack, width: 3),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, sc) => Column(children: [
          Container(
            height: 5, width: 40,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: kComicBlack,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Expanded(
            child: ListView(
              controller: sc,
              padding: const EdgeInsets.all(20),
              children: [
                Row(children: [
                  _categoryIcon(notif.category),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: comicBox(
                      bg: _categoryColor(notif.category),
                      borderWidth: 2,
                      shadowOffset: 2,
                      radius: kRadiusPill,
                    ),
                    child: Text(
                      notif.category.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Astral',
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Text(
                  notif.title,
                  style: TextStyle(
                    fontFamily: 'Astral',
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.person_rounded, color: kComicBlue, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    '@${notif.fromUser}',
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: kComicBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatTime(notif.createdAt),
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Container(height: 2, color: kComicBlack),
                const SizedBox(height: 16),

                // Image
                if (notif.imageUrl != null && notif.imageUrl!.isNotEmpty) ...[
                  Container(
                    decoration: comicBox(
                      bg: kComicCream2,
                      borderWidth: 2.5,
                      shadowOffset: kShadowSm,
                      radius: kRadiusMd,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(kRadiusMd - 2.5),
                      child: Image.network(
                        notif.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 150,
                          color: comicCanvas,
                          child: Center(
                            child: Icon(Icons.broken_image_rounded,
                              color: Colors.white.withOpacity(0.4), size: 40),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Message
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: comicBox(
                    bg: kComicCream2,
                    borderWidth: 2.5,
                    shadowOffset: kShadowSm,
                    radius: kRadiusMd,
                  ),
                  child: SelectableText(
                    notif.message,
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      height: 1.7,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Action URL
                if (notif.actionUrl != null && notif.actionUrl!.isNotEmpty) ...[
                  GestureDetector(
                    onTap: () => launchUrl(
                      Uri.parse(notif.actionUrl!),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: comicBox(
                        bg: kComicBlue,
                        borderWidth: 2.5,
                        shadowOffset: kShadowMd,
                        radius: kRadiusMd,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.open_in_new_rounded,
                            color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'BUKA LINK',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Delete (hanya dev)
                if (_isDev)
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _deleteNotification(notif);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: comicBox(
                        bg: kComicRed,
                        borderWidth: 2.5,
                        shadowOffset: kShadowMd,
                        radius: kRadiusMd,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_rounded,
                            color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'HAPUS NOTIF',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  void _showSnack(String msg, Color c) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: TextStyle(
        fontFamily: 'Astral',
        fontWeight: FontWeight.w900,
        color: Colors.white,
      )),
      backgroundColor: c,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        side: BorderSide(color: kComicBlack, width: 2.5),
      ),
    ));
  }

  // ═══════════════════════════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════════════════════════
  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'urgent':  return kComicRed;
      case 'warning': return kComicOrange;
      case 'update':  return kComicBlue;
      case 'info':
      default:        return kComicGreen;
    }
  }

  IconData _categoryIconData(String category) {
    switch (category.toLowerCase()) {
      case 'urgent':  return Icons.priority_high_rounded;
      case 'warning': return Icons.warning_rounded;
      case 'update':  return Icons.system_update_rounded;
      case 'info':
      default:        return Icons.info_rounded;
    }
  }

  Widget _categoryIcon(String category) {
    final color = _categoryColor(category);
    return Container(
      width: 40, height: 40,
      decoration: comicCircle(
        bg: color,
        borderWidth: 2.5,
        shadowOffset: kShadowSm,
      ),
      child: Icon(
        _categoryIconData(category),
        color: Colors.white,
        size: 20,
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inSeconds < 60) return '${diff.inSeconds}s lalu';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    if (diff.inDays < 7) return '${diff.inDays}h lalu';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  List<NotificationModel> get _filtered {
    if (_filterCategory == 'all') return _notifications;
    return _notifications.where((n) => n.category == _filterCategory).toList();
  }

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  // ═══════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: NebulaPageBody(child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 10),
            _buildFilterTabs(),
            const SizedBox(height: 10),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(color: kComicRed))
                  : filtered.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: () => _loadNotifications(),
                          color: kComicRed,
                          backgroundColor: kComicCream,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (ctx, i) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildNotificationCard(filtered[i]),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      )),
      // FAB - hanya untuk developer
      floatingActionButton: _isDev
          ? GestureDetector(
              onTap: _openSendDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: comicBox(
                  bg: kComicRed,
                  borderWidth: 2.5,
                  shadowOffset: kShadowLg,
                  radius: kRadiusPill,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 6),
                  Text('KIRIM', style: TextStyle(
                    fontFamily: 'Astral',
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  )),
                ]),
              ),
            )
          : null,
    );
  }

  // ─── HEADER ─────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: comicSurface,
        border: Border(bottom: BorderSide(color: kComicBlack, width: 3)),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: kComicRed,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kComicBlack, width: 2.5),
              boxShadow: [
                BoxShadow(color: kComicBlack, offset: const Offset(3, 3), blurRadius: 0),
              ],
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text('NOTIFIKASI', style: TextStyle(
                  fontFamily: 'Astral',
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  letterSpacing: 1,
                  color: Colors.white,
                )),
                if (_unreadCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                    decoration: comicBox(
                      bg: kComicRed,
                      borderWidth: 2,
                      shadowOffset: 2,
                      radius: kRadiusPill,
                    ),
                    child: Text('$_unreadCount', style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    )),
                  ),
                ],
              ]),
              Text(
                _isDev
                  ? 'Mode Developer · ${_notifications.length} notif'
                  : '${_notifications.length} notif untuk kamu',
                style: TextStyle(
                  fontFamily: 'Astral',
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.6),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        if (_unreadCount > 0)
          GestureDetector(
            onTap: _markAllAsRead,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
              decoration: comicBox(
                bg: kComicGreen,
                borderWidth: 2,
                shadowOffset: 2,
                radius: kRadiusMd,
              ),
              child: Row(children: [
                Icon(Icons.done_all_rounded,
                  color: Colors.white, size: 14),
                const SizedBox(width: 4),
                Text('BACA', style: TextStyle(
                  fontFamily: 'Astral',
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                )),
              ]),
            ),
          ),
      ]),
    );
  }

  // ─── FILTER TABS ────────────────────────────────────────────────────
  Widget _buildFilterTabs() {
    final categories = [
      {'key': 'all', 'label': 'SEMUA', 'icon': Icons.apps_rounded},
      {'key': 'urgent', 'label': 'PENTING', 'icon': Icons.priority_high_rounded},
      {'key': 'warning', 'label': 'PERINGATAN', 'icon': Icons.warning_rounded},
      {'key': 'update', 'label': 'UPDATE', 'icon': Icons.system_update_rounded},
      {'key': 'info', 'label': 'INFO', 'icon': Icons.info_rounded},
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final cat = categories[i];
          final key = cat['key'] as String;
          final isActive = _filterCategory == key;
          return GestureDetector(
            onTap: () => setState(() => _filterCategory = key),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
              decoration: comicBox(
                bg: isActive ? kComicRed : kComicCream,
                borderWidth: 2.5,
                shadowOffset: isActive ? kShadowSm : 2,
                radius: kRadiusPill,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  cat['icon'] as IconData,
                  color: isActive || AppThemeHelper.isDarkComicTheme ? Colors.white : kComicBlack,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  cat['label'] as String,
                  style: TextStyle(
                    fontFamily: 'Astral',
                    color: isActive || AppThemeHelper.isDarkComicTheme ? Colors.white : kComicBlack,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  // ─── NOTIFICATION CARD ──────────────────────────────────────────────
  Widget _buildNotificationCard(NotificationModel notif) {
    final color = _categoryColor(notif.category);

    return GestureDetector(
      onTap: () => _showDetail(notif),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: comicBox(
          bg: kComicCream,
          borderWidth: 2.5,
          shadowOffset: notif.isRead ? 2 : kShadowMd,
          radius: kRadiusLg,
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _categoryIcon(notif.category),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      notif.title,
                      style: TextStyle(
                        fontFamily: 'Astral',
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!notif.isRead) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 4),
                Text(
                  notif.message,
                  style: TextStyle(
                    fontFamily: 'Astral',
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    height: 1.5,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                    decoration: comicBox(
                      bg: color,
                      borderWidth: 1.5,
                      shadowOffset: 1,
                      radius: kRadiusSm,
                    ),
                    child: Text(
                      notif.category.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Astral',
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.person_rounded,
                    color: kComicBlue, size: 10),
                  const SizedBox(width: 3),
                  Text('@${notif.fromUser}',
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: kComicBlue,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    )),
                  const Spacer(),
                  Text(_formatTime(notif.createdAt),
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    )),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  // ─── EMPTY STATE ────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: comicCircle(
              bg: kComicCream,
              borderWidth: 3,
              shadowOffset: kShadowMd,
            ),
            child: Icon(Icons.notifications_off_rounded,
              color: Colors.white.withOpacity(0.4), size: 48),
          ),
          const SizedBox(height: 18),
          Text('BELUM ADA NOTIFIKASI', style: TextStyle(
            fontFamily: 'Astral',
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          )),
          const SizedBox(height: 6),
          Text('Notif dari Developer akan muncul di sini',
            style: TextStyle(
              fontFamily: 'Astral',
              color: Colors.white.withOpacity(0.6),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            )),
        ],
      ),
    );
  }
}