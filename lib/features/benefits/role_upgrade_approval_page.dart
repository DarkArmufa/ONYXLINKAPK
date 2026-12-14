import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

// Backend tetap melakukan pengecekan role staff/developer pada setiap request.
class RoleUpgradeApprovalPage extends StatefulWidget {
  const RoleUpgradeApprovalPage({super.key, required this.sessionKey});
  final String sessionKey;

  @override
  State<RoleUpgradeApprovalPage> createState() => _RoleUpgradeApprovalPageState();
}

class _RoleUpgradeApprovalPageState extends State<RoleUpgradeApprovalPage> {
  final _client = http.Client();
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  String? _error;
  String? _processing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await _client.get(Uri.parse('$baseUrl/api/role-upgrades/admin/pending'),
        headers: {'x-xonxy-key': widget.sessionKey}).timeout(const Duration(seconds: 17));
      final data = jsonDecode(res.body);
      if (data is! Map || data['valid'] != true || data['orders'] is! List) {
        throw StateError((data is Map ? data['message'] : null)?.toString() ?? 'Daftar persetujuan gagal dimuat.');
      }
      if (!mounted) return;
      setState(() => _orders = (data['orders'] as List).whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row)).toList());
    } catch (e) {
      if (mounted) setState(() => _error = e is StateError ? e.message : 'Server tidak merespons.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(Map<String, dynamic> order, bool approve) async {
    final theme = AppThemeController.current;
    final decision = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: theme.surface,
      title: Text(approve ? 'Setujui upgrade?' : 'Tolak upgrade?', style: TextStyle(color: theme.text)),
      content: Text('Akun ${order['username']} → ${order['targetLabel']}. '
        'Pembayaran sudah diverifikasi. ${approve ? 'Role akan diubah.' : 'Role tidak diubah; penyelesaian dana harus ditangani admin.'}',
        style: TextStyle(color: theme.text)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('BATAL')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(approve ? 'SETUJUI' : 'TOLAK')),
      ],
    ));
    if (decision != true || !mounted) return;
    final id = (order['id'] ?? '').toString();
    setState(() => _processing = id);
    try {
      final res = await _client.post(
        Uri.parse('$baseUrl/api/role-upgrades/admin/orders/${Uri.encodeComponent(id)}/decision'),
        headers: {'content-type':'application/json', 'x-xonxy-key': widget.sessionKey},
        body: jsonEncode({'approve': approve}),
      ).timeout(const Duration(seconds: 18));
      final data = jsonDecode(res.body);
      if (data is! Map || data['valid'] != true) {
        throw StateError((data is Map ? data['message'] : null)?.toString() ?? 'Keputusan gagal disimpan.');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        data['order'] is Map && data['order']['status'] == 'paid' ? 'Upgrade berhasil disetujui.'
          : approve ? 'Order perlu ditinjau admin.' : 'Order ditolak.')));
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e is StateError ? e.message : 'Gagal menghubungi server.')));
    } finally {
      if (mounted) setState(() => _processing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    return Scaffold(backgroundColor: AppThemeHelper.isNarutoTheme ? Colors.transparent : theme.background,
      appBar: AppBar(title: const Text('PERSETUJUAN UPGRADE'),
        backgroundColor: theme.surface, foregroundColor: theme.text,
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))]),
      body: RefreshIndicator(onRefresh: _load, child: ListView(
        padding: const EdgeInsets.all(17),
        children: [
          Text('PEMBAYARAN TERVERIFIKASI', style: TextStyle(color: theme.text,
            fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Text('Hanya pesanan yang sudah dibayar dan membutuhkan persetujuan.',
            style: TextStyle(color: theme.muted)),
          const SizedBox(height: 16),
          if (_loading) Center(child: CircularProgressIndicator(color: theme.primary)),
          if (_error != null) Text(_error!, style: TextStyle(color: theme.accentRed)),
          if (!_loading && _error == null && _orders.isEmpty) Text('Belum ada order yang menunggu persetujuan.',
            style: TextStyle(color: theme.muted)),
          for (final order in _orders) ...[
            Container(padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: theme.card, borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.border.withOpacity(.45))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${order['username']} → ${order['targetLabel']}',
                  style: TextStyle(color: theme.text, fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 8),
                Text('Order: ${order['id']}', style: TextStyle(color: theme.muted, fontSize: 11)),
                const SizedBox(height: 5),
                Text('Nominal dasar: Rp${order['price']}', style: TextStyle(color: theme.text)),
                const SizedBox(height: 13),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(
                    onPressed: _processing == null ? () => _decide(order, false) : null,
                    icon: const Icon(Icons.close_rounded), label: const Text('TOLAK'),
                    style: OutlinedButton.styleFrom(foregroundColor: theme.text))),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton.icon(
                    onPressed: _processing == null ? () => _decide(order, true) : null,
                    icon: const Icon(Icons.check_rounded), label: const Text('SETUJUI'),
                    style: FilledButton.styleFrom(backgroundColor: theme.primary,
                      foregroundColor: ThemeData.estimateBrightnessForColor(theme.primary) == Brightness.dark
                        ? Colors.white : Colors.black))),
                ]),
              ])),
            const SizedBox(height: 11),
          ],
        ],
      )),
    );
  }
}
