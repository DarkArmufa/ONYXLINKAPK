import '../../core/config/xonxy_role_labels.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import '../../api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../auth/change_password_page.dart';
import '../../core/theme/app_theme.dart';

// ─── X-ONXY THEME ─────────────────────────────────────────────────────
class _C {
  static Color bg = AppThemeController.current.background;
  static Color surface = AppThemeController.current.surface;
  static Color card = AppThemeController.current.card;
  static Color cardInner = Color(0xFF202531);
  static Color border = Color(0xFF191919);
  static Color borderLit = Color(0xFF191919);
  static Color steel = AppThemeController.current.accentRed;
  static Color blueMid = AppThemeController.current.accentRed;
  static Color blueLight = AppThemeController.current.accentOrange;
  static Color chrome = AppThemeController.current.accentOrange;
  static Color frost = AppThemeController.current.accentOrange;
  static Color red = AppThemeController.current.accentRed;
  static Color amber = AppThemeController.current.accentOrange;
  static Color green = AppThemeController.current.accentGreen;
  static Color purple = AppThemeController.current.accentRed;
  static Color pink = Color(0xFFE91E63);
  static Color teal = Color(0xFF14B8A6);
  static Color blue = AppThemeController.current.accentRed;
  static Color text = AppThemeController.current.text;
  static Color textSub = AppThemeController.current.text;
  static Color textDim = AppThemeController.current.muted;
  static Color white = AppThemeController.current.card;
}

class ProfilePage extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;

  const ProfilePage({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.sessionKey,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  File? _profileImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfileImage();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _requestTelegramCode();
    });
  }

  Future<void> _loadProfileImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final imagePath = prefs.getString('profile_image_${widget.username}');
      if (imagePath != null && imagePath.isNotEmpty) {
        final file = File(imagePath);
        if (await file.exists()) {
          setState(() {
            _profileImage = file;
          });
        }
      }
    } catch (e) {
      debugPrint("Error loading profile image: $e");
    }
  }

  String _censorText(String text, {bool isPassword = false}) {
    if (text.isEmpty) return "N/A";
    if (isPassword) return "••••••••";
    if (text.length <= 2) return "${text.substring(0, 1)}••";
    return "${text.substring(0, 2)}${'•' * (text.length - 2)}";
  }

  // OTP hanya diminta oleh sesi APK yang sudah login dan berlaku 5 menit.
  // Jangan simpan kode ini di SharedPreferences atau menulisnya ke log.
  String? _telegramCode;
  String? _telegramCommand;
  DateTime? _telegramCodeExpires;
  Timer? _telegramExpiryTimer;
  bool _telegramLinked = false;
  bool _telegramRequesting = false;
  String? _telegramError;

  bool get _telegramCodeValid => _telegramCode != null &&
      _telegramCodeExpires != null && DateTime.now().isBefore(_telegramCodeExpires!);

  @override
  void dispose() {
    _telegramExpiryTimer?.cancel();
    super.dispose();
  }

  Future<void> _requestTelegramCode() async {
    if (_telegramRequesting) return;
    _telegramExpiryTimer?.cancel();
    setState(() {
      _telegramRequesting = true;
      _telegramError = null;
      _telegramCode = null;
      _telegramCommand = null;
      _telegramCodeExpires = null;
    });
    try {
      final response = await http.post(
        Uri.parse('$apiBaseUrl/api/telegram-link/request'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'key': widget.sessionKey, 'username': widget.username}),
      ).timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || response.statusCode != 200 || decoded['valid'] != true) {
        throw Exception(decoded is Map ? (decoded['message'] ?? 'Gagal membuat kode') : 'Respons API tidak sesuai');
      }
      if (!mounted) return;
      final linked = decoded['linked'] == true;
      final code = (decoded['code'] ?? '').toString();
      final command = (decoded['command'] ?? '').toString();
      if (!linked && (!RegExp(r'^[A-Z2-9]{8}$').hasMatch(code) ||
          command != '/login ${widget.username} $code')) {
        throw const FormatException('API tidak memberikan kode verifikasi yang valid');
      }
      final ttl = decoded['ttlSeconds'] is num ? (decoded['ttlSeconds'] as num).toInt() : 300;
      if (!mounted) return;
      setState(() {
        _telegramLinked = linked;
        if (!linked) {
          _telegramCode = code;
          _telegramCommand = command;
          _telegramCodeExpires = DateTime.now().add(Duration(seconds: ttl.clamp(1, 300).toInt()));
        }
      });
      if (!linked) {
        _telegramExpiryTimer = Timer(Duration(seconds: ttl.clamp(1, 300).toInt()), () {
          if (!mounted) return;
          setState(() {
            _telegramCode = null;
            _telegramCommand = null;
            _telegramCodeExpires = null;
            _telegramError = 'Kode kedaluwarsa. Buat kode baru untuk menghubungkan Telegram.';
          });
        });
      }
    } catch (error) {
      if (mounted) setState(() => _telegramError =
          'Gagal meminta kode. Periksa koneksi API dan sesi login. ($error)');
    } finally {
      if (mounted) setState(() => _telegramRequesting = false);
    }
  }

  Future<void> _copyTelegram(String value, String label) async {
    if (!_telegramCodeValid) {
      setState(() {
        _telegramCode = null;
        _telegramCommand = null;
        _telegramCodeExpires = null;
        _telegramError = 'Kode sudah kedaluwarsa. Buat kode baru.';
      });
      return;
    }
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$label berhasil disalin'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Widget _telegramVerificationCard() {
    final nebula = AppThemeHelper.isNebulaTheme;
    final Color mainColor = AppThemeController.current.primary;
    final textColor = nebula ? Colors.white : _C.text;
    final subColor = nebula ? const Color(0xFFB8C9E8) : _C.textSub;
    final valid = _telegramCodeValid;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: nebula ? NebulaHoloDecor.panel(radius: 18, vivid: true) : BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: mainColor.withOpacity(.55)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.telegram_rounded, color: mainColor),
          const SizedBox(width: 10),
          Expanded(child: Text('VERIFIKASI TELEGRAM', style: TextStyle(
            color: textColor, fontWeight: FontWeight.w900, fontSize: 14))),
        ]),
        const SizedBox(height: 10),
        Text(_telegramLinked
          ? 'Akun ini sudah tertaut ke Telegram. Gunakan /login ${widget.username} di bot privat.'
          : 'Buat kode dari akun APK ini, lalu kirim /login username KODE ke chat privat bot. Kode hanya berlaku 5 menit dan sekali pakai.',
          style: TextStyle(color: subColor, fontSize: 12, height: 1.5)),
        if (_telegramError != null) ...[
          const SizedBox(height: 10),
          Text(_telegramError!, style: TextStyle(color: _C.red, fontSize: 12)),
        ],
        if (valid && !_telegramLinked) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: nebula ? const Color(0xFF0C1734) : const Color(0xFFFFF7E3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: mainColor.withOpacity(.5)),
            ),
            child: Column(children: [
              Text('KODE TAUTAN', style: TextStyle(color: subColor, fontSize: 11,
                fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              SelectableText(_telegramCode!, style: TextStyle(color: nebula ? Colors.white : _C.text,
                fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 2.5,
                fontFamily: 'monospace')),
              const SizedBox(height: 6),
              Text('Berlaku 5 menit • Rahasiakan kode ini',
                style: TextStyle(color: subColor, fontSize: 11)),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _copyTelegram(_telegramCode!, 'Kode'),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('SALIN KODE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(foregroundColor: mainColor,
                side: BorderSide(color: mainColor)),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _copyTelegram(_telegramCommand!, 'Perintah /login'),
              icon: const Icon(Icons.content_copy_rounded, size: 16),
              label: const Text('SALIN /LOGIN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(foregroundColor: mainColor,
                side: BorderSide(color: mainColor)),
            )),
          ]),
          const SizedBox(height: 6),
          SelectableText(_telegramCommand!, style: TextStyle(color: textColor,
            fontFamily: 'monospace', fontSize: 12)),
        ],
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: ElevatedButton.icon(
          onPressed: _telegramRequesting ? null : _requestTelegramCode,
          icon: _telegramRequesting
            ? const SizedBox(height: 17, width: 17, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(_telegramLinked ? Icons.refresh_rounded : Icons.key_rounded),
          label: Text(_telegramRequesting ? 'MEMINTA KODE...' :
            _telegramLinked ? 'CEK STATUS TAUTAN' :
            valid ? 'BUAT KODE BARU' : 'BUAT KODE TELEGRAM'),
          style: ElevatedButton.styleFrom(backgroundColor: mainColor, foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        )),
      ]),
    );
  }

  Future<void> _showImageSourceDialog() {
    return showModalBottomSheet(
      context: context,
      backgroundColor: _C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt, color: _C.blueMid),
              title: Text("Kamera", style: TextStyle(color: _C.text, fontFamily: 'Astral')),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library, color: _C.blueMid),
              title: Text("Galeri", style: TextStyle(color: _C.text, fontFamily: 'Astral')),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: _C.red),
              title: Text("Hapus Foto", style: TextStyle(color: _C.red, fontFamily: 'Astral')),
              onTap: () {
                Navigator.pop(context);
                _deleteProfileImage();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        final File imageFile = File(pickedFile.path);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profile_image_${widget.username}', imageFile.path);
        setState(() {
          _profileImage = imageFile;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Profil berhasil diperbarui', style: TextStyle(fontFamily: 'Astral')),
              backgroundColor: _C.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e', style: const TextStyle(fontFamily: 'Astral')),
            backgroundColor: _C.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _deleteProfileImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('profile_image_${widget.username}');
      setState(() {
        _profileImage = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('🗑️ Foto profil dihapus', style: TextStyle(fontFamily: 'Astral')),
            backgroundColor: _C.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error deleting image: $e");
    }
  }

  String _getRoleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'developer': return '💻';
      case 'founder':   return '👑';
      case 'kingz':     return '👑';
      case 'high owner':return '🔥';
      case 'owner':     return '👑';
      case 'tk':        return '🛡️';
      case 'admin_atas':
      case 'admin':     return '🛡️';
      case 'reseller':  return '🛒';
      case 'vip':       return '💎';
      case 'member':    return '👤';
      default:          return '👤';
    }
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'developer': return AppThemeController.current.primary;
      case 'moderator': return AppThemeController.current.primary;
      case 'admin_atas': return AppThemeController.current.primary;
      case 'high_admin': return AppThemeController.current.primary;
    case 'mafia': return AppThemeController.current.primary;
      case 'staff': return AppThemeController.current.primary;
      case 'founder':   return AppThemeController.current.primary;
      case 'kingz':     return AppThemeController.current.primary;
      case 'high owner':return AppThemeController.current.primary;
      case 'owner':     return AppThemeController.current.primary;
      case 'tk':        return AppThemeController.current.primary;
      case 'admin':     return AppThemeController.current.primary;
      case 'reseller':  return AppThemeController.current.primary;
      case 'vip':       return AppThemeController.current.primary;
      case 'member':    return AppThemeController.current.primary;
      default:          return _C.blueMid;
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = _getRoleColor(widget.role);
    final roleIcon = _getRoleIcon(widget.role);

    final nebula = AppThemeHelper.isNebulaTheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: AppThemeHelper.isNebulaTheme
          ? AppThemeController.current.card : _C.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded,
            color: AppThemeHelper.isNebulaTheme ? AppThemeController.current.primary : _C.blueMid, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "PROFILE",
          style: TextStyle(
            color: _C.text,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 16,
            fontFamily: 'Astral',
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded,
              color: AppThemeHelper.isNebulaTheme ? AppThemeController.current.primary : _C.blueMid, size: 20),
            onPressed: () {
              setState(() {});
            },
          ),
        ],
      ),
      body: NebulaPageBody(dark: true, child: Container(
        decoration: nebula ? null : BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_C.bg, _C.surface, _C.bg],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              if (nebula)
                const NebulaModuleHeader(
                  code: 'X-ONXY  /  04',
                  title: 'Profil',
                  detail: 'Identitas dan akses akun',
                ),
              const SizedBox(height: 20),

              // Avatar Section
              Center(
                child: GestureDetector(
                  onTap: _showImageSourceDialog,
                  child: Stack(
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [roleColor, _C.blueMid, _C.blueLight],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: roleColor.withOpacity(0.4),
                              blurRadius: 20,
                              spreadRadius: 2,
                            )
                          ],
                        ),
                        child: ClipOval(
                          child: _profileImage != null
                              ? Image.file(
                                  _profileImage!,
                                  fit: BoxFit.cover,
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      roleIcon,
                                      style: const TextStyle(fontSize: 40),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.username.substring(0, 1).toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Astral',
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _C.blueLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: _C.surface, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: _C.blueLight.withOpacity(0.4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Username & Role
              Text(
                widget.username,
                style: TextStyle(
                  color: nebula ? Colors.white : _C.text,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  fontFamily: 'Astral',
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [roleColor, _C.blueMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_getRoleIcon(widget.role)} ${xonxyRoleDisplay(widget.role).toUpperCase()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    fontFamily: 'Astral',
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Info Cards Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _buildInfoCard(
                    icon: Icons.person_outline_rounded,
                    label: "USERNAME",
                    value: _censorText(widget.username),
                  ),
                  _buildInfoCard(
                    icon: Icons.lock_outline_rounded,
                    label: "PASSWORD",
                    value: _censorText(widget.password, isPassword: true),
                  ),
                  _buildInfoCard(
                    icon: Icons.verified_user_rounded,
                    label: "ROLE",
                    value: xonxyRoleDisplay(widget.role).toUpperCase(),
                    color: roleColor,
                  ),
                  _buildInfoCard(
                    icon: Icons.calendar_today_rounded,
                    label: "EXPIRED",
                    value: widget.expiredDate,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Session Key Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_C.card, _C.cardInner],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _C.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _C.blueMid.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.vpn_key_rounded, color: _C.blueMid, size: 16),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "SESSION KEY",
                          style: TextStyle(
                            color: _C.textSub,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                            fontFamily: 'Astral',
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('📋 Session key copied!', style: TextStyle(fontFamily: 'Astral')),
                                backgroundColor: _C.green,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          },
                          icon: Icon(Icons.copy_rounded, color: _C.textSub, size: 16),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SelectableText(
                      widget.sessionKey,
                      style: TextStyle(
                        color: _C.blueMid,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Kode Telegram tampil langsung di Profil dan dapat disalin.
              _telegramVerificationCard(),
              const SizedBox(height: 18),

              // Change Password Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 20),
                  label: const Text(
                    "CHANGE PASSWORD",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontFamily: 'Astral',
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.blueMid,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChangePasswordPage(
                          sessionKey: widget.sessionKey,
                          username: widget.username,
                          role: widget.role,
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Footer
              Center(
                child: Text(
                  '© ${xonxyRoleDisplay(widget.role).toUpperCase()} • Profile v2.0',
                  style: TextStyle(
                    color: nebula ? const Color(0xFFB8C9E8) : _C.textDim,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontFamily: 'Astral',
                  ),
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppThemeHelper.isNebulaTheme
        ? NebulaHoloDecor.panel(radius: 16, vivid: true)
        : BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.card, _C.cardInner],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (color ?? _C.blueMid).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppThemeHelper.isNebulaTheme
                  ? AppThemeController.current.primary : (color ?? _C.blueMid), size: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: _C.textSub,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              fontFamily: 'Astral',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color ?? _C.text,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Astral',
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}