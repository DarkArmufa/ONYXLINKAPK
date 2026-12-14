import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

// QRIS diambil dari invoice backend; token Averpay TIDAK ada di Flutter.
class RoleUpgradePaymentSheet extends StatefulWidget {
  const RoleUpgradePaymentSheet({
    super.key,
    required this.sessionKey,
    required this.order,
    required this.onOrderChanged,
  });

  final String sessionKey;
  final Map<String, dynamic> order;
  final VoidCallback onOrderChanged;

  @override
  State<RoleUpgradePaymentSheet> createState() => _RoleUpgradePaymentSheetState();
}

class _RoleUpgradePaymentSheetState extends State<RoleUpgradePaymentSheet> {
  final http.Client _client = http.Client();
  late Map<String, dynamic> _order = Map<String, dynamic>.from(widget.order);
  Timer? _timer;
  bool _checking = false;
  String? _error;
  bool _notified = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _checkStatus());
    // Status awal bisa sudah berubah setelah pengguna kembali ke aplikasi.
    Future<void>.microtask(_checkStatus);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _client.close();
    super.dispose();
  }

  String _rupiah(dynamic number) {
    final digits = (number is num ? number.toInt() : int.tryParse('$number') ?? 0).toString();
    final chunks = <String>[];
    for (var i = digits.length; i > 0; i -= 3) {
      chunks.insert(0, digits.substring(i - 3 < 0 ? 0 : i - 3, i));
    }
    return 'Rp${chunks.join('.')}';
  }

  Future<void> _checkStatus() async {
    if (_checking || !mounted) return;
    final status = (_order['status'] ?? '').toString();
    if (['paid', 'rejected', 'expired', 'failed', 'cancelled', 'paid_review'].contains(status)) {
      _timer?.cancel();
      return;
    }
    setState(() { _checking = true; _error = null; });
    try {
      final id = Uri.encodeComponent((_order['id'] ?? '').toString());
      final resp = await _client.get(Uri.parse('$baseUrl/api/role-upgrades/orders/$id'),
        headers: {'x-xonxy-key': widget.sessionKey},
      ).timeout(const Duration(seconds: 18));
      final body = jsonDecode(resp.body);
      if (body is! Map || body['valid'] != true || body['order'] is! Map) {
        throw StateError((body is Map ? body['message'] : null)?.toString() ?? 'Status belum tersedia.');
      }
      final updated = Map<String, dynamic>.from(body['order'] as Map);
      if (!mounted) return;
      setState(() => _order = updated);
      final newStatus = (updated['status'] ?? '').toString();
      if (!['pending', 'paid_awaiting_approval'].contains(newStatus)) _timer?.cancel();
      if (!_notified && newStatus != 'pending') {
        _notified = true;
        widget.onOrderChanged();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e is StateError ? e.message : 'Jaringan sedang bermasalah. Coba cek lagi.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Widget _qris(String source) {
    if (source.startsWith('https://')) {
      return Image.network(source, height: 252, width: 252, fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Text('Gambar QRIS gagal dimuat', style: TextStyle(color: Colors.white)));
    }
    try {
      final b64 = source.startsWith('data:image/') ? source.split(',').last : source;
      final Uint8List data = base64Decode(b64);
      return Image.memory(data, height: 252, width: 252, fit: BoxFit.contain);
    } catch (_) {
      return const Text('Gambar QRIS tidak tersedia. Gunakan link pembayaran.',
        style: TextStyle(color: Colors.white), textAlign: TextAlign.center);
    }
  }

  Future<void> _openPaymentLink() async {
    final url = (_order['paymentLink'] ?? '').toString();
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link pembayaran tidak dapat dibuka.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    final status = (_order['status'] ?? 'pending').toString();
    final paid = status == 'paid';
    final approval = status == 'paid_awaiting_approval';
    final isPending = status == 'pending';
    final problem = ['expired', 'failed', 'cancelled', 'rejected', 'paid_review'].contains(status);
    final heading = paid ? 'UPGRADE BERHASIL' : approval ? 'MENUNGGU PERSETUJUAN'
      : problem ? 'PERLU TINDAKAN' : 'BAYAR VIA AVERPAY';
    final sub = (_order['message'] ?? '').toString();
    final ink = theme.text;
    final accent = theme.primary;
    return SafeArea(top: false, child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .91),
        decoration: BoxDecoration(color: theme.surface,
          border: Border.all(color: theme.border.withOpacity(.6)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 13, 20, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 48, height: 5, decoration: BoxDecoration(color: theme.muted.withOpacity(.4), borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 17),
            CircleAvatar(radius: 25, backgroundColor: accent.withOpacity(.15),
              child: Icon(paid ? Icons.verified_rounded : approval ? Icons.hourglass_top_rounded : Icons.qr_code_2_rounded,
                color: accent, size: 30)),
            const SizedBox(height: 10),
            Text(heading, textAlign: TextAlign.center, style: TextStyle(color: ink, fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 8),
            Text('Upgrade ke ${_order['targetLabel'] ?? _order['targetRole']}',
              style: TextStyle(color: theme.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Text(_rupiah(_order['total'] ?? _order['price']),
              style: TextStyle(color: accent, fontSize: 29, fontWeight: FontWeight.w900)),
            if (_order['total'] != _order['price']) ...[
              const SizedBox(height: 5),
              Text('Harga role ${_rupiah(_order['price'])} • termasuk biaya pembayaran',
                textAlign: TextAlign.center, style: TextStyle(color: theme.muted, fontSize: 11)),
            ],
            const SizedBox(height: 16),
            if (isPending) ...[
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: AppThemeController.current.card, borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFDBDEE5), width: 2)),
                child: _qris((_order['qrisImage'] ?? '').toString()),
              ),
              const SizedBox(height: 13),
              Text('Scan QRIS pakai aplikasi pembayaran. Jangan bayar dua kali.',
                textAlign: TextAlign.center, style: TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 12)),
              if ((_order['expiredAt'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 7),
                Text('Berlaku sampai: ${_order['expiredAt']}', style: TextStyle(color: theme.muted, fontSize: 11)),
              ],
              const SizedBox(height: 11),
              if ((_order['paymentLink'] ?? '').toString().startsWith('https://'))
                OutlinedButton.icon(onPressed: _openPaymentLink,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('BUKA HALAMAN PEMBAYARAN'),
                  style: OutlinedButton.styleFrom(foregroundColor: ink)),
            ] else ...[
              Container(width: double.infinity, padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: theme.card, borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.border.withOpacity(.35))),
                child: Text(sub.isNotEmpty ? sub : paid ? 'Role berhasil diperbarui. Muat ulang halaman untuk melihat role baru.'
                  : approval ? 'Pembayaran sudah valid. Pengelola akan memutuskan upgrade ini.'
                  : 'Hubungi pengelola kalau saldo sudah terpotong.',
                  style: TextStyle(color: ink, height: 1.45), textAlign: TextAlign.center)),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: theme.accentRed), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: _checking ? null : _checkStatus,
              icon: _checking ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
              label: Text(_checking ? 'MENGECEK...' : 'CEK STATUS PEMBAYARAN'),
              style: FilledButton.styleFrom(backgroundColor: accent,
                foregroundColor: ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
                  ? Colors.white : Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 15)),
            )),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.pop(context),
              child: Text('KEMBALI KE DAFTAR ROLE', style: TextStyle(color: ink, fontWeight: FontWeight.bold))),
          ]),
        ),
      ),
    ));
  }
}
