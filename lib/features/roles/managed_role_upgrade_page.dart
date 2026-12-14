import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

class ManagedRoleUpgradeButton extends StatelessWidget {
  final String sessionKey;
  final Future<void> Function() onUpdated;
  const ManagedRoleUpgradeButton(
      {super.key, required this.sessionKey, required this.onUpdated});
  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: t.primary,
                side: BorderSide(color: t.primary),
                padding: const EdgeInsets.all(15)),
            icon: const Icon(Icons.upgrade_rounded),
            label: const Text('UPGRADE ROLE VIA SALDO'),
            onPressed: () async {
              final updated = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          ManagedRoleUpgradePage(sessionKey: sessionKey)));
              if (updated == true && context.mounted) await onUpdated();
            },
          ),
        ));
  }
}

class ManagedRoleUpgradePage extends StatefulWidget {
  final String sessionKey;
  const ManagedRoleUpgradePage({super.key, required this.sessionKey});
  @override
  State<ManagedRoleUpgradePage> createState() => _ManagedRoleUpgradePageState();
}

class _ManagedRoleUpgradePageState extends State<ManagedRoleUpgradePage> {
  final _username = TextEditingController();
  final _voucher = TextEditingController();
  final _money =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  Map<String, dynamic>? _catalog;
  String? _error;
  bool _busy = false;
  Map<String, String> get _headers =>
      {'x-xonxy-key': widget.sessionKey, 'Content-Type': 'application/json'};
  String money(dynamic n) => _money.format(n is num ? n : 0);
  @override
  void dispose() {
    _username.dispose();
    _voucher.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_busy || _username.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _catalog = null;
    });
    try {
      final params = <String, String>{'username': _username.text.trim()};
      final vc = _voucher.text.trim().toUpperCase();
      if (vc.isNotEmpty) params['voucher'] = vc;
      final uri = Uri.parse('$baseUrl/api/role-upgrades/saldo-catalog/admin')
          .replace(queryParameters: params);
      final res = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        if (data['valid'] == true) {
          _catalog = data;
          if (data['voucher'] is Map)
            _voucher.text = (data['voucher']['code'] ?? '').toString();
        } else {
          _error = data['message']?.toString() ?? 'Gagal mencari akun.';
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'API tidak dapat dihubungi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upgrade(Map<String, dynamic> choice) async {
    if (_busy || _catalog == null || choice['canAfford'] != true) return;
    final c = _catalog!;
    setState(() => _busy = true);
    try {
      final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const Text('Konfirmasi Upgrade'),
                content: Text(
                    '${c['username']}\n${c['currentLabel']} → ${choice['label']}\n\n'
                    '${c['voucher'] is Map ? 'Harga normal: ${money(choice['listPrice'] ?? 0)}\n'
                        'Voucher ${c['voucher']['code']} (-${c['voucher']['percent']}%)\nHemat: ${money(c['voucher']['discount'] ?? 0)}\n' : ''}'
                    'Biaya satu kali: ${money(choice['price'])}\nSaldo dipotong dari akun kamu. Masa aktif tetap.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('BATAL')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('UPGRADE'))
                ],
              ));
      if (confirm != true || !mounted) return;
      final res = await http
          .post(Uri.parse('$baseUrl/api/role-upgrades/saldo-checkout/admin'),
              headers: _headers,
              body: jsonEncode({
                'username': c['username'],
                'role': choice['role'],
                'expectedRole': c['currentRole'],
                'expectedPrice': choice['price'],
                if ((_voucher.text.trim()).isNotEmpty)
                  'voucher': _voucher.text.trim().toUpperCase()
              }))
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      if (data['valid'] == true) {
        setState(() {
          _catalog = null;
          _error = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Upgrade berhasil: ${data['toLabel']} • Biaya ${money(data['charged'])} • Sisa ${money(data['actorRemainingBalance'])}')));
        Navigator.pop(context, true);
      } else {
        setState(() {
          _catalog = null;
          _error =
              data['message']?.toString() ?? 'Upgrade gagal. Cari ulang akun.';
        });
      }
    } catch (_) {
      if (mounted)
        setState(() {
          _catalog = null;
          _error =
              'Status belum diketahui. Cari ulang akun untuk memeriksa hasil sebelum mencoba lagi.';
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    final c = _catalog;
    final choices = (c?['upgrades'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
          backgroundColor: t.surface,
          foregroundColor: t.text,
          title: const Text('Upgrade Role')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(18), children: [
        Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: t.border)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.manage_accounts_rounded, color: t.primary, size: 36),
              const SizedBox(height: 8),
              Text('Cari akun yang ingin diupgrade',
                  style: TextStyle(
                      color: t.text,
                      fontSize: 19,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                  'Bayar patungan satu kali dari saldo pengelola. Hanya role lebih tinggi yang diizinkan.',
                  style: TextStyle(color: t.muted)),
              const SizedBox(height: 16),
              TextField(
                  controller: _username,
                  enabled: !_busy,
                  style: TextStyle(color: t.text),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  onChanged: (_) {
                    if (_catalog != null || _error != null)
                      setState(() {
                        _catalog = null;
                        _error = null;
                      });
                  },
                  decoration: InputDecoration(
                      labelText: 'Username akun',
                      prefixIcon: Icon(Icons.person_search, color: t.primary),
                      border: const OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(
                  controller: _voucher,
                  enabled: !_busy,
                  style: TextStyle(color: t.text),
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) {
                    if (_catalog != null || _error != null)
                      setState(() {
                        _catalog = null;
                        _error = null;
                      });
                  },
                  decoration: InputDecoration(
                      labelText: 'Kode voucher (opsional)',
                      hintText: 'VOUCHER10',
                      prefixIcon:
                          Icon(Icons.local_offer_rounded, color: t.primary),
                      suffixIcon: _voucher.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () => setState(() {
                                    _voucher.clear();
                                    _catalog = null;
                                    _error = null;
                                  }),
                              color: t.muted),
                      border: const OutlineInputBorder())),
              const SizedBox(height: 12),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: t.primary,
                          foregroundColor:
                              ThemeData.estimateBrightnessForColor(t.primary) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black),
                      onPressed: _busy ? null : _search,
                      icon: const Icon(Icons.search),
                      label: const Text('CARI USER'))),
            ])),
        if (_busy) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(color: t.primary)
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: t.accentRed))
        ],
        if (c != null) ...[
          const SizedBox(height: 16),
          Card(
              color: t.card,
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${c['username']}',
                            style: TextStyle(
                                color: t.text,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        Text('Role sekarang: ${c['currentLabel']}',
                            style: TextStyle(color: t.primary)),
                        const Divider(),
                        Text('Saldo kamu: ${money(c['balance'])}',
                            style: TextStyle(color: t.text)),
                        if (c['voucher'] is Map) ...[
                          const SizedBox(height: 4),
                          Row(children: [
                            Icon(Icons.local_offer_rounded,
                                size: 14, color: t.primary),
                            const SizedBox(width: 5),
                            Expanded(
                                child: Text(
                                    'Voucher ${c['voucher']['code']} • potongan ${c['voucher']['percent']}%',
                                    style: TextStyle(
                                        color: t.primary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)))
                          ]),
                        ] else if ('${c['voucherMessage'] ?? ''}'
                            .isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('${c['voucherMessage']}',
                              style:
                                  TextStyle(color: t.accentRed, fontSize: 11)),
                        ],
                        Text(
                            c['exempt'] == true
                                ? 'Bebas biaya (Developer/Staff)'
                                : 'Biaya sekali: ${money(c['price'])}',
                            style: TextStyle(color: t.muted)),
                      ]))),
          const SizedBox(height: 12),
          if (choices.isEmpty)
            Text(
                'Tidak ada role lebih tinggi yang dapat kamu berikan ke akun ini.',
                style: TextStyle(color: t.muted)),
          for (final choice in choices)
            Card(
                color: t.card,
                child: ListTile(
                    leading: Icon(Icons.upgrade, color: t.primary),
                    title: Text('${choice['label']}',
                        style: TextStyle(
                            color: t.text, fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${(choice['discount'] ?? 0) > 0 ? '${money(choice['listPrice'] ?? 0)} → ' : ''}${choice['canAfford'] == true ? money(choice['price']) : 'Saldo kurang • ${money(choice['price'])}'}',
                        style: TextStyle(
                            color: choice['canAfford'] == true
                                ? t.muted
                                : t.accentRed)),
                    trailing: Icon(Icons.chevron_right, color: t.primary),
                    enabled: !_busy && choice['canAfford'] == true,
                    onTap: () => _upgrade(choice))),
        ],
      ])),
    );
  }
}
