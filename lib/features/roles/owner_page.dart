import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../api_config.dart';
import '../../core/theme/app_theme.dart';
import '../benefits/setor_akun_role_page.dart';
import 'managed_role_upgrade_page.dart';
import '../../core/config/vip_role_permission.dart';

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
    default:          return AppThemeController.current.primary;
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

class OwnerPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String? userRole;

  const OwnerPage({
    super.key,
    required this.sessionKey,
    required this.username,
    this.userRole,
  });

  @override
  State<OwnerPage> createState() => _OwnerPageState();
}

class _OwnerPageState extends State<OwnerPage> {
  late String sessionKey;
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  // ✅ ROLE OPTIONS berdasarkan role user
  List<String> get roleOptions {
    final role = widget.userRole?.toLowerCase() ?? 'owner';
    if (role == 'owner') {
      return ['member', 'reseller', 'vip', 'admin', 'tk'];
    } else {
      return ['member', 'reseller', 'vip', 'admin'];
    }
  }

  // Role VIP hanya tersedia saat membuat akun bagi Staff, High Admin, Developer.
  List<String> get createRoleOptions => creatableRolesFor(roleOptions, widget.userRole ?? 'owner');

  String selectedRole = 'member';

  int currentPage = 1;
  int itemsPerPage = 25;

  final createUsernameController = TextEditingController();
  final createPasswordController = TextEditingController();
  final deleteController = TextEditingController();
  final editUsernameController = TextEditingController();

  // ✅ DURASI OPTIONS
  final List<Map<String, dynamic>> durationOptions = [
    {'label': '1 Hari', 'value': '1'},
    {'label': '7 Hari', 'value': '7'},
    {'label': '1 Bulan', 'value': '30'},
    {'label': 'Permanen ♾️', 'value': '9999999'},
  ];
  String selectedDuration = '7';
  String selectedEditDuration = '7';

  String newUserRole = 'member';
  bool isLoading = false;

  // ─── X-ONXY THEME (SESUAI DASHBOARD) ──────────────────────────────────────
  Color get bgDark => AppThemeController.current.background;
  Color get primaryBlue => AppThemeController.current.primary;
  Color get accentBlue => AppThemeController.current.secondary;
  Color get primaryWhite => AppThemeController.current.text;
  Color get textGrey => AppThemeController.current.muted;
  Color get cardGlass => AppThemeController.current.card;
  Color get borderGlass => AppThemeController.current.border;

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
  }

  @override
  void dispose() {
    createUsernameController.dispose();
    createPasswordController.dispose();
    deleteController.dispose();
    editUsernameController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers() async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/listUsers?key=$sessionKey'),
      );
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        fullUserList = data['users'] ?? [];
        _filterAndPaginate();
      } else {
        _alert("Info", data['message'] ?? 'Gagal memuat user.');
      }
    } catch (_) {
      _alert("Error", "Gagal terhubung ke server.");
    }
    setState(() => isLoading = false);
  }

  void _filterAndPaginate() {
    setState(() {
      currentPage = 1;
      filteredList = fullUserList
          .where((u) => u['role'] == selectedRole)
          .toList();
    });
  }

  List<dynamic> _getCurrentPageData() {
    final start = (currentPage - 1) * itemsPerPage;
    final end = (start + itemsPerPage);
    return filteredList.sublist(
      start,
      end > filteredList.length ? filteredList.length : end,
    );
  }

  int get totalPages => (filteredList.length / itemsPerPage).ceil();

  Future<void> _deleteUser() async {
    final username = deleteController.text.trim();
    if (username.isEmpty) {
      _alert("Peringatan", "Masukkan username yang ingin dihapus.");
      return;
    }

    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/deleteUser?key=$sessionKey&username=$username'),
      );
      final data = jsonDecode(res.body);

      if (data['deleted'] == true) {
        _alert("Sukses", "User berhasil dihapus.");
        deleteController.clear();
          } else {
        _alert("Gagal", data['message'] ?? 'Gagal menghapus user.');
      }
    } catch (_) {
      _alert("Error", "Gagal menghubungi server.");
    }
    setState(() => isLoading = false);
  }

  Future<void> _createAccount() async {
    // Validasi kedua untuk mencegah request VIP lewat pilihan UI yang usang.
    if (!createRoleOptions.contains(newUserRole)) {
      _alert('Akses Ditolak', 'Hanya Staff, High Admin, dan Developer yang dapat membuat akun VIP.');
      return;
    }
    final accountName = createUsernameController.text.trim();
    final accountPass = createPasswordController.text.trim();
    // Hanya member & vip yang punya durasi; role lain permanen
    final int accountDays;
    if (newUserRole == 'member' || newUserRole == 'vip') {
      accountDays = int.tryParse(selectedDuration) ?? 7;
    } else {
      accountDays = 9999999;
    }
    if (accountName.length < 3 || accountPass.length < 6) {
      _alert('Peringatan', 'Username minimal 3 karakter dan password minimal 6 karakter.');
      return;
    }
    final submitted = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => SetorAkunRolePage(
        sessionKey: sessionKey, username: accountName, password: accountPass,
        creatorRole: widget.userRole ?? 'owner', role: newUserRole, days: accountDays,
      ),
    ));
    if (!mounted) return;
    if (submitted == true) {
      createUsernameController.clear();
      createPasswordController.clear();
      _alert('Menunggu ACC', 'Saldo dipotong dan foto bukti terkirim. Akun dibuat setelah ACC Owner; jika ditolak saldo kembali 100%.');
    }
  }

  Future<void> _editUser() async {
    final u = editUsernameController.text.trim();
    final d = selectedEditDuration;

    if (u.isEmpty) {
      _alert("Peringatan", "Username wajib diisi.");
      return;
    }

    setState(() => isLoading = true);
    try {
      final url = Uri.parse(
        '$baseUrl/editUser?key=$sessionKey&username=$u&addDays=$d',
      );
      final res = await http.get(url);
      final data = jsonDecode(res.body);

      if (data['edited'] == true) {
        _alert("Sukses", "Durasi berhasil diperbarui.");
        editUsernameController.clear();
        setState(() {
          selectedEditDuration = '7';
        });
          } else {
        _alert("Gagal", data['message'] ?? 'Gagal mengubah durasi.');
      }
    } catch (_) {
      _alert("Error", "Gagal menghubungi server.");
    }
    setState(() => isLoading = false);
  }

  void _alert(String title, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppThemeController.current.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: accentBlue.withOpacity(0.3)),
        ),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: accentBlue),
            const SizedBox(width: 10),
            Text(title, style: TextStyle(color: primaryWhite, fontFamily: 'Astral')),
          ],
        ),
        content: Text(message, style: TextStyle(color: textGrey, fontFamily: 'Astral')),
        actions: [
          Center(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [primaryBlue, accentBlue]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  "OK",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Astral'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextField(
        controller: controller,
        keyboardType: type,
        style: TextStyle(color: primaryWhite, fontFamily: 'Astral'),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: accentBlue, fontFamily: 'Astral'),
          prefixIcon: Icon(icon, color: accentBlue),
          filled: true,
          fillColor: AppThemeController.current.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderGlass),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderGlass),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accentBlue, width: 2),
          ),
        ),
      ),
    );
  }

  // ✅ DROPDOWN DURASI
  Widget _buildDurationDropdown({
    required String value,
    required ValueChanged<String> onChanged,
    String? label,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        decoration: BoxDecoration(
          color: AppThemeController.current.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderGlass),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 2),
                child: Text(
                  label,
                  style: TextStyle(
                    color: accentBlue,
                    fontSize: 13,
                    fontFamily: 'Astral',
                  ),
                ),
              ),
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                dropdownColor: AppThemeController.current.card,
                icon: Icon(Icons.expand_more, color: AppThemeController.current.muted, size: 20),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Astral',
                ),
                items: durationOptions.map((opt) {
                  return DropdownMenuItem<String>(
                    value: opt['value'],
                    child: Row(
                      children: [
                        if (opt['value'] == '9999999')
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '∞',
                              style: TextStyle(
                                color: Colors.amber,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          Icon(
                            Icons.calendar_today_rounded,
                            color: accentBlue,
                            size: 16,
                          ),
                        const SizedBox(width: 10),
                        Text(
                          opt['label'],
                          style: TextStyle(
                            color: opt['value'] == '9999999' 
                                ? Colors.amber 
                                : Colors.white,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    onChanged(value);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ DROPDOWN ROLE dengan icon & warna
  Widget _buildRoleDropdown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppThemeController.current.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderGlass),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: newUserRole,
          dropdownColor: AppThemeController.current.card,
          style: TextStyle(color: primaryWhite, fontFamily: 'Astral'),
          items: createRoleOptions.map((role) {
            final color = _roleColor(role);
            return DropdownMenuItem(
              value: role,
              child: Row(
                children: [
                  Icon(_roleIcon(role), color: color, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    _roleDisplayName(role),
                    style: TextStyle(color: color, fontFamily: 'Astral'),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => newUserRole = val ?? 'member'),
        ),
      ),
    );
  }

  Widget _buildGlassCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 25),
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppThemeController.current.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderGlass),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.08),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accentBlue),
              ),
              SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: primaryWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Astral',
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          SizedBox(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildUserItem(Map user) {
    final role = user['role'] ?? 'member';
    final color = _roleColor(role);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppThemeController.current.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderGlass),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(_roleIcon(role), color: color),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['username'],
                  style: TextStyle(
                    color: primaryWhite,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    fontFamily: 'Astral',
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "ROLE: ${_roleDisplayName(role)} | EXP: ${user['expiredDate']}",
                  style: TextStyle(color: textGrey, fontSize: 13, fontFamily: 'Astral'),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: AppThemeController.current.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: accentBlue.withOpacity(0.3)),
                    ),
                    title: Text("Konfirmasi", style: TextStyle(color: primaryWhite, fontFamily: 'Astral')),
                    content: Text("Hapus user ini?", style: TextStyle(color: textGrey, fontFamily: 'Astral')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text("Batal", style: TextStyle(color: primaryBlue, fontFamily: 'Astral')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text("Hapus", style: TextStyle(color: Colors.redAccent, fontFamily: 'Astral')),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  deleteController.text = user['username'];
                  _deleteUser();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(totalPages, (index) {
        final page = index + 1;
        return ElevatedButton(
          onPressed: () => setState(() => currentPage = page),
          style: ElevatedButton.styleFrom(
            backgroundColor: currentPage == page ? accentBlue : Colors.transparent,
            foregroundColor: currentPage == page ? Colors.white : AppThemeController.current.muted,
            padding: EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: borderGlass),
            ),
          ),
          child: Text("$page", style: TextStyle(fontSize: 12, fontFamily: 'Astral')),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userRole = widget.userRole?.toLowerCase() ?? 'owner';
    final title = userRole == 'owner' ? 'OWNER DASHBOARD' : 'TK DASHBOARD';
    final subtitle = userRole == 'owner' 
        ? 'Bisa create sampai TK' 
        : 'Bisa create sampai PARTNER';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: NebulaPageBody(child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgDark, primaryBlue.withOpacity(0.08), bgDark],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  userRole == 'owner' 
                      ? Icons.workspace_premium 
                      : Icons.security_rounded,
                  color: accentBlue,
                  size: 50,
                ),
                SizedBox(height: 10),
                Text(
                  title,
                  style: TextStyle(
                    color: primaryWhite,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Astral',
                    letterSpacing: 2,
                    shadows: [
                      Shadow(
                        color: primaryBlue.withOpacity(0.3),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: textGrey,
                    fontSize: 12,
                    fontFamily: 'Astral',
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 40),
                _buildGlassCard(
                  title: "DELETE USER",
                  icon: FontAwesomeIcons.userSlash,
                  children: [
                    _buildInput(
                      label: "Username Target",
                      controller: deleteController,
                      icon: FontAwesomeIcons.user,
                    ),
                    SizedBox(height: 10),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.redAccent, Colors.red]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.3),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _deleteUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete, size: 18, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              "DELETE ACCOUNT",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                                fontFamily: 'Astral',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                _buildGlassCard(
                  title: "SETOR AKUN",
                  icon: FontAwesomeIcons.userPlus,
                  children: [
                    _buildInput(
                      label: "Username",
                      controller: createUsernameController,
                      icon: FontAwesomeIcons.user,
                    ),
                    _buildInput(
                      label: "Password",
                      controller: createPasswordController,
                      icon: FontAwesomeIcons.lock,
                    ),
                    // Role selain member & vip: tampilkan banner permanen, bukan dropdown
                    if (newUserRole == 'member' || newUserRole == 'vip')
                      _buildDurationDropdown(
                        value: selectedDuration,
                        label: "Durasi",
                        onChanged: (value) {
                          setState(() {
                            selectedDuration = value;
                          });
                        },
                      )
                    else
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withOpacity(0.35)),
                        ),
                        child: const Row(children: [
                          Icon(Icons.all_inclusive_rounded, color: Colors.amber),
                          SizedBox(width: 10),
                          Expanded(child: Text('Durasi: Permanen (tidak ada expired)',
                            style: TextStyle(color: Colors.amber, fontWeight: FontWeight.w700))),
                        ]),
                      ),
                    // ✅ ROLE DROPDOWN (dinamis berdasarkan role)
                    _buildRoleDropdown(),
                    SizedBox(height: 20),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [primaryBlue, accentBlue]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: primaryBlue.withOpacity(0.4),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _createAccount,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isLoading
                            ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : Text(
                          "SETOR & UPLOAD BUKTI",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),


                ManagedRoleUpgradeButton(sessionKey: sessionKey, onUpdated: _fetchUsers),
                SizedBox(height: 30),
              ],
            ),
          ),
        ),
      )),
    );
  }
}