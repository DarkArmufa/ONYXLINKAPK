import 'package:flutter/material.dart';

import '../../core/services/xonxy_call_service.dart';
import '../../core/theme/app_theme.dart';
import 'call_page.dart';

/// Pusat panggilan: daftar pengguna online + riwayat panggilan.
class XonxyCallCenterPage extends StatefulWidget {
  const XonxyCallCenterPage({super.key});

  @override
  State<XonxyCallCenterPage> createState() => _XonxyCallCenterPageState();
}

class _XonxyCallCenterPageState extends State<XonxyCallCenterPage>
    with SingleTickerProviderStateMixin {
  final XonxyCallService _service = XonxyCallService.instance;
  late final TabController _tabs = TabController(length: 2, vsync: this);

  final TextEditingController _dialController = TextEditingController();
  List<String> _online = const [];
  List<XonxyCallLog> _history = const [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _service.addListener(_refreshUi);
    _load();
  }

  @override
  void dispose() {
    _service.removeListener(_refreshUi);
    _tabs.dispose();
    _dialController.dispose();
    super.dispose();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final online = await _service.fetchOnlineUsers();
    final history = await _service.fetchHistory();
    if (!mounted) return;
    setState(() {
      _online = online;
      _history = history;
      _loading = false;
      _loadError = _service.connected
          ? null
          : 'Belum tersambung ke server panggilan. Periksa koneksi internet.';
    });
  }

  Future<void> _call(String username) async {
    if (username.trim().isEmpty) return;
    final ok = await _service.startCall(username);
    if (!ok && mounted && _service.lastError != null) {
      _toast(_service.lastError!);
    }
  }

  void _toast(String message) {
    final theme = AppThemeController.current;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: theme.background)),
        backgroundColor: theme.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        elevation: 0,
        foregroundColor: theme.text,
        title: Text(
          'PANGGILAN',
          style: TextStyle(
            color: theme.text,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            fontSize: 15,
          ),
        ),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: theme.primary,
          labelColor: theme.text,
          unselectedLabelColor: theme.muted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontSize: 12.5,
          ),
          tabs: const [
            Tab(text: 'PANGGIL'),
            Tab(text: 'RIWAYAT'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: Icon(Icons.refresh_rounded, color: theme.text),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildPermissionBanner(theme),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _buildDialTab(theme),
                _buildHistoryTab(theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionBanner(AppThemePreset theme) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: theme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Izin wajib sebelum menelepon',
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '1. Izin mikrofon (suara)  2. Izin notifikasi (dering seperti telepon).',
                  style: TextStyle(color: theme.muted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _miniButton(
                      theme,
                      'Izinkan Mikrofon',
                      () async {
                        final ok = await _service.ensureMicrophonePermission();
                        if (!mounted) return;
                        _toast(ok
                            ? 'Izin mikrofon aktif'
                            : (_service.lastError ?? 'Izin mikrofon ditolak'));
                      },
                    ),
                    _miniButton(
                      theme,
                      'Izinkan Notifikasi',
                      () async {
                        final ok =
                            await _service.ensureNotificationPermission();
                        if (!mounted) return;
                        _toast(ok
                            ? 'Izin notifikasi aktif'
                            : (_service.lastError ?? 'Izin notifikasi ditolak'));
                      },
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

  Widget _miniButton(AppThemePreset theme, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: theme.primary.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: theme.primary.withValues(alpha: 0.45)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: theme.text,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildDialTab(AppThemePreset theme) {
    return RefreshIndicator(
      color: theme.primary,
      backgroundColor: theme.card,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              children: [
                Icon(Icons.person_search_rounded,
                    color: theme.muted, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _dialController,
                    style: TextStyle(color: theme.text, fontSize: 14),
                    cursorColor: theme.primary,
                    textInputAction: TextInputAction.go,
                    onSubmitted: _call,
                    decoration: InputDecoration(
                      hintText: 'Ketik username lalu panggil…',
                      hintStyle: TextStyle(color: theme.muted, fontSize: 13),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Panggil',
                  onPressed: () => _call(_dialController.text),
                  icon: Icon(Icons.call_rounded, color: theme.accentGreen),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'ONLINE SEKARANG',
            style: TextStyle(
              color: theme.muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          if (_loading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: theme.primary),
              ),
            )
          else if (_online.isEmpty)
            _emptyState(
              theme,
              icon: Icons.wifi_tethering_off_rounded,
              title: 'Belum ada pengguna online',
              subtitle: _loadError ??
                  'Minta temanmu membuka X-ONXY agar bisa menerima panggilan.',
            )
          else
            ..._online.map((name) => _onlineTile(theme, name)),
        ],
      ),
    );
  }

  Widget _onlineTile(AppThemePreset theme, String name) {
    final busy = _service.isBusy;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.primary.withValues(alpha: 0.18),
              border: Border.all(color: theme.primary.withValues(alpha: 0.4)),
            ),
            child: Text(
              name.characters.first.toUpperCase(),
              style: TextStyle(
                color: theme.text,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    XonxyCallPulseDot(color: theme.accentGreen),
                    const SizedBox(width: 6),
                    Text(
                      'Online',
                      style: TextStyle(color: theme.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Panggil $name',
            onPressed: busy ? null : () => _call(name),
            icon: Icon(
              Icons.call_rounded,
              color: busy ? theme.muted : theme.accentGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(AppThemePreset theme) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: theme.primary));
    }
    if (_history.isEmpty) {
      return RefreshIndicator(
        color: theme.primary,
        backgroundColor: theme.card,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 60),
            _emptyState(
              theme,
              icon: Icons.history_rounded,
              title: 'Belum ada riwayat',
              subtitle: 'Panggilan masuk dan keluar akan tampil di sini.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: theme.primary,
      backgroundColor: theme.card,
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: _history.length,
        itemBuilder: (context, index) {
          final log = _history[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              children: [
                Icon(callLogIcon(log), color: callLogColor(context, log), size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _historySubtitle(log),
                        style: TextStyle(color: theme.muted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Panggil lagi',
                  onPressed: _service.isBusy ? null : () => _call(log.name),
                  icon: Icon(
                    Icons.call_rounded,
                    color: _service.isBusy
                        ? theme.muted
                        : theme.accentGreen,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _historySubtitle(XonxyCallLog log) {
    final parts = <String>[];
    if (log.missed) {
      parts.add('Tidak terjawab');
    } else if (log.outgoing) {
      parts.add('Keluar');
    } else {
      parts.add('Masuk');
    }
    final duration = formatCallDuration(log.duration);
    if (duration.isNotEmpty) parts.add(duration);
    final at = log.at;
    if (at != null) {
      final now = DateTime.now();
      final sameDay = at.year == now.year &&
          at.month == now.month &&
          at.day == now.day;
      final time =
          '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
      parts.add(sameDay
          ? time
          : '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')} $time');
    }
    return parts.join(' • ');
  }

  Widget _emptyState(
    AppThemePreset theme, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        children: [
          Icon(icon, color: theme.muted, size: 44),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.text,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.muted, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}
