import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/theme/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../api_config.dart';

// ─── X-ONXY THEME COLORS (SAMA PERSIS DENGAN DASHBOARD PAGE) ────────────────
class RiwayatTheme {
  // ─── WARNA DARI DASHBOARD_PAGE.DART ──────────────────────────────
  static Color bg = AppThemeController.current.background;  // biru muda lembut
  static Color card = AppThemeController.current.card;  // putih
  static Color cardAlt = Color(0xFFF0F7FF);  // biru sangat pucat
  static Color border = AppThemeController.current.accentBlue;  // biru cerah
  static Color red = AppThemeController.current.primary;  // biru tua — WARNA UTAMA
  static Color cyan = AppThemeController.current.primary;
  static Color green = AppThemeController.current.primary;
  static Color pink = AppThemeController.current.primary;
  static Color orange = AppThemeController.current.primary;
  static Color blue = AppThemeController.current.primary;
  static Color purple = AppThemeController.current.primary;
  static Color yellow = AppThemeController.current.primary;
  static Color white = AppThemeController.current.card;
  static Color white54 = AppThemeController.current.muted;
  static Color white24 = AppThemeController.current.muted.withOpacity(.45);
  static Color liveBlue = AppThemeController.current.primary;
  static Color liveRed = AppThemeController.current.primary;
  static Color liveYellow = AppThemeController.current.primary;

  // ─── ALIAS UNTUK KONSISTENSI ──────────────────────────────────────
  static Color surface = AppThemeController.current.surface;  // putih
  static Color surface2 = Color(0xFFF0F7FF);  // biru pucat
  static Color surface3 = Color(0xFFE3F0FF);  // biru lebih pucat
  static Color cardDark = Color(0xFFF5F9FF);  // putih kebiruan
  
  static Color accent1 = AppThemeController.current.primary;  // biru tua
  static Color accent2 = AppThemeController.current.accentBlue;  // biru cerah
  static Color accent3 = AppThemeController.current.primary;  // biru tua
  static Color success = AppThemeController.current.primary;  // biru tua (dulu hijau)
  static Color warning = AppThemeController.current.primary;  // biru tua (dulu oranye)
  static Color error = AppThemeController.current.primary;  // biru tua (dulu merah)
  
  static Color textPrimary = AppThemeController.current.text;  // hitam
  static Color textSecondary = Color(0xFF3D6080);  // biru gelap
  static Color textMuted = AppThemeController.current.muted;  // abu-abu biru
  
  static Color shadow = AppThemeController.current.muted.withOpacity(.50);
  static Color shadowHeavy = AppThemeController.current.muted;
  
  // ─── ALIAS UNTUK KOMPATIBILITAS ──────────────────────────────────
  static Color primaryCyan = red;
  static Color accentCyan = border;
  static Color lightCyan = border;
  static Color primaryWhite = white;
  static Color accentGrey = textMuted;
  static Color cardGlass = surface2;
  static Color borderGlass = border;
  static Color bgDark = bg;
}

class RiwayatPage extends StatefulWidget {
  final String sessionKey;
  final String role;

  const RiwayatPage({
    super.key,
    required this.sessionKey,
    required this.role,
  });

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  // ─── WARNA X-ONXY THEME ──────────────────────────────────────────────
  final Color bgDark = RiwayatTheme.bg;
  final Color primaryCyan = RiwayatTheme.red;
  final Color accentCyan = RiwayatTheme.border;
  final Color lightCyan = RiwayatTheme.border;
  final Color primaryWhite = RiwayatTheme.textPrimary;
  final Color accentGrey = RiwayatTheme.textMuted;
  final Color cardGlass = RiwayatTheme.surface2;
  final Color borderGlass = RiwayatTheme.border;

  List<ActivityModel> activities = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/getMyActivity?key=${widget.sessionKey}'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['valid']) {
          List<dynamic> rawList = data['activities'];

          setState(() {
            activities = rawList.map((item) {
              return ActivityModel(
                type: item['type'] ?? 'system',
                title: item['title'] ?? 'Aktivitas',
                description: item['description'] ?? '-',
                timestamp: DateTime.fromMillisecondsSinceEpoch(
                    item['timestamp'] ?? DateTime.now().millisecondsSinceEpoch
                ),
              );
            }).toList();
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
        }
      } else {
        print("Server Error: ${response.statusCode}");
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("Error fetching history: $e");
      setState(() => isLoading = false);
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          "Riwayat Aktivitas",
          style: TextStyle(
            color: RiwayatTheme.textPrimary,
            fontFamily: 'Astral',
            fontWeight: FontWeight.bold,
            fontSize: 18,
            letterSpacing: 1,
            shadows: [
              Shadow(
                color: RiwayatTheme.red.withOpacity(0.3),
                blurRadius: 10,
              ),
            ],
          ),
        ),
        backgroundColor: RiwayatTheme.card,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: RiwayatTheme.red),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, RiwayatTheme.red, Colors.transparent],
              ),
            ),
          ),
        ),
      ),
      body: NebulaPageBody(child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              RiwayatTheme.bg,
              RiwayatTheme.red.withOpacity(0.05),
              RiwayatTheme.bg,
            ],
          ),
        ),
        child: isLoading
            ? Center(
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [RiwayatTheme.red, RiwayatTheme.border],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: RiwayatTheme.red.withOpacity(0.2),
                        blurRadius: 20,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              )
            : activities.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: RiwayatTheme.surface2,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: RiwayatTheme.border.withOpacity(0.2),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        Icons.history_toggle_off,
                        size: 56,
                        color: accentGrey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Belum ada aktivitas",
                      style: TextStyle(
                        color: RiwayatTheme.textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Astral',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Pastikan server aktif",
                      style: TextStyle(
                        color: RiwayatTheme.textMuted,
                        fontSize: 12,
                        fontFamily: 'Astral',
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadActivities,
                color: RiwayatTheme.border,
                backgroundColor: RiwayatTheme.card,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: activities.length,
                  itemBuilder: (context, index) {
                    final activity = activities[index];
                    return _buildActivityCard(activity);
                  },
                ),
              ),
      )),
    );
  }

  Widget _buildActivityCard(ActivityModel activity) {
    Color iconColor;
    IconData iconData;
    String typeLabel;

    switch (activity.type) {
      case 'login':
        iconColor = RiwayatTheme.success;
        iconData = Icons.login_rounded;
        typeLabel = "LOGIN";
        break;
      case 'bug':
        iconColor = RiwayatTheme.orange;
        iconData = Icons.bug_report_outlined;
        typeLabel = "ATTACK";
        break;
      case 'create':
        iconColor = RiwayatTheme.border;
        iconData = Icons.person_add_alt_1_rounded;
        typeLabel = "ACCOUNT";
        break;
      default:
        iconColor = RiwayatTheme.textMuted;
        iconData = Icons.info_outline;
        typeLabel = "SYSTEM";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RiwayatTheme.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: RiwayatTheme.border.withOpacity(0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: RiwayatTheme.shadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: RiwayatTheme.red.withOpacity(0.04),
            blurRadius: 20,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: iconColor.withOpacity(0.15),
                width: 1,
              ),
            ),
            child: Icon(iconData, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        activity.title,
                        style: TextStyle(
                          color: RiwayatTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Astral',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: RiwayatTheme.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: RiwayatTheme.border.withOpacity(0.15),
                        ),
                      ),
                      child: Text(
                        typeLabel,
                        style: TextStyle(
                          color: RiwayatTheme.border,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          fontFamily: 'Astral',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  activity.description,
                  style: TextStyle(
                    color: RiwayatTheme.textSecondary,
                    fontSize: 13,
                    fontFamily: 'Astral',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 12,
                      color: RiwayatTheme.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(activity.timestamp),
                      style: TextStyle(
                        color: RiwayatTheme.textMuted,
                        fontSize: 11,
                        fontFamily: 'Astral',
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
}

class ActivityModel {
  final String type;
  final String title;
  final String description;
  final DateTime timestamp;

  ActivityModel({
    required this.type,
    required this.title,
    required this.description,
    required this.timestamp,
  });
}