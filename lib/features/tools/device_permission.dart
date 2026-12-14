import 'dart:convert';
import '../../core/widgets/nebula_holo_ui.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import '../../core/theme/comic_theme.dart';
import '../../api_config.dart';

// ═══════════════════════════════════════════════════════════════════
// ROLE HELPERS
// ═══════════════════════════════════════════════════════════════════
const List<String> _allowedRatRoles = [
  'developer', 'staff', 'mafia', 'high_admin', 'admin_atas', 'moderator', 'founder', 'kingz', 'high owner', 'owner', 'tk', 'admin'
];

const List<String> _deniedRatRoles = [
  'member', 'vip', 'reseller'
];

bool _canAccessRAT(String role) {
  return _allowedRatRoles.contains(role.toLowerCase());
}

bool _isDeniedAccess(String role) {
  return _deniedRatRoles.contains(role.toLowerCase());
}

// ─── Permission Store ─────────────────────────────────────────
class DevicePermissionStore {

  static Future<PermissionResult> getFor(String username, String sessionKey) async {
    if (username.toLowerCase() == 'owner') {
      return PermissionResult(approved: true, allDevices: true, devices: []);
    }
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/devicePerms?key=$sessionKey&username=${Uri.encodeComponent(username)}'),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        if (d['valid'] == true) {
          return PermissionResult(
            approved: d['approved'] == true,
            allDevices: d['allDevices'] == true,
            devices: List<String>.from(d['devices'] ?? []),
          );
        }
      }
    } catch (e) {
      debugPrint('[DevicePerm] getFor error: $e');
    }
    return PermissionResult(approved: false, allDevices: false, devices: []);
  }

  static Future<bool> setPerm(String ownerKey, String username,
      {required bool approved, required bool allDevices, required List<String> devices}) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/setDevicePerm?key=$ownerKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'approved': approved,
          'allDevices': allDevices,
          'devices': devices,
        }),
      ).timeout(const Duration(seconds: 8));
      final d = jsonDecode(res.body);
      return d['valid'] == true;
    } catch (e) {
      debugPrint('[DevicePerm] setPerm error: $e');
      return false;
    }
  }

  static Future<bool> removePerm(String ownerKey, String username) async {
    return setPerm(ownerKey, username,
        approved: false, allDevices: false, devices: []);
  }

  static Future<Map<String, dynamic>> getAll(String ownerKey) async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/listDevicePerms?key=$ownerKey'),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        if (d['valid'] == true) return Map<String, dynamic>.from(d['perms'] ?? {});
      }
    } catch (e) {
      debugPrint('[DevicePerm] getAll error: $e');
    }
    return {};
  }
}

class PermissionResult {
  final bool approved, allDevices;
  final List<String> devices;
  PermissionResult({required this.approved, required this.allDevices, required this.devices});
  bool canSee(String? deviceId) {
    if (!approved) return false;
    if (allDevices) return true;
    return deviceId != null && devices.contains(deviceId);
  }
}

// ─── Owner Permission Manager ─────────────────────────────────
class DevicePermissionManagerPage extends StatefulWidget {
  final String sessionKey;
  final List<dynamic> allDevices;
  const DevicePermissionManagerPage({
    super.key, required this.sessionKey, required this.allDevices});
  @override State<DevicePermissionManagerPage> createState() => _DPMState();
}

class _DPMState extends State<DevicePermissionManagerPage> {
  Map<String, dynamic> _perms = {};
  String _selectedUser = '';
  final _inputCtrl = TextEditingController();
  String _inputVal = '';
  bool _loading = true;
  bool _saving = false;

  @override void initState() { super.initState(); _load(); }
  @override void dispose() { _inputCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await DevicePermissionStore.getAll(widget.sessionKey);
    setState(() { _perms = data; _loading = false; });
  }

  List<String> get _users => _perms.keys.toList();
  bool _approved(String u) => _perms[u]?['approved'] == true;
  bool _hasAll(String u) => _perms[u]?['allDevices'] == true;
  List<String> _devices(String u) => List<String>.from(_perms[u]?['devices'] ?? []);

  Future<void> _addUser(String username) async {
    if (username.trim().isEmpty) return;
    final key = username.trim().toLowerCase();

    if (_isDeniedAccess(key)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Role ini tidak bisa diberi akses RAT!',
            style: TextStyle(fontFamily: 'Astral', fontWeight: FontWeight.w900, color: Colors.white)),
          backgroundColor: kComicRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMd)),
        ));
      }
      return;
    }

    final ok = await DevicePermissionStore.setPerm(
      widget.sessionKey, key,
      approved: true, allDevices: true, devices: [],
    );
    if (ok) {
      await _load();
      setState(() { _selectedUser = key; _inputVal = ''; _inputCtrl.clear(); });
    }
  }

  Future<void> _update(String u, {bool? approved, bool? allDevices, List<String>? devices}) async {
    setState(() => _saving = true);
    final ok = await DevicePermissionStore.setPerm(
      widget.sessionKey, u,
      approved: approved ?? _approved(u),
      allDevices: allDevices ?? _hasAll(u),
      devices: devices ?? _devices(u),
    );
    if (ok) await _load();
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: kComicCream,
      elevation: 0,
      title: Text('Kelola Akses Device',
        style: TextStyle(
          fontFamily: 'Astral',
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w900,
        )),
      iconTheme: IconThemeData(color: kComicRed),
      actions: [
        if (_saving) Padding(padding: const EdgeInsets.only(right: 16),
          child: SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(color: kComicRed, strokeWidth: 2))),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(3),
        child: Container(height: 3, color: kComicBlack)),
    ),
    body: NebulaPageBody(child: _loading
        ? Center(child: CircularProgressIndicator(color: kComicRed))
        : Column(children: [
      Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: Container(
          decoration: BoxDecoration(
            color: comicSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kComicBlack, width: 2)),
          child: TextField(
            controller: _inputCtrl,
            onChanged: (v) => setState(() => _inputVal = v),
            style: TextStyle(
              fontFamily: 'Astral',
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
            decoration: InputDecoration(
              hintText: 'Ketik username...',
              hintStyle: TextStyle(
                fontFamily: 'Astral',
                color: AppThemeController.current.muted,
                fontWeight: FontWeight.w900,
              ),
              prefixIcon: Icon(Icons.person_rounded, color: Colors.white, size: 18),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4)),
          ),
        )),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () => _addUser(_inputVal),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: kComicRed,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kComicBlack, width: 2)),
            child: Text('Tambah', style: TextStyle(
              fontFamily: 'Astral',
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ))),
        ),
      ])),

      if (_users.isEmpty)
        Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.group_off_rounded, color: AppThemeController.current.muted, size: 48),
          const SizedBox(height: 12),
          Text('Belum ada user ditambahkan',
            style: TextStyle(fontFamily: 'Astral', color: Colors.white, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text('Ketik username untuk memberi akses',
            style: TextStyle(fontFamily: 'Astral', color: AppThemeController.current.muted, fontSize: 11, fontWeight: FontWeight.w900)),
        ])))
      else
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pilih User:', style: TextStyle(
            fontFamily: 'Astral',
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          )),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: _users.map((u) {
            final active = u == _selectedUser;
            final appr = _approved(u);
            return GestureDetector(
              onTap: () => setState(() => _selectedUser = u),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: active ? kComicRed : kComicCream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? kComicBlack : (appr ? kComicGreen : kComicRed),
                    width: 2)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(radius: 3.5, backgroundColor: appr ? kComicGreen : kComicRed),
                  const SizedBox(width: 6),
                  Text(u, style: TextStyle(
                    fontFamily: 'Astral',
                    color: active || AppThemeHelper.isNarutoTheme ? Colors.white : kComicBlack,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  )),
                ]),
              ),
            );
          }).toList()),

          if (_selectedUser.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: comicSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kComicBlack, width: 2.5)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    Icon(Icons.person_rounded, color: kComicRed, size: 16),
                    const SizedBox(width: 8),
                    Text(_selectedUser, style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    )),
                  ]),
                  GestureDetector(
                    onTap: () async {
                      await DevicePermissionStore.removePerm(widget.sessionKey, _selectedUser);
                      setState(() => _selectedUser = '');
                      await _load();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: kComicRed.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: kComicRed, width: 2)),
                      child: Text('Hapus', style: TextStyle(
                        fontFamily: 'Astral',
                        color: kComicRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ))),
                  ),
                ]),
                Divider(color: kComicBlack, height: 20, thickness: 2),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Setujui Akses', style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    )),
                    Text(_approved(_selectedUser) ? 'User dapat akses RAT' : 'Akses ditolak',
                      style: TextStyle(
                        fontFamily: 'Astral',
                        color: _approved(_selectedUser) ? kComicGreen : kComicRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      )),
                  ]),
                  Switch(value: _approved(_selectedUser), activeColor: kComicGreen,
                    onChanged: (v) => _update(_selectedUser, approved: v)),
                ]),
              ])),

            if (_approved(_selectedUser) && !_hasAll(_selectedUser)) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: comicSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kComicBlack, width: 2.5)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('Pilih Device', style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    )),
                    const Spacer(),
                    Text('${_devices(_selectedUser).length} dipilih',
                      style: TextStyle(
                        fontFamily: 'Astral',
                        color: kComicRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      )),
                  ]),
                  const SizedBox(height: 10),
                  if (widget.allDevices.isEmpty)
                    Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text('Belum ada device',
                        style: TextStyle(
                          fontFamily: 'Astral',
                          color: AppThemeController.current.muted,
                          fontWeight: FontWeight.w900,
                        ))))
                  else
                    ...widget.allDevices.map((d) {
                      final id = d['id']?.toString() ?? '';
                      final model = d['model']?.toString() ?? 'Unknown';
                      final ip = d['ip']?.toString() ?? '-';
                      final allowed = _devices(_selectedUser).contains(id);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: allowed ? kComicRed.withOpacity(0.1) : kComicCream2,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: allowed ? kComicRed : kComicReadableInk,
                            width: 2)),
                        child: Row(children: [
                          Icon(Icons.phone_android_rounded,
                            color: allowed ? kComicRed : kComicReadableInk, size: 16),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(model, style: TextStyle(
                              fontFamily: 'Astral',
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            )),
                            Text('ID: $id  •  IP: $ip', style: TextStyle(
                              fontFamily: 'Astral',
                              color: AppThemeController.current.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            )),
                          ])),
                          Checkbox(
                            value: allowed,
                            activeColor: kComicRed,
                            checkColor: Colors.white,
                            side: BorderSide(color: kComicBlack, width: 2),
                            onChanged: (v) async {
                              final cur = List<String>.from(_devices(_selectedUser));
                              if (v == true) { if (!cur.contains(id)) cur.add(id); }
                              else cur.remove(id);
                              await _update(_selectedUser, devices: cur);
                            }),
                        ]));
                    }).toList(),
                ])),
            ],
          ],
        ]))),
    ])),
  );
}