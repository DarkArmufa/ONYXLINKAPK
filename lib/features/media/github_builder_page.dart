import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:async';
import '../../core/services/github_builder_api.dart';

// ═══════════════════════════════════════════════════════════════════════════
// COLOR PALETTE — SESUAI SCREENSHOT
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static Color bg = AppThemeController.current.background;
  static Color card = AppThemeController.current.card;
  static const border     = Color(0xFF1C1C1C);
  static const red        = Color(0xFFE63B2E);
  static const textP      = Color(0xFF1C1C1C);
  static const textS      = Color(0xFF6B7280);
  static const infoBg     = Color(0xFFD6E0F5);
  static const chipBg     = Color(0xFFE8EEF9);
}

// ═══════════════════════════════════════════════════════════════════════════
// GITHUB BUILDER PAGE
// ═══════════════════════════════════════════════════════════════════════════
class GithubBuilderPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  const GithubBuilderPage({
    super.key,
    required this.sessionKey,
    required this.username,
  });

  @override
  State<GithubBuilderPage> createState() => _GithubBuilderPageState();
}

class _GithubBuilderPageState extends State<GithubBuilderPage> {
  final TextEditingController _tokenCtrl = TextEditingController();
  bool _tokenVisible = false;
  PlatformFile? _pickedZip;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedToken();
  }

  Future<void> _loadSavedToken() async {
    final token = await GithubBuilderApi.getSavedToken();
    if (token != null && token.isNotEmpty && mounted) {
      setState(() => _tokenCtrl.text = token);
    }
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PICK ZIP FILE
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> _pickZip() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
        withData: false,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final sizeMB = file.size / (1024 * 1024);

      if (sizeMB > 45) {
        _showSnack('❌ ZIP terlalu besar! Maks 45 MB', _C.red);
        return;
      }

      setState(() => _pickedZip = file);
    } catch (e) {
      _showSnack('❌ Gagal pilih file: $e', _C.red);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // START BUILD
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> _startBuild() async {
    final token = _tokenCtrl.text.trim();

    if (token.isEmpty || !token.startsWith('ghp_')) {
      _showSnack('❌ Token GitHub tidak valid!', _C.red);
      return;
    }
    if (_pickedZip == null) {
      _showSnack('❌ Upload ZIP project Flutter dulu!', _C.red);
      return;
    }

    setState(() => _loading = true);

    try {
      await GithubBuilderApi.saveToken(token);

      final result = await GithubBuilderApi.buildApk(
        token: token,
        zipPath: _pickedZip!.path!,
        zipName: _pickedZip!.name,
        username: widget.username,
      );

      if (!mounted) return;
      setState(() => _loading = false);

      if (result['success'] == true) {
        _showResultDialog(result);
      } else {
        _showSnack('❌ ${result['message'] ?? 'Build gagal'}', _C.red);
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      _showSnack('❌ Error: $e', _C.red);
    }
  }

  void _showResultDialog(Map<String, dynamic> result) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _C.border, width: 3),
        ),
        title: const Row(children: [
          Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
          SizedBox(width: 8),
          Text('BUILD DIMULAI', style: TextStyle(
            fontFamily: 'Astral',
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: _C.textP,
          )),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Repo: ${result['repo'] ?? '-'}',
              style: const TextStyle(fontFamily: 'Astral', fontSize: 11, color: _C.textS)),
            const SizedBox(height: 6),
            Text('Status: ${result['status'] ?? 'running'}',
              style: const TextStyle(fontFamily: 'Astral', fontSize: 11, color: _C.textS)),
            const SizedBox(height: 6),
            const Text('⏱️ Estimasi build: 5-15 menit\n📬 Notif akan muncul saat selesai',
              style: TextStyle(fontFamily: 'Astral', fontSize: 11, color: _C.textS, height: 1.5)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(
              fontFamily: 'Astral',
              fontWeight: FontWeight.w900,
              color: _C.red,
            )),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, Color c) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(
        fontFamily: 'Astral',
        fontWeight: FontWeight.w900,
        color: Colors.white,
      )),
      backgroundColor: c,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _C.border, width: 2),
      ),
    ));
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD UI
  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: NebulaPageBody(child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntroCard(),
                    const SizedBox(height: 18),
                    _buildStepsSection(),
                    const SizedBox(height: 18),
                    _buildTokenSection(),
                    const SizedBox(height: 14),
                    _buildScopeInfo(),
                    const SizedBox(height: 18),
                    _buildUploadSection(),
                    const SizedBox(height: 14),
                    _buildInfoBoxes(),
                    const SizedBox(height: 20),
                    _buildBuildButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      )),
    );
  }

  // ─── HEADER ─────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _C.bg,
        border: Border(bottom: BorderSide(color: _C.border, width: 3)),
      ),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: _C.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _C.border, width: 2.5),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _C.red, size: 18),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GITHUB BUILDER', style: TextStyle(
                fontFamily: 'Astral',
                fontSize: 18,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: 1,
                color: _C.textP,
              )),
              Text('Build APK via GitHub Actions',
                style: TextStyle(
                  fontFamily: 'Astral',
                  fontSize: 11,
                  color: _C.textS,
                )),
            ],
          ),
        ),
      ]),
    );
  }

  // ─── INTRO CARD ─────────────────────────────────────────────────────────
  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border, width: 3),
      ),
      child: Row(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            color: _C.red,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _C.border, width: 2.5),
          ),
          child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SYAM GITHUB BUILDER', style: TextStyle(
                fontFamily: 'Astral',
                fontSize: 15,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                color: _C.textP,
              )),
              SizedBox(height: 4),
              Text('Tanpa VPS · Cukup token GitHub\nUpload ZIP → build APK → notif otomatis\nProgress bisa jalan di background',
                style: TextStyle(
                  fontFamily: 'Astral',
                  fontSize: 11,
                  color: _C.textS,
                  height: 1.5,
                )),
            ],
          ),
        ),
      ]),
    );
  }

  // ─── STEPS SECTION ──────────────────────────────────────────────────────
  Widget _buildStepsSection() {
    final steps = [
      ['🛡️', 'Validasi Token'],
      ['📦', 'Siapkan Repo'],
      ['📤', 'Upload ZIP'],
      ['⚙️', 'Push Workflow'],
      ['▶️', 'Trigger Build'],
      ['⏱️', 'Queue & Setup'],
      ['🎯', 'Flutter Build'],
      ['📥', 'Ambil APK'],
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('8 LANGKAH OTOMATIS VIA GITHUB API', style: TextStyle(
        fontFamily: 'Astral',
        fontSize: 12,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        color: _C.red,
        letterSpacing: 1,
      )),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8, runSpacing: 8,
        children: steps.map((s) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: _C.chipBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _C.border, width: 2),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(s[0], style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 5),
            Text(s[1], style: const TextStyle(
              fontFamily: 'Astral',
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: _C.textP,
            )),
          ]),
        )).toList(),
      ),
    ]);
  }

  // ─── TOKEN SECTION ──────────────────────────────────────────────────────
  Widget _buildTokenSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: _C.chipBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _C.border, width: 2),
          ),
          child: const Icon(Icons.vpn_key_rounded, color: _C.red, size: 20),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text('GITHUB PERSONAL ACCESS TOKEN', style: TextStyle(
            fontFamily: 'Astral',
            fontSize: 14,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: _C.textP,
          )),
        ),
      ]),
      const SizedBox(height: 6),
      const Text('GHP Token · Settings > Developer Settings > PAT',
        style: TextStyle(
          fontFamily: 'Astral',
          fontSize: 11,
          color: _C.textS,
        )),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _C.border, width: 2.5),
        ),
        child: TextField(
          controller: _tokenCtrl,
          obscureText: !_tokenVisible,
          style: const TextStyle(
            fontFamily: 'Astral',
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _C.textP,
          ),
          decoration: InputDecoration(
            hintText: 'ghp_xxxxxxxxxxxxxxxxxxxx',
            hintStyle: const TextStyle(
              fontFamily: 'Astral',
              fontSize: 13,
              color: _C.textS,
            ),
            prefixIcon: const Icon(Icons.lock_rounded, color: _C.red, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                _tokenVisible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                color: _C.textS,
                size: 20,
              ),
              onPressed: () => setState(() => _tokenVisible = !_tokenVisible),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    ]);
  }

  // ─── SCOPE INFO ─────────────────────────────────────────────────────────
  Widget _buildScopeInfo() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.infoBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.border, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: const [
          Icon(Icons.info_outline_rounded, color: _C.red, size: 16),
          SizedBox(width: 6),
          Text('Scope token yang dibutuhkan', style: TextStyle(
            fontFamily: 'Astral',
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: _C.textP,
          )),
        ]),
        const SizedBox(height: 10),
        _scopeRow('repo', 'Akses penuh ke repo (push workflow & ZIP)'),
        const SizedBox(height: 6),
        _scopeRow('workflow', 'Buat & jalankan GitHub Actions workflow'),
      ]),
    );
  }

  Widget _scopeRow(String scope, String desc) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _C.red, width: 2),
        ),
        child: Text(scope, style: const TextStyle(
          fontFamily: 'Astral',
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: _C.red,
        )),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(desc, style: const TextStyle(
        fontFamily: 'Astral',
        fontSize: 11,
        color: _C.textP,
        height: 1.5,
      ))),
    ]);
  }

  // ─── UPLOAD SECTION ─────────────────────────────────────────────────────
  Widget _buildUploadSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: _C.chipBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _C.border, width: 2),
          ),
          child: const Icon(Icons.upload_file_rounded, color: _C.red, size: 20),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text('UPLOAD PROJECT FLUTTER (ZIP)', style: TextStyle(
            fontFamily: 'Astral',
            fontSize: 14,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: _C.textP,
          )),
        ),
      ]),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: _pickZip,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
          decoration: BoxDecoration(
            color: _C.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _C.border, width: 3),
          ),
          child: Column(children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: _C.infoBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _C.border, width: 2.5),
              ),
              child: const Icon(Icons.upload_file_rounded, color: _C.red, size: 28),
            ),
            const SizedBox(height: 14),
            const Text('Ketuk untuk pilih file ZIP', style: TextStyle(
              fontFamily: 'Astral',
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _C.textP,
            )),
            const SizedBox(height: 6),
            Text(
              _pickedZip == null
                ? 'ZIP project Flutter (pubspec.yaml di dalam)\nMaks 45 MB — jangan sertakan build/ & .dart_tool/'
                : '✅ ${_pickedZip!.name}\n📦 ${(_pickedZip!.size / (1024 * 1024)).toStringAsFixed(2)} MB',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Astral',
                fontSize: 11,
                color: _pickedZip == null ? _C.textS : _C.red,
                height: 1.6,
                fontWeight: FontWeight.w900,
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  // ─── INFO BOXES ─────────────────────────────────────────────────────────
  Widget _buildInfoBoxes() {
    return Column(children: [
      _infoBox(
        Icons.info_outline_rounded,
        'ZIP di-upload ke repo GitHub lalu di-build Actions. Maks 45 MB (anti crash RAM). Hapus folder build/, dart_tool/, android/gradle sebelum zip.',
      ),
      const SizedBox(height: 10),
      _infoBox(
        Icons.access_time_rounded,
        'Estimasi build: 5–15 menit (Ubuntu runner)\nRepo public → gratis unlimited. Repo private → kuota 2.000 mnt/bln.',
      ),
      const SizedBox(height: 10),
      _infoBox(
        Icons.notifications_active_rounded,
        'Mode background aktif.\nBuild tetap lanjut walau app ditutup. Saat dibuka lagi, status dan log terakhir akan disambungkan otomatis.',
      ),
    ]);
  }

  Widget _infoBox(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.infoBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.border, width: 2),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: _C.red, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(
          fontFamily: 'Astral',
          fontSize: 11,
          color: _C.textP,
          height: 1.6,
          fontWeight: FontWeight.w900,
        ))),
      ]),
    );
  }

  // ─── BUILD BUTTON ───────────────────────────────────────────────────────
  Widget _buildBuildButton() {
    return GestureDetector(
      onTap: _loading ? null : _startBuild,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: _loading ? _C.textS : _C.red,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.border, width: 3),
          boxShadow: _loading ? null : const [
            BoxShadow(color: _C.border, offset: Offset(0, 4), blurRadius: 0),
          ],
        ),
        child: Center(
          child: _loading
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text('MEMPROSES...', style: TextStyle(
                    fontFamily: 'Astral',
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  )),
                ],
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text('LANJUT KE BUILD', style: TextStyle(
                    fontFamily: 'Astral',
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.5,
                    fontStyle: FontStyle.italic,
                  )),
                ],
              ),
        ),
      ),
    );
  }
}