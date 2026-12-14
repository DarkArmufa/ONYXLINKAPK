import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'dart:async';
import '../tools/device_permission.dart';
import 'control_panel.dart';
import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../api_config.dart';

// ─── LINK DOWNLOAD APK TARGET ────────────────────────────────
const String _apkDownloadUrl = 'https://onxy-apk-armufa.vercel.app/?app=ph#arsip'; // Ganti dengan link APK kamu

// ─── PALETTE — COMIC RED (dynamic) ───────────────────────────
class _C {
  static Color get bg      => kComicCream2;
  static Color get surface => kComicCream;
  static Color get card    => kComicCream;
  // Naruto has a dark background: never reuse legacy black ink for labels.
  static Color get line    => AppThemeHelper.isNarutoTheme ? AppThemeHelper.border : kComicBlack;
  static Color get red     => kComicRed;
  static Color get redGlow => kComicRed;
  static Color get redDeep => kComicRed;
  static Color get muted   => AppThemeHelper.isNarutoTheme ? const Color(0xFFE5E8FA) : const Color(0xFF3D3D3D);
  static Color get dim     => AppThemeHelper.isNarutoTheme ? const Color(0xFFD2D8F2) : AppThemeController.current.muted;
  static Color get white   => AppThemeHelper.isNarutoTheme ? Colors.white : kComicBlack;
  // The original accentGreen is near-black in Naruto. Use bright violet.
  static Color get green   => AppThemeHelper.isNarutoTheme ? const Color(0xFFCEB4FF) : kComicGreen;
  static Color get blue    => kComicBlue;
  static Color get yellow  => kComicYellow;
  static Color get orange  => kComicOrange;
  static Color get purple  => kComicPurple;
}

// ═══════════════════════════════════════════════════════════════════
// ROLE HELPERS
// ═══════════════════════════════════════════════════════════════════
const List<String> _allowedRatRoles = [
  'developer', 'staff', 'mafia', 'high_admin', 'admin_atas', 'moderator', 'founder', 'kingz', 'high owner', 'owner', 'tk', 'admin','member', 'vip', 'reseller'
];

const List<String> _deniedRatRoles = [
  ''
];

bool _canAccessRAT(String role) {
  return _allowedRatRoles.contains(role.toLowerCase());
}

bool _isDeniedAccess(String role) {
  return _deniedRatRoles.contains(role.toLowerCase());
}

class DeviceDashboardPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;
  const DeviceDashboardPage({
      super.key, this.username = '', this.role ='', this.sessionKey = ''});
  @override State<DeviceDashboardPage> createState() => _DDState();
}

class _DDState extends State<DeviceDashboardPage> {
  Color get _bg      => _C.bg;
  Color get _s1      => _C.surface;
  Color get _border  => _C.line;
  Color get _accentL => _C.red;
  Color get _accent  => _C.redGlow;
  Color get _textP   => _C.white;
  Color get _textS   => _C.muted;

  List<dynamic> _visible = [];
  bool   _loading  = true;
  String? _errorMsg;
  String  _pairId  = '';
  PermissionResult? _perm;
  Timer? _timer;

  bool get _isOwner => widget.role.toLowerCase() == 'owner';
  bool get _isAllowed => _canAccessRAT(widget.role);
  bool get _denied => _isDeniedAccess(widget.role);

  @override
  void initState() {
    super.initState();
    _loadAll();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _loadAll());
  }

  @override void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _loadAll() async {
    if (!mounted) return;

    if (_denied) {
      setState(() {
        _loading = false;
        _visible = [];
        _perm = PermissionResult(approved: false, allDevices: false, devices: []);
      });
      return;
    }

    try {
      final pRes = await http
          .get(Uri.parse('$baseUrl/rat/pairid?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 8));
      if (pRes.statusCode == 200) {
        final pd = jsonDecode(pRes.body);
        if (pd['valid'] == true && pd['pairId'] != null) {
          if (mounted) setState(() => _pairId = pd['pairId'].toString());
        }
      }

      final dRes = await http
          .get(Uri.parse('$baseUrl/rat/my-devices?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (dRes.statusCode != 200) {
        setState(() { _loading = false; _errorMsg = 'Server error ${dRes.statusCode}'; });
        return;
      }

      final body = jsonDecode(dRes.body);
      if (body['valid'] != true) {
        setState(() { _loading = false; _errorMsg = body['message'] ?? 'Error'; });
        return;
      }

      List<dynamic> devices = List<dynamic>.from(body['devices'] ?? []);

      final now = DateTime.now();
      for (var d in devices) {
        try {
          final seen = DateTime.parse(d['lastSeen']?.toString() ?? '');
          d['online'] = now.difference(seen).inSeconds < 30;
        } catch (_) { d['online'] = false; }
      }

      PermissionResult perm;
      if (_isOwner || _isAllowed) {
        perm = PermissionResult(approved: true, allDevices: true, devices: []);
      } else {
        perm = await DevicePermissionStore.getFor(widget.username, widget.sessionKey);
      }

      if (mounted) setState(() {
        _visible = devices; _perm = perm; _loading = false; _errorMsg = null;
      });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _errorMsg = e.toString(); });
    }
  }

  int get _active => _visible.where((d) => d['online'] == true).length;

  void _copyPairId() {
    if (_pairId.isEmpty) return;
    Clipboard.setData(ClipboardData(text: _pairId));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: kComicRed,
        content: const Text('ID berhasil disalin!',
          style: TextStyle(fontFamily: 'Astral', fontWeight: FontWeight.w900, color: Colors.white)),
        duration: const Duration(seconds: 2)));
  }

  @override
Widget build(BuildContext context) {
  // ✅ BUNGKUS ValueListenableBuilder — biar warna auto refresh pas tema ganti
  return ValueListenableBuilder<AppThemePreset>(
    valueListenable: AppThemeController.instance,
    builder: (context, theme, _) {
      if (_denied) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: NebulaPageBody(child: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: comicCircle(
                      bg: kComicRed,
                      borderWidth: kBorderThick,
                      shadowOffset: kShadowLg,
                    ),
                    child: const Icon(Icons.lock_rounded, size: 56, color: Colors.white),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'AKSES DITOLAK',
                    style: TextStyle(
                      fontFamily: 'Astral',
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      letterSpacing: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'Fitur RAT hanya bisa diakses oleh:\nDeveloper, Founder, Kingz, High Owner, Owner, TK, PARTNER.\n\nRole kamu tidak punya izin untuk membuka halaman ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        height: 1.6,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      decoration: comicBox(
                        bg: kComicRed,
                        borderWidth: kBorderThick,
                        shadowOffset: kShadowMd,
                        radius: kRadiusPill,
                      ),
                      child: const Text(
                        'KEMBALI',
                        style: TextStyle(
                          fontFamily: 'Astral',
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          letterSpacing: 1.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )),
        );
      }

      final denied = _perm != null && !_perm!.approved && !_isOwner;

      return Scaffold(
        backgroundColor: Colors.transparent,
        body: NebulaPageBody(child: SafeArea(child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            decoration: BoxDecoration(
              color: _s1,
              border: Border(bottom: BorderSide(color: _border, width: 2.5)),
            ),
            child: Column(children: [
              Row(children: [
                _statBox('ONLINE', '$_active', _C.green),
                const Spacer(),
                Column(children: [
                  Text('DEVICE DASHBOARD',
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w900,
                    )),
                  Text('@${widget.username}',
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: _C.dim,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    )),
                ]),
                const Spacer(),
                _statBox('TOTAL', '${_visible.length}', _accentL),
              ]),

              // ─── TOMBOL DOWNLOAD APK TARGET ───
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () async {
                  final uri = Uri.parse(_apkDownloadUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _C.green.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _C.green, width: 2),
                  ),
                  child: Row(children: [
                    Icon(Icons.download_rounded, color: _C.green, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('DOWNLOAD APK PERANGKAT',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: _C.green,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            )),
                        const SizedBox(height: 2),
                        Text('Install di HP target untuk mulai memantau',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: _C.dim,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            )),
                      ]),
                    ),
                    Icon(Icons.open_in_new_rounded, color: _C.green, size: 14),
                  ]),
                ),
              ),

              if (_pairId.isNotEmpty) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _copyPairId,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: kComicRed.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kComicRed, width: 2),
                    ),
                    child: Row(children: [
                      Icon(Icons.link_rounded, color: kComicRed, size: 16),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('ID PAIRING (bagikan ke target)',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: _C.dim,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            )),
                        const SizedBox(height: 3),
                        Text(_pairId,
                            style: TextStyle(
                                fontFamily: 'Astral',
                                color: kComicRed,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 3)),
                      ])),
                      Column(children: [
                        Icon(Icons.copy_rounded, color: kComicRed, size: 16),
                        const SizedBox(height: 2),
                        Text('SALIN', style: TextStyle(
                          fontFamily: 'Astral',
                          color: kComicRed,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        )),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 4),
                Text('Tap untuk menyalin ID • Hanya Owner yang memiliki ID ini',
                    style: TextStyle(fontFamily: 'Astral', color: _C.dim, fontSize: 9, fontWeight: FontWeight.w900),
                    textAlign: TextAlign.center),
              ],
            ]),
          ),

          if (_errorMsg != null)
            _banner(Icons.error_rounded, _errorMsg!, kComicRed),
          if (denied && _errorMsg == null)
            _banner(Icons.lock_rounded, 'Akses belum disetujui Owner. Hubungi Owner untuk mendapat akses.', kComicRed),
          if (!_isOwner && !denied && _errorMsg == null && _perm != null && _perm!.approved)
            _banner(Icons.check_circle_rounded, 'Akses diizinkan Owner. Kamu melihat device yang dibagikan.', _C.green),

          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 6), child: Row(children: [
            Text('CONNECTED DEVICES',
                style: TextStyle(
                  fontFamily: 'Astral',
                  color: _C.dim,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                )),
            const Spacer(),
            GestureDetector(
              onTap: () { setState(() { _loading = true; _errorMsg = null; }); _loadAll(); },
              child: Icon(Icons.refresh_rounded, color: kComicRed, size: 18)),
            const SizedBox(width: 12),
            if (_isOwner)
              GestureDetector(
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DevicePermissionManagerPage(
                      sessionKey: widget.sessionKey, allDevices: _visible)));
                  _loadAll();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                      color: kComicRed.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: kComicRed, width: 2)),
                  child: Row(children: [
                    Icon(Icons.manage_accounts_rounded, color: kComicRed, size: 13),
                    const SizedBox(width: 5),
                    Text('Kelola Akses', style: TextStyle(
                      fontFamily: 'Astral',
                      color: kComicRed,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    )),
                  ]))),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Icon(Icons.close_rounded, color: kComicRed, size: 18)),
          ])),

          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: kComicRed))
                : _visible.isEmpty
                    ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.devices_other_rounded, color: _border, size: 52),
                        const SizedBox(height: 14),
                        Text(denied ? 'AKSES DITOLAK' : 'NO DEVICES',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: _C.dim,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              fontSize: 13,
                            )),
                        const SizedBox(height: 6),
                        Text(denied ? 'Hubungi Owner' : 'Belum ada device terhubung',
                            style: TextStyle(
                              fontFamily: 'Astral',
                              color: _C.dim,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            )),
                        if (!denied) ...[
                          const SizedBox(height: 20),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 40),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: kComicRed.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: kComicRed, width: 2)),
                            child: Column(children: [
                              Icon(Icons.info_outline_rounded, color: kComicRed, size: 20),
                              const SizedBox(height: 8),
                              Text('Cara hubungkan device:', style: TextStyle(
                                fontFamily: 'Astral',
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              )),
                              const SizedBox(height: 6),
                              Text('1. Download & install APK target di HP yang ingin dipantau\n2. Buka APK → masukkan ID Pairing di atas\n3. Device otomatis muncul di sini',
                                  style: TextStyle(
                                    fontFamily: 'Astral',
                                    color: _C.dim,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              // ─── TOMBOL DOWNLOAD APK ───
                              GestureDetector(
                                onTap: () async {
                                  final uri = Uri.parse(_apkDownloadUrl);
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  }
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _C.green.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: _C.green, width: 2),
                                  ),
                                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Icon(Icons.download_rounded, color: _C.green, size: 16),
                                    const SizedBox(width: 8),
                                    Text('DOWNLOAD APK PERANGKAT',
                                        style: TextStyle(
                                          fontFamily: 'Astral',
                                          color: _C.green,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1,
                                        )),
                                  ]),
                                ),
                              ),
                            ]),
                          ),
                        ],
                      ]))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 100),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.7),
                        itemCount: _visible.length,
                        itemBuilder: (ctx, i) {
                          final d = _visible[i];
                          final on = d['online'] == true;
                          final sc = on ? _C.green : kComicRed;
                          return GestureDetector(
                            onTap: () => Navigator.push(ctx, MaterialPageRoute(
    builder: (_) => ControlCenterPage(
      targetDevice: d,
      role: widget.role,
      sessionKey: widget.sessionKey,
    ))),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _s1,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: on ? kComicRed : _border, width: 2.5)),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                  Icon(Icons.phone_android_rounded, color: _C.dim, size: 13),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(
                                        border: Border.all(color: sc, width: 1.5),
                                        borderRadius: BorderRadius.circular(6)),
                                    child: Row(children: [
                                      CircleAvatar(radius: 2.5, backgroundColor: sc),
                                      const SizedBox(width: 3),
                                      Text(on ? 'ON' : 'OFF',
                                          style: TextStyle(
                                            fontFamily: 'Astral',
                                            color: sc,
                                            fontSize: 6,
                                            fontWeight: FontWeight.w900,
                                          )),
                                    ])),
                                ]),
                                const Spacer(),
                                Text(d['model'] ?? 'Unknown',
                                    style: TextStyle(
                                      fontFamily: 'Astral',
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(d['id'] ?? '-',
                                    style: TextStyle(
                                      fontFamily: 'Astral',
                                      color: _C.dim,
                                      fontSize: 7,
                                      fontWeight: FontWeight.w900,
                                    ),
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                                const Spacer(),
                                Row(children: [
                                  Icon(Icons.battery_charging_full_rounded, color: _C.dim, size: 10),
                                  const SizedBox(width: 2),
                                  Text('${d['battery'] ??'?'}%',
                                      style: TextStyle(
                                        fontFamily: 'Astral',
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                      )),
                                ]),
                              ]),
                            ),
                          );
                        }),
          ),
        ]))),
      );
    },
  );
}

  Widget _banner(IconData icon, String msg, Color c) => Container(
    margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: c.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: c, width: 2)),
    child: Row(children: [
      Icon(icon, color: c, size: 14), const SizedBox(width: 8),
      Expanded(child: Text(msg,
        style: TextStyle(
          fontFamily: 'Astral',
          color: c,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ))),
    ]));

  Widget _statBox(String l, String v, Color c) => Column(children: [
    Text(l, style: TextStyle(
      fontFamily: 'Astral',
      color: _C.dim,
      fontSize: 8,
      fontWeight: FontWeight.w900,
      letterSpacing: 1,
    )),
    const SizedBox(height: 3),
    Text(v, style: TextStyle(
      fontFamily: 'Astral',
      color: c,
      fontSize: 20,
      fontWeight: FontWeight.w900,
    )),
  ]);
}