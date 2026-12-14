import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/xonxy_call_service.dart';
import '../../core/theme/app_theme.dart';
import '../chat/chat_user.dart';

/// Layar panggilan suara X-ONXY — tampilan dering gaya iOS:
/// latar gelap penuh, nama besar, dua aksi atas (Ingatkan / Pesan),
/// lalu tombol Tolak (merah) dan Terima (hijau) di bawah.
class XonxyCallPage extends StatefulWidget {
  const XonxyCallPage({super.key});

  @override
  State<XonxyCallPage> createState() => _XonxyCallPageState();
}

class _XonxyCallPageState extends State<XonxyCallPage>
    with SingleTickerProviderStateMixin {
  final XonxyCallService _service = XonxyCallService.instance;
  late final AnimationController _pulse;
  bool _leaving = false;

  // Palet gelap khusus layar panggilan (seperti penelepon bawaan iOS).
  static const Color _bg = Color(0xFF0B0D12);
  static const Color _bgTop = Color(0xFF1A2030);
  static const Color _ink = Color(0xFFF7F9FC);
  static const Color _inkSoft = Color(0xFFC3CAD8);
  static const Color _pill = Color(0x1FFFFFFF);
  static const Color _green = Color(0xFF2ECC71);
  static const Color _red = Color(0xFFE5484D);

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _service.addListener(_onServiceChanged);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    _pulse.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted) return;
    setState(() {});
    if (_service.phase == XonxyCallPhase.idle && !_leaving) {
      _leaving = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  String get _name {
    final live = _service.peerName;
    if (live.isNotEmpty) return live;
    if (_service.lastPeerName.isNotEmpty) return _service.lastPeerName;
    return 'Pengguna X-ONXY';
  }

  String get _statusText {
    switch (_service.phase) {
      case XonxyCallPhase.dialing:
        return 'Memanggil…';
      case XonxyCallPhase.incoming:
        return 'Panggilan masuk X-ONXY';
      case XonxyCallPhase.connecting:
        return 'Menyambungkan…';
      case XonxyCallPhase.active:
        return _format(_service.elapsed);
      case XonxyCallPhase.ended:
        return _service.lastError ?? 'Panggilan berakhir';
      case XonxyCallPhase.idle:
        return 'Panggilan berakhir';
    }
  }

  String _format(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _confirmLeave() async {
    if (_service.isBusy) await _service.hangup();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final phase = _service.phase;
    final isIncoming = phase == XonxyCallPhase.incoming;
    final isActive = phase == XonxyCallPhase.active;
    final isEnded = phase == XonxyCallPhase.ended || phase == XonxyCallPhase.idle;
    final ring = isIncoming || phase == XonxyCallPhase.dialing;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: _bg,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_bgTop, _bg, _bg],
              stops: [0, 0.45, 1],
            ),
          ),
          child: SafeArea(
            child: isEnded
                ? _endedBody()
                : SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                      const SizedBox(height: 18),
                      Text(
                        'X-ONXY • Panggilan suara',
                        style: TextStyle(
                          color: _inkSoft.withValues(alpha: 0.85),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const Spacer(flex: 2),
                      _avatar(ring),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        child: Text(
                          _name,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Text(
                          _statusText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isActive ? _green : _inkSoft,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: isActive ? 1.4 : 0.2,
                          ),
                        ),
                      ),
                      const Spacer(flex: 2),
                      if (isIncoming) _incomingControls(),
                      if (!isIncoming && !isEnded)
                        _outgoingControls(isActive),
                      const SizedBox(height: 38),
                    ],
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _avatar(bool animate) {
    final initial =
        _name.trim().isEmpty ? '?' : _name.trim().characters.first.toUpperCase();
    final accent = AppThemeController.current.primary;
    final outer = animate ? 156.0 : 132.0;
    final inner = animate ? 118.0 : 102.0;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final scale = animate ? 1 + (_pulse.value * 0.05) : 1.0;
        return Container(
          width: outer,
          height: outer,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _pill,
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: animate ? 0.38 : 0.18),
                blurRadius: 40 * scale,
                spreadRadius: 6,
              ),
            ],
          ),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Container(
        width: inner,
        height: inner,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFF242C3D),
        ),
        child: Text(
          initial,
          style: TextStyle(
            color: _ink,
            fontSize: inner <= 102 ? 38 : 46, // bukan const: ukuran mengikuti animasi.
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // ── Dering masuk: 4 opsi seperti iOS ────────────────────────────────────
  Widget _incomingControls() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _pillButton(
              icon: Icons.alarm_rounded,
              label: 'Ingatkan',
              onTap: () {
                _service.remindLater();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pengingat disetel 1 menit lagi'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            _pillButton(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Pesan',
              onTap: () async {
                final peer = _name;
                await _service.declineAndMessage();
                if (!mounted) return;
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => ChatUserPage(
                      username: _service.myUsername,
                      sessionKey: _service.mySessionKey,
                      role: _service.myRole,
                      targetUser: peer,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _callButton(
              icon: Icons.call_end_rounded,
              label: 'Tolak',
              background: _red,
              foreground: Colors.white,
              onTap: () => _service.rejectCall(),
            ),
            _callButton(
              icon: Icons.call_rounded,
              label: 'Terima',
              background: _green,
              foreground: const Color(0xFF06210F),
              onTap: () => _service.acceptCall(),
            ),
          ],
        ),
      ],
    );
  }

  // ── Panggilan keluar / berlangsung ──────────────────────────────────────
  Widget _outgoingControls(bool isActive) {
    return Column(
      children: [
        if (isActive)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _callButton(
                icon: _service.muted
                    ? Icons.mic_off_rounded
                    : Icons.mic_rounded,
                label: _service.muted ? 'Bisukan' : 'Mikrofon',
                background: _service.muted ? _ink : _pill,
                foreground: _service.muted ? _bg : _ink,
                size: 66,
                onTap: () => _service.toggleMute(),
              ),
              _callButton(
                icon: _service.speakerOn
                    ? Icons.volume_up_rounded
                    : Icons.volume_down_rounded,
                label: 'Speaker',
                background: _service.speakerOn ? _ink : _pill,
                foreground: _service.speakerOn ? _bg : _ink,
                size: 66,
                onTap: () => _service.toggleSpeaker(),
              ),
            ],
          ),
        if (isActive) const SizedBox(height: 34),
        _callButton(
          icon: Icons.call_end_rounded,
          label: isActive ? 'Akhiri' : 'Batalkan',
          background: _red,
          foreground: Colors.white,
          onTap: () => _service.hangup(),
        ),
      ],
    );
  }

  // ── Panggilan selesai / gagal: semua elemen rata tengah satu blok ───────
  Widget _endedBody() {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
        _avatar(false),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Text(
            _name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Text(
            _statusText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _inkSoft,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 44),
        _callButton(
          icon: Icons.close_rounded,
          label: 'Tutup',
          background: _ink,
          foreground: _bg,
          // closeCallSheet memicu idle → listener layar yang menutup.
          onTap: () => _service.closeCallSheet(),
        ),
        const SizedBox(height: 24),
      ],
      ),
    );
  }

  Widget _pillButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: _pill,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 132,
              height: 46,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: _ink, size: 19),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _callButton({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
    double size = 76,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: background,
          shape: const CircleBorder(),
          elevation: 8,
          shadowColor: background.withValues(alpha: 0.55),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: foreground, size: size * 0.42),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: const TextStyle(
            color: _inkSoft,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Badge kecil berisi ikon telepon untuk membuka pusat panggilan.
class XonxyCallBadge extends StatelessWidget {
  const XonxyCallBadge({super.key, required this.onTap, this.count = 0});

  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Panggilan',
          onPressed: onTap,
          icon: Icon(Icons.call_rounded, color: theme.text, size: 22),
        ),
        if (count > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: theme.accentRed,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Pemutar animasi dering sederhana (dipakai pusat panggilan).
class XonxyCallPulseDot extends StatefulWidget {
  const XonxyCallPulseDot({super.key, required this.color, this.size = 9});

  final Color color;
  final double size;

  @override
  State<XonxyCallPulseDot> createState() => _XonxyCallPulseDotState();
}

class _XonxyCallPulseDotState extends State<XonxyCallPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: 0.45 + (t * 0.55)),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.35 * (1 - t)),
                blurRadius: 4 + (8 * t),
                spreadRadius: 1 + (3 * t),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Format durasi panggilan untuk daftar riwayat.
String formatCallDuration(int seconds) {
  if (seconds <= 0) return '';
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  if (minutes == 0) return '${rest}s';
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}

/// Warna ikon riwayat sesuai status.
Color callLogColor(BuildContext context, XonxyCallLog log) {
  final theme = AppThemeController.current;
  if (log.missed) return theme.accentRed;
  return log.outgoing ? theme.accentGreen : theme.accentBlue;
}

IconData callLogIcon(XonxyCallLog log) {
  if (log.missed) return Icons.call_missed_rounded;
  return log.outgoing ? Icons.call_made_rounded : Icons.call_received_rounded;
}

double callLogProgress(double value) => math.min(1, math.max(0, value));
