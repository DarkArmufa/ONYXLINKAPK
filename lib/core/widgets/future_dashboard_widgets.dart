// X-ONXY: dashboard Comic Pop.
// Widget hanya mengatur presentasi, tidak mengubah koneksi/API.
import '../config/xonxy_role_labels.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import '../theme/app_theme.dart';
import 'nebula_holo_ui.dart';

// Permukaan adaptif: border hitam + shadow offset untuk komik;
// kartu kaca modern untuk tema Future / Original.
BoxDecoration _dashboardSurface(AppThemePreset t, {required Color fill, double radius = 20}) {
  final comic = t.isComic;
  if (AppThemeHelper.isNebulaTheme) {
    return NebulaHoloDecor.panel(color: fill, radius: radius);
  }
  if (AppThemeHelper.isModernTheme) {
    final dark = t.brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [Color.lerp(t.card, fill, .55)!, t.card]
            : [Colors.white, Color.lerp(Colors.white, fill, .45)!],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: t.border.withOpacity(dark ? .9 : .7)),
      boxShadow: [
        BoxShadow(
          color: dark ? Colors.black.withOpacity(.40) : t.primary.withOpacity(.09),
          offset: const Offset(0, 8),
          blurRadius: 22,
        ),
      ],
    );
  }
  return BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: comic ? t.border : t.border.withOpacity(.40),
      width: comic ? 2.5 : 1,
    ),
    boxShadow: [
      BoxShadow(
        color: comic ? t.border : t.primary.withOpacity(.07),
        offset: comic ? const Offset(4, 4) : const Offset(0, 5),
        blurRadius: comic ? 0 : 15,
      ),
    ],
  );
}

class FutureDashboardCard extends StatelessWidget {
  const FutureDashboardCard({
    super.key,
    required this.username,
    required this.role,
    required this.accountStatus,
    required this.expiredLabel,
    required this.daysLeft,
    required this.accountProgress,
    required this.onlineCount,
    required this.deviceModel,
    required this.androidVersion,
    required this.networkType,
    required this.activeConnections,
    required this.sessionKey,
    required this.deviceReady,
  });

  final String username, role, accountStatus, expiredLabel;
  final int? daysLeft;
  final double accountProgress;
  final int onlineCount, activeConnections;
  final String deviceModel, androidVersion, networkType, sessionKey;
  final bool deviceReady;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final comic = theme.isComic;
    final accent = theme.primary;
    // Warna status tetap bermakna: hijau=aktif, amber=peringatan, merah=kritis.
    final statusColor = accountStatus == 'ACTIVE'
        ? const Color(0xFF19B68C)
        : accountStatus == 'UNKNOWN'
            ? const Color(0xFF9CAAB6)
            : const Color(0xFFFFBE59);
    final heroText = comic ? Colors.white : Colors.white;
    final metrics = <_FutureMetric>[
      _FutureMetric(Icons.verified_user_outlined, 'AKUN', xonxyRoleDisplay(role).toUpperCase()),
      _FutureMetric(Icons.groups_2_outlined, 'ONLINE', '$onlineCount pengguna'),
      _FutureMetric(Icons.phone_android_rounded, 'PERANGKAT', deviceReady ? deviceModel : 'Memuat...'),
      _FutureMetric(Icons.wifi_tethering_rounded, 'JARINGAN', deviceReady ? networkType : 'Memuat...'),
      _FutureMetric(Icons.hub_outlined, 'KONEKSI', '$activeConnections aktif'),
      _FutureMetric(Icons.android_rounded, 'SISTEM', deviceReady ? androidVersion : 'Memuat...'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          decoration: AppThemeHelper.isModernTheme
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: theme.brightness == Brightness.dark
                    ? [
                        theme.card,
                        Color.lerp(theme.card, accent, .34)!,
                        Color.lerp(theme.card, theme.secondary, .20)!,
                      ]
                    : [
                        accent,
                        Color.lerp(accent, theme.secondary, .42)!,
                        theme.secondary,
                      ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: theme.border.withOpacity(.85)),
                boxShadow: [
                  BoxShadow(
                    color: accent.withOpacity(theme.brightness == Brightness.dark ? .26 : .34),
                    blurRadius: 34,
                    offset: const Offset(0, 14),
                  ),
                ],
              )
            : AppThemeHelper.isNebulaTheme
            ? NebulaHoloDecor.panel(radius: 22, vivid: true, dark: true)
            : BoxDecoration(
            color: comic ? accent : null,
            gradient: comic ? null : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF111A35),
                Color.lerp(const Color(0xFF121F40), accent, .48)!,
                const Color(0xFF172B4F),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            border: comic ? Border.all(color: theme.border, width: 3.5) : null,
            boxShadow: [BoxShadow(
              color: comic ? theme.border : accent.withOpacity(.21),
              offset: comic ? const Offset(6, 7) : const Offset(0, 12),
              blurRadius: comic ? 0 : 30,
            )],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(comic ? 24 : 28),
            child: Stack(children: [
              Positioned(right: -78, top: -95, child: Container(
                width: 235, height: 235,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(.13), width: 32),
                ),
              )),
              Positioned(right: 4, bottom: -100, child: Container(
                width: 170, height: 170,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(.09)),
              )),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.13),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white.withOpacity(.36)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.blur_on_rounded, size: 15, color: heroText),
                        const SizedBox(width: 6),
                        Flexible(child: Text('X-ONXY / CONTROL CENTER',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: 'Astral', fontWeight: FontWeight.w800,
                            fontSize: 9, letterSpacing: .6, color: heroText))),
                      ]),
                    )),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(.15),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: comic ? Colors.white.withOpacity(.6) : statusColor.withOpacity(.45)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 6, height: 6,
                          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                        const SizedBox(width: 5),
                        Text(accountStatus, style: TextStyle(fontSize: 9,
                          fontWeight: FontWeight.w900, color: comic ? Colors.white : statusColor)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  Text('SELAMAT DATANG KEMBALI',
                    style: TextStyle(color: heroText.withOpacity(.83), fontSize: 10,
                      letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(username.trim().isEmpty ? 'Pengguna X-ONXY' : username.trim(),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900,
                      color: heroText, letterSpacing: -.8)),
                  const SizedBox(height: 6),
                  Text('Semua aktivitas dalam satu kendali.',
                    style: TextStyle(color: heroText.withOpacity(.87), fontSize: 12)),
                  const SizedBox(height: 20),
                  LayoutBuilder(builder: (context, c) {
                    if (c.maxWidth >= 310) {
                      return const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 6, child: FutureLiveClock()),
                        SizedBox(width: 10),
                        Expanded(flex: 4, child: FutureBatteryGauge()),
                      ]);
                    }
                    return const Column(children: [
                      FutureLiveClock(), SizedBox(height: 10), FutureBatteryGauge(),
                    ]);
                  }),
                  const SizedBox(height: 17),
                  Row(children: [
                    Icon(Icons.timelapse_rounded, color: heroText.withOpacity(.90), size: 15),
                    const SizedBox(width: 7),
                    Expanded(child: Text('MASA AKTIF', style: TextStyle(color: heroText.withOpacity(.9),
                      fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w800))),
                    Flexible(child: Text(daysLeft == null ? 'Tidak tersedia' : '${daysLeft!} hari tersisa',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: heroText, fontSize: 11, fontWeight: FontWeight.w900))),
                  ]),
                  const SizedBox(height: 8),
                  ClipRRect(borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: accountProgress.clamp(0.0, 1.0).toDouble(),
                      minHeight: 7,
                      backgroundColor: const Color(0xFF1A1E28).withOpacity(.25),
                      valueColor: AlwaysStoppedAnimation<Color>(comic ? Colors.white : statusColor),
                    )),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Device overview', style: TextStyle(fontSize: 19,
              fontWeight: FontWeight.w900, color: theme.text, letterSpacing: -.5)),
            const SizedBox(height: 3),
            Text('Informasi akun dan koneksi', style: TextStyle(fontSize: 11, color: theme.muted)),
          ])),
          Container(padding: const EdgeInsets.all(9),
            decoration: _dashboardSurface(theme, fill: comic ? theme.card : accent.withOpacity(.11), radius: 12),
            child: Icon(Icons.dashboard_customize_rounded, color: accent, size: 19)),
        ]),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final columns = c.maxWidth >= 570 ? 3 : 2;
          final width = (c.maxWidth - (columns - 1) * 10) / columns;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final m in metrics)
              SizedBox(width: width, child: _MetricTile(metric: m, accent: accent)),
          ]);
        }),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: _dashboardSurface(theme, fill: theme.card, radius: 17),
          child: Row(children: [
            Icon(Icons.event_available_rounded, color: accent, size: 19),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Berlaku hingga', style: TextStyle(color: theme.muted, fontSize: 10)),
              const SizedBox(height: 2),
              Text(expiredLabel, style: TextStyle(color: theme.text, fontWeight: FontWeight.w800, fontSize: 13),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            const SizedBox(width: 8),
            Flexible(child: Text('Sesi: ${sessionKey.isEmpty ? '—' : sessionKey.substring(0, sessionKey.length < 8 ? sessionKey.length : 8).toUpperCase()}',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.muted, fontSize: 10))),
          ]),
        ),
      ]),
    );
  }
}

class _FutureMetric {
  const _FutureMetric(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.metric, required this.accent});
  final _FutureMetric metric;
  final Color accent;
  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    return Container(
      constraints: const BoxConstraints(minHeight: 98),
      padding: const EdgeInsets.all(13),
      decoration: _dashboardSurface(theme, fill: theme.card, radius: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 30, height: 30,
            decoration: BoxDecoration(color: accent.withOpacity(.11), borderRadius: BorderRadius.circular(10)),
            child: Icon(metric.icon, color: accent, size: 17)),
          const SizedBox(width: 7),
          Expanded(child: Text(metric.label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: theme.muted, fontSize: 9,
              fontWeight: FontWeight.w800, letterSpacing: .7))),
        ]),
        const SizedBox(height: 13),
        Text(metric.value, style: TextStyle(color: theme.text, fontSize: 13,
          fontWeight: FontWeight.w900), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class FutureLiveClock extends StatefulWidget {
  const FutureLiveClock({super.key});
  @override
  State<FutureLiveClock> createState() => _FutureLiveClockState();
}

class _FutureLiveClockState extends State<FutureLiveClock> {
  DateTime _now = DateTime.now();
  Timer? _timer;
  static const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
  String _two(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final comic = theme.isComic;
    final fg = comic ? theme.text : Colors.white;
    final subtle = comic ? theme.muted : const Color(0xFFCDDAF3);
    return Container(
      height: 143,
      padding: const EdgeInsets.all(14),
      decoration: comic
          ? _dashboardSurface(theme, fill: theme.card)
          : BoxDecoration(color: const Color(0xFF1A1E28).withOpacity(.105), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(.16))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.schedule_rounded, color: comic ? theme.primary : const Color(0xFF83E9FF), size: 15),
          const SizedBox(width: 6),
          Text('JAM DIGITAL', style: TextStyle(color: subtle, fontSize: 9,
            fontWeight: FontWeight.w800, letterSpacing: 1.0)),
        ]),
        const Spacer(),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${_two(_now.hour)}:${_two(_now.minute)}',
              style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900,
                color: fg, letterSpacing: -1.9, height: 1)),
            Padding(padding: const EdgeInsets.only(bottom: 4, left: 4),
              child: Text(_two(_now.second), style: TextStyle(
                color: comic ? theme.primary : const Color(0xFF83E9FF),
                fontSize: 15, fontWeight: FontWeight.w800))),
          ])),
        const SizedBox(height: 10),
        Text('${_days[_now.weekday - 1]}, ${_now.day} ${_months[_now.month - 1]} ${_now.year}',
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: subtle, fontSize: 10, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class FutureBatteryGauge extends StatefulWidget {
  const FutureBatteryGauge({super.key});
  @override
  State<FutureBatteryGauge> createState() => _FutureBatteryGaugeState();
}
class _FutureBatteryGaugeState extends State<FutureBatteryGauge> {
  final Battery _battery = Battery();
  Timer? _refreshTimer;
  StreamSubscription<BatteryState>? _subscription;
  int? _level;
  BatteryState _state = BatteryState.unknown;
  bool get _charging => _state == BatteryState.charging || _state == BatteryState.full;
  @override
  void initState() {
    super.initState();
    _readBattery();
    try {
      _subscription = _battery.onBatteryStateChanged.listen((state) {
        if (mounted) setState(() => _state = state);
        _readBattery();
      }, onError: (Object error) {});
    } catch (_) { /* Aman untuk emulator tanpa sensor. */ }
    _refreshTimer = Timer.periodic(const Duration(seconds: 45), (_) => _readBattery());
  }
  Future<void> _readBattery() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (mounted) setState(() { _level = level.clamp(0, 100).toInt(); _state = state; });
    } catch (_) { /* Perangkat tanpa battery_plus. */ }
  }
  @override
  void dispose() { _subscription?.cancel(); _refreshTimer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final comic = theme.isComic;
    final fg = comic ? theme.text : Colors.white;
    final subtle = comic ? theme.muted : const Color(0xFFCDDAF3);
    final percent = (_level ?? 0) / 100.0;
    final color = comic ? theme.primary
        : _charging ? const Color(0xFF70F3BE)
        : (_level != null && _level! < 20 ? const Color(0xFFFFAA85) : const Color(0xFF83E9FF));
    return Container(
      height: 143,
      padding: const EdgeInsets.all(14),
      decoration: comic
          ? _dashboardSurface(theme, fill: theme.card)
          : BoxDecoration(color: const Color(0xFF1A1E28).withOpacity(.105), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(.16))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_charging ? Icons.bolt_rounded : Icons.battery_std_rounded, color: color, size: 16),
          const SizedBox(width: 5),
          Expanded(child: Text('BATERAI', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: subtle, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.0))),
        ]),
        const Spacer(),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(_level == null ? '--%' : '$_level%',
            style: TextStyle(fontSize: 37, fontWeight: FontWeight.w900,
              color: fg, height: 1.0, letterSpacing: -1.1))),
        const SizedBox(height: 10),
        ClipRRect(borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: percent, minHeight: 6,
            backgroundColor: comic ? theme.border.withOpacity(.12) : Colors.white.withOpacity(.16),
            valueColor: AlwaysStoppedAnimation<Color>(color))),
        const SizedBox(height: 8),
        Text(_level == null ? 'Mendeteksi...' : (_charging ? 'Mengisi daya' : 'Daya perangkat'),
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: subtle, fontSize: 10)),
      ]),
    );
  }
}
