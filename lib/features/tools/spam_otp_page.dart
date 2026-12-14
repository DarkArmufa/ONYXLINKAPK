import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/services/spam_otp_api.dart';

// ═══════════════════════════════════════════════════════════════════════════
// COLOR PALETTE (clean modern — sesuai screenshot)
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static Color bg         = AppThemeController.current.background;  // background putih kebiruan
  static Color card       = AppThemeController.current.card;  // card putih
  static const Color border     = Color(0xFFE0E8F0);  // border abu muda
  static const Color blue       = Color(0xFF1B6FB8);  // biru utama
  static const Color blueDark   = Color(0xFF155A94);  // biru tua
  static const Color blueSoft   = Color(0xFFE3F0FB);  // biru pucat
  static const Color green      = Color(0xFF00B87C);  // hijau live
  static const Color greenSoft  = Color(0xFFE0F7EF);  // hijau pucat
  static Color text       = AppThemeController.current.text;  // teks hitam biru
  static Color textMuted  = AppThemeController.current.muted;  // abu
  static const Color textLight  = Color(0xFFB0BEC5);  // abu terang
  static const Color orange     = Color(0xFFFF8C42);  // orange
}

// ═══════════════════════════════════════════════════════════════════════════
// SPAM OTP PAGE
// ═══════════════════════════════════════════════════════════════════════════
class SpamOtpPage extends StatefulWidget {
  const SpamOtpPage({super.key});

  @override
  State<SpamOtpPage> createState() => _SpamOtpPageState();
}

class _SpamOtpPageState extends State<SpamOtpPage> {
  final TextEditingController _targetController = TextEditingController();
  final SpamOtpApi _api = SpamOtpApi();
  final SpamOtpState _state = SpamOtpState.instance;

  int _rounds = 1;
  static int _totalEndpoints = 64;

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChange);
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChange);
    _targetController.dispose();
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  String? _validatePhone(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length < 9) return 'Nomor terlalu pendek';
    if (cleaned.length > 15) return 'Nomor terlalu panjang';
    return null;
  }

  // ─── TEMPEL DARI CLIPBOARD ─────────────────────────────────────
  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    if (data?.text != null) {
      _targetController.text = data!.text!;
      _targetController.selection = TextSelection.fromPosition(
        TextPosition(offset: _targetController.text.length),
      );
    }
  }

  Future<void> _startSpamOtp() async {
    final target = _targetController.text.trim();

    final error = _validatePhone(target);
    if (error != null) {
      _showSnack('❌ $error', _C.orange);
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(children: [
          Icon(Icons.warning_amber_rounded, color: _C.orange),
          SizedBox(width: 8),
          Text('Konfirmasi',
              style: TextStyle(
                  color: _C.text, fontWeight: FontWeight.bold)),
        ]),
        content: Text(
          'Kirim spam OTP ke:\n\n📱 $target\n\n'
          '⚠️ Jangan disalahgunakan!',
          style: TextStyle(color: _C.text, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal',
                style: TextStyle(color: _C.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.blue,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('MULAI',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    _api.spamOtp(
      targetInput: target,
      rounds: _rounds,
    ).catchError((e) {
      _state.error(e.toString());
      return SpamOtpResult(
        phone: target, totalEndpoints: 0, successCount: 0,
        failedCount: 0, elapsedSeconds: '0', details: [],
      );
    });
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: NebulaPageBody(child: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                child: Column(
                  children: [
                    _buildStatsCard(),
                    const SizedBox(height: 16),
                    _buildMainCard(),
                    const SizedBox(height: 16),
                    if (_state.isRunning || _state.lastResult != null)
                      _buildProgressCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      )),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // TOP BAR — Header dengan icon SMS + Live badge
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: _C.card,
        border: Border(bottom: BorderSide(color: _C.border, width: 1)),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _C.border, width: 1.2),
              ),
              child: Icon(Icons.arrow_back_ios_new_rounded,
                  color: _C.text, size: 18),
            ),
          ),
          const SizedBox(width: 12),

          // SMS Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _C.blue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.sms_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),

          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SPAM OTP',
                    style: TextStyle(
                      color: _C.blue,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    )),
                const SizedBox(height: 2),
                Text('Multi-Provider OTP Bypass Engine',
                    style: TextStyle(
                      color: _C.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    )),
              ],
            ),
          ),

          // Live badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _C.greenSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _C.green.withOpacity(0.3), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: _C.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text('LIVE',
                    style: TextStyle(
                      color: _C.green,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // STATS CARD — Total Target | Interval | Mode
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildStatsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStatItem(
            icon: Icons.hub_rounded,
            label: 'TOTAL TARGET',
            value: '$_totalEndpoints Endpoint',
            iconColor: _C.blue,
          ),
          Container(width: 1, height: 40, color: _C.border),
          _buildStatItem(
            icon: Icons.speed_rounded,
            label: 'INTERVAL',
            value: '800ms / Hit',
            iconColor: _C.blue,
          ),
          Container(width: 1, height: 40, color: _C.border),
          _buildStatItem(
            icon: Icons.bolt_rounded,
            label: 'MODE',
            value: '${_rounds}x Burst',
            iconColor: _C.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                color: _C.textMuted,
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              )),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                color: _C.text,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              )),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // MAIN CARD — Input + Rounds + Button
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildMainCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── LABEL NOMOR TARGET ─────────────────────────────
          Row(
            children: [
              const Icon(Icons.phone_android_rounded,
                  color: _C.blue, size: 16),
              const SizedBox(width: 8),
              const Text('NOMOR TARGET WHATSAPP / SMS',
                  style: TextStyle(
                    color: _C.blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  )),
            ],
          ),
          const SizedBox(height: 12),

          // ─── INPUT FIELD ────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: _C.bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _C.border, width: 1.2),
            ),
            child: Row(
              children: [
                Padding(
                  padding: EdgeInsets.only(left: 14, right: 10),
                  child: Icon(Icons.grid_3x3_rounded,
                      color: _C.textMuted, size: 20),
                ),
                Expanded(
                  child: TextField(
                    controller: _targetController,
                    keyboardType: TextInputType.phone,
                    enabled: !_state.isRunning,
                    style: TextStyle(
                      color: _C.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                    decoration: const InputDecoration(
                      hintText: '08xxxxxxxxxx / ...',
                      hintStyle: TextStyle(
                        color: _C.textLight,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _pasteFromClipboard,
                  child: Container(
                    margin: const EdgeInsets.all(6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: _C.blueSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.content_paste_rounded,
                            color: _C.blue, size: 14),
                        SizedBox(width: 4),
                        Text('TEMPEL',
                            style: TextStyle(
                              color: _C.blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ─── HINT ───────────────────────────────────────────
          Text(
            'Format bebas (08xx, 628xx, +62). Sistem otomatis normalisasi nomor untuk setiap provider.',
            style: TextStyle(
              color: _C.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // ─── ROUNDS SECTION ────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _C.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _C.border, width: 1.2),
            ),
            child: Column(
              children: [
                // Title + badge
                Row(
                  children: [
                    const Icon(Icons.repeat_rounded,
                        color: _C.blue, size: 16),
                    const SizedBox(width: 8),
                    Text('PENGULANGAN (RONDE)',
                        style: TextStyle(
                          color: _C.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        )),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _C.blueSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '= ${_rounds * _totalEndpoints} KIRIMAN',
                        style: const TextStyle(
                          color: _C.blue,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Counter − 1 +
                Row(
                  children: [
                    _buildCounterButton(
                      icon: Icons.remove_rounded,
                      onTap: () {
                        if (_rounds > 1) setState(() => _rounds--);
                      },
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: _C.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _C.border, width: 1.2),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('$_rounds',
                                  style: TextStyle(
                                    color: _C.text,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  )),
                              const SizedBox(width: 6),
                              Text('x',
                                  style: TextStyle(
                                    color: _C.textMuted,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildCounterButton(
                      icon: Icons.add_rounded,
                      onTap: () {
                        if (_rounds < 999) setState(() => _rounds++);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Quick select
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [1, 2, 3, 5, 10, 25].map((v) {
                    final isActive = _rounds == v;
                    return GestureDetector(
                      onTap: () => setState(() => _rounds = v),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isActive ? _C.blue : _C.card,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isActive ? _C.blue : _C.border,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '${v}x',
                          style: TextStyle(
                            color: isActive ? Colors.white : _C.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Info
                Text(
                  'Tiap ronde mengirim ulang ke semua $_totalEndpoints provider, jeda antar ronde ±1,6 detik. isi bebas 1-999 ronde.',
                  style: TextStyle(
                    color: _C.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ─── BUTTON MULAI ──────────────────────────────────
          GestureDetector(
            onTap: _state.isRunning ? null : _startSpamOtp,
            child: Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                color: _state.isRunning ? _C.textMuted : _C.blue,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  if (!_state.isRunning)
                    BoxShadow(
                      color: _C.blue.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                ],
              ),
              child: Center(
                child: _state.isRunning
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('MENGIRIM...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              )),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.bolt_rounded,
                              color: Colors.white, size: 22),
                          SizedBox(width: 8),
                          Text('MULAI SPAM OTP',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              )),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: _C.blueSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _C.blue.withOpacity(0.2), width: 1.2),
        ),
        child: Icon(icon, color: _C.blue, size: 22),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // PROGRESS CARD
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildProgressCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_state.isRunning)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: _C.blue,
                    strokeWidth: 2.5,
                  ),
                )
              else
                Icon(
                  _state.lastResult != null && _state.lastResult!.successCount > 0
                      ? Icons.check_circle_rounded
                      : Icons.error_rounded,
                  color: _state.lastResult != null && _state.lastResult!.successCount > 0
                      ? _C.green
                      : _C.orange,
                  size: 20,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_state.statusText,
                    style: TextStyle(
                      color: _C.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    )),
              ),
            ],
          ),
          if (_state.totalProgress > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _state.currentProgress / _state.totalProgress,
                minHeight: 8,
                backgroundColor: _C.bg,
                valueColor: const AlwaysStoppedAnimation<Color>(_C.blue),
              ),
            ),
            const SizedBox(height: 8),
            Text('${_state.currentProgress} / ${_state.totalProgress} endpoint',
                style: TextStyle(
                  color: _C.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                )),
          ],
          if (_state.lastResult != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _C.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildResultRow('🎯 Target', _state.lastResult!.phone),
                  _buildResultRow('✅ Success',
                      '${_state.lastResult!.successCount}/${_state.lastResult!.totalEndpoints}'),
                  _buildResultRow('❌ Failed',
                      '${_state.lastResult!.failedCount}/${_state.lastResult!.totalEndpoints}'),
                  _buildResultRow('⏱️ Waktu',
                      '${_state.lastResult!.elapsedSeconds}s'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _state.reset(),
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  color: _C.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _C.border, width: 1.2),
                ),
                child: Center(
                  child: Text('RESET',
                      style: TextStyle(
                        color: _C.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      )),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                color: _C.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              )),
          Text(value,
              style: TextStyle(
                color: _C.text,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              )),
        ],
      ),
    );
  }
}