// X-ONXY • Saldo user dan Top Up QRIS Averpay.
// API Key Averpay tidak pernah disimpan di APK.
import 'dart:async';
import '../../core/widgets/theme_backdrop.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

final _rupiah =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

class WalletDrawerBalance extends StatefulWidget {
  final String sessionKey;
  final VoidCallback onTap;
  const WalletDrawerBalance(
      {super.key, required this.sessionKey, required this.onTap});
  @override
  State<WalletDrawerBalance> createState() => _WalletDrawerBalanceState();
}

class _WalletDrawerBalanceState extends State<WalletDrawerBalance> {
  int? balance;
  String? message;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/api/wallet/me'), headers: {
        'x-xonxy-key': widget.sessionKey
      }).timeout(const Duration(seconds: 15));
      final obj = jsonDecode(r.body) as Map<String, dynamic>;
      if (mounted)
        setState(() {
          balance =
              obj['valid'] == true ? (obj['balance'] as num?)?.toInt() : null;
          message = obj['valid'] == true ? null : obj['message']?.toString();
        });
    } catch (_) {
      if (mounted) setState(() => message = 'Saldo belum terhubung');
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 15),
        child: Material(
          color: AppThemeController.current.primary,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  CircleAvatar(
                      backgroundColor: AppThemeController.current.secondary,
                      child: Icon(Icons.account_balance_wallet,
                          color: AppThemeController.current.text)),
                  const SizedBox(width: 11),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text('SALDO SAYA',
                            style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w800,
                                fontSize: 11)),
                        const SizedBox(height: 5),
                        Text(
                            balance == null
                                ? (message ?? 'Memuat saldo...')
                                : _rupiah.format(balance),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18)),
                      ])),
                  Icon(Icons.add_circle_rounded,
                      color: AppThemeController.current.secondary, size: 30),
                ])),
          ),
        ),
      );
}

class SaldoPage extends StatefulWidget {
  final String sessionKey;
  const SaldoPage({super.key, required this.sessionKey});
  @override
  State<SaldoPage> createState() => _SaldoPageState();
}

class _SaldoPageState extends State<SaldoPage> {
  // Nominal minimum diatur server melalui config.wallet.minTopup, bukan hardcode APK.
  final amount = TextEditingController();
  int balance = 0, perCreate = 0;
  int? minTopup, maxTopup;
  bool exempt = false, loading = true, creating = false, checking = false;
  bool invoiceFromHistory = false;
  String? message;
  Map<String, dynamic>? invoice;
  Timer? timer;
  // Sisa waktu sebelum invoice QRIS dibatalkan otomatis oleh server.
  int secondsLeft = 0;
  int cancelMinutes = 15;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    timer?.cancel();
    amount.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _req(String path,
      {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    // Terapkan timeout pada Future<Response> sebelum await.
    final responseFuture = body == null
        ? http.get(uri, headers: {'x-xonxy-key': widget.sessionKey})
        : http.post(uri,
            headers: {
              'x-xonxy-key': widget.sessionKey,
              'content-type': 'application/json'
            },
            body: jsonEncode(body));
    final r = await responseFuture.timeout(const Duration(seconds: 25));
    final d = jsonDecode(r.body);
    if (d is! Map<String, dynamic>)
      throw Exception('Respons server tidak valid');
    if (d['valid'] != true)
      throw Exception(d['message'] ?? 'Gagal memuat data');
    return d;
  }

  Future<void> _load() async {
    try {
      final d = await _req('/api/wallet/me');
      if (!mounted) return;
      // Tolak nilai tidak valid: jangan diam-diam memakai nominal minimum lama.
      final serverMin = (d['minTopup'] as num?)?.toInt();
      final serverMax = (d['maxTopup'] as num?)?.toInt();
      if (serverMin == null ||
          serverMin <= 0 ||
          serverMax == null ||
          serverMax < serverMin) {
        throw Exception(
            'Konfigurasi nominal top up dari server tidak tersedia. Hubungi admin.');
      }
      setState(() {
        balance = (d['balance'] as num?)?.toInt() ?? 0;
        perCreate = (d['perCreate'] as num?)?.toInt() ?? 0;
        minTopup = serverMin;
        maxTopup = serverMax;
        exempt = d['exempt'] == true;
        loading = false;
        message = null;
        final pending = d['pendingTopups'];
        if (invoice == null && pending is List && pending.isNotEmpty) {
          invoice = Map<String, dynamic>.from(pending.last as Map);
          invoiceFromHistory = true;
        }
        _syncCancelTimer();
      });
      // Jangan timpa nominal yang sudah diketik sendiri oleh pengguna.
      if (amount.text.trim().isEmpty) amount.text = serverMin.toString();
      if (invoice != null && invoice!['status'] == 'pending') _startCheck();
    } catch (e) {
      if (mounted)
        setState(() {
          loading = false;
          minTopup = null;
          maxTopup = null;
          message = e.toString().replaceFirst('Exception: ', '');
        });
    }
  }

  void _syncCancelTimer() {
    final inv = invoice;
    cancelMinutes = (inv?['cancelMinutes'] as num?)?.toInt() ?? 15;
    secondsLeft = (inv?['secondsLeft'] as num?)?.toInt() ?? 0;
  }

  String get _countdown {
    final m = secondsLeft ~/ 60, s = secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _startCheck() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final inv = invoice;
      if (inv == null || inv['status'] != 'pending') return;
      if (secondsLeft > 0) {
        setState(() => secondsLeft--);
        if (secondsLeft % 12 == 0) _check();
      } else {
        _check();
      }
    });
  }

  Future<void> _cancelInvoice() async {
    final inv = invoice;
    if (inv == null || inv['status'] != 'pending') return;
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Batalkan invoice?'),
                content: Text(
                    'Invoice ${inv['id']} akan dibatalkan dan tidak bisa dibayar lagi. '
                    'Buat QRIS baru jika ingin top up.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Tidak')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Ya, batalkan')),
                ]));
    if (ok != true || !mounted) return;
    setState(() => creating = true);
    try {
      final d = await _req(
          '/api/wallet/topup/${Uri.encodeComponent(inv['id'].toString())}/cancel',
          body: const {});
      if (!mounted) return;
      final updated = Map<String, dynamic>.from(d['invoice'] as Map);
      setState(() {
        invoice = updated;
        balance = (d['balance'] as num?)?.toInt() ?? balance;
        invoiceFromHistory = false;
        _syncCancelTimer();
      });
      timer?.cancel();
      _notify(d['message']?.toString() ?? 'Invoice dibatalkan.');
    } catch (e) {
      _notify(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  Future<void> _topup() async {
    final minimum = minTopup, maximum = maxTopup;
    if (loading || minimum == null || maximum == null) {
      _notify(
          'Batas top up belum berhasil dimuat. Refresh saldo terlebih dahulu.');
      return;
    }
    final value = int.tryParse(amount.text.trim());
    if (value == null || value < minimum || value > maximum) {
      _notify(
          'Nominal top up harus antara ${_rupiah.format(minimum)} - ${_rupiah.format(maximum)}');
      return;
    }
    setState(() => creating = true);
    try {
      final data = await _req('/api/wallet/topup', body: {'amount': value});
      if (!mounted) return;
      setState(() {
        invoice = Map<String, dynamic>.from(data['invoice'] as Map);
        invoiceFromHistory = false;
        message = null;
        _syncCancelTimer();
      });
      _startCheck();
    } catch (e) {
      _notify(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  Future<void> _check() async {
    if (checking || invoice == null || invoice!['status'] != 'pending') return;
    setState(() => checking = true);
    try {
      final d = await _req(
          '/api/wallet/topup/${Uri.encodeComponent(invoice!['id'].toString())}');
      if (!mounted) return;
      final updated = Map<String, dynamic>.from(d['invoice'] as Map);
      setState(() {
        invoice = updated;
        balance = (d['balance'] as num?)?.toInt() ?? balance;
        _syncCancelTimer();
      });
      if (updated['status'] == 'paid') {
        timer?.cancel();
        _notify('Pembayaran berhasil! Saldo sudah bertambah.');
      }
      if (['failed', 'expired', 'cancelled', 'canceled', 'review']
          .contains(updated['status'])) {
        timer?.cancel();
        _notify(updated['status'] == 'cancelled'
            ? 'Invoice dibatalkan otomatis setelah $cancelMinutes menit. Buat QRIS baru untuk top up.'
            : 'Status: ${updated['status']}. Hubungi admin jika sudah membayar.');
      }
    } catch (e) {
      if (mounted)
        setState(() => message = 'Status pembayaran belum bisa diperiksa.');
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  void _notify(String text) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _qrisCard(Map<String, dynamic> inv, dynamic t) {
    final status = (inv['status'] ?? '').toString();
    final pending = status == 'pending';
    final paid = status == 'paid';
    final color = paid ? t.accentGreen : (pending ? t.muted : t.accentRed);
    final label = paid
        ? 'PEMBAYARAN BERHASIL'
        : (pending
            ? 'MENUNGGU PEMBAYARAN'
            : (status == 'cancelled' || status == 'canceled'
                ? 'INVOICE DIBATALKAN'
                : 'INVOICE ${status.toUpperCase()}'));
    final source = inv['qrisImage']?.toString() ?? '';
    final hasQr = source.trim().isNotEmpty;
    return Stack(alignment: Alignment.center, children: [
      if (hasQr)
        Opacity(opacity: pending ? 1 : 0.18, child: _qris(source))
      else
        SizedBox(
          height: 255,
          child: Center(
            child: Icon(pending ? Icons.qr_code_2 : Icons.qr_code_2_outlined,
                size: 96, color: pending ? t.muted : color.withOpacity(0.5)),
          ),
        ),
      if (!pending)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(paid ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: color, size: 34),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 4),
            Text(
                paid
                    ? 'Saldo sudah ditambahkan.'
                    : 'QRIS ini tidak bisa dipakai lagi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.muted, fontSize: 11)),
          ]),
        ),
    ]);
  }

  Widget _statusBadge(Map<String, dynamic> inv, dynamic t) {
    final status = (inv['status'] ?? '').toString();
    final paid = status == 'paid';
    final pending = status == 'pending';
    final color = paid ? t.accentGreen : (pending ? t.muted : t.accentRed);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color)),
      child: Text(status.toUpperCase(),
          style: TextStyle(
              color: color, fontWeight: FontWeight.w900, fontSize: 12)),
    );
  }

  Widget _qris(String source) {
    if (source.startsWith('data:image/')) {
      try {
        return Image.memory(base64Decode(source.split(',').last),
            height: 255, fit: BoxFit.contain);
      } catch (_) {
        return const Text('Gambar QRIS tidak valid');
      }
    }
    if (source.startsWith('https://') || source.startsWith('http://')) {
      return Image.network(source,
          height: 255,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Text('QRIS gagal dibuka'));
    }
    try {
      final Uint8List bytes = base64Decode(source);
      return Image.memory(bytes, height: 255, fit: BoxFit.contain);
    } catch (_) {
      return const Text(
          'Format QRIS belum didukung. Gunakan tautan pembayaran.');
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppThemePreset>(
        valueListenable: AppThemeController.instance,
        builder: (context, t, _) => Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
              title: const Text('SALDO & TOP UP'),
              backgroundColor:
                  AppThemeHelper.isComicPopTheme ? t.card : t.primary,
              foregroundColor: AppThemeHelper.isComicPopTheme
                  ? t.text
                  : (ThemeData.estimateBrightnessForColor(t.primary) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black)),
          body: Stack(children: [
            if (AppThemeHelper.isNebulaTheme)
              const Positioned.fill(child: ThemeBackdrop())
            else if (AppThemeHelper.isComicPopTheme)
              const Positioned.fill(child: ThemeBackdrop()),
            ListView(padding: const EdgeInsets.all(18), children: [
              Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        t.primary,
                        AppThemeHelper.isComicPopTheme
                            ? const Color(0xFFB92129)
                            : const Color(0xFF13244C)
                      ]),
                      borderRadius: BorderRadius.circular(22),
                      border: AppThemeHelper.isComicPopTheme
                          ? Border.all(color: t.border, width: 2.6)
                          : null,
                      boxShadow: AppThemeHelper.isComicPopTheme
                          ? [
                              BoxShadow(
                                  color: t.border, offset: const Offset(5, 5))
                            ]
                          : null),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('SALDO X-ONXY',
                            style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        Text(_rupiah.format(balance),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 31,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 12),
                        Text(
                            exempt
                                ? 'ROLE BEBAS SETORAN'
                                : 'Setoran per create: ${_rupiah.format(perCreate)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ])),
              const SizedBox(height: 18),
              if (message != null)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child:
                        Text(message!, style: TextStyle(color: t.accentRed))),
              if (loading) const Center(child: CircularProgressIndicator()),
              Card(
                  color: t.card,
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TOP UP VIA AVERPAY QRIS',
                                style: TextStyle(
                                    color: t.text,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17)),
                            const SizedBox(height: 10),
                            TextField(
                                controller: amount,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                    labelText: 'Nominal top up (Rp)',
                                    prefixIcon: Icon(Icons.payments),
                                    border: OutlineInputBorder())),
                            const SizedBox(height: 6),
                            Text(
                                minTopup == null || maxTopup == null
                                    ? 'Memuat batas nominal dari server...'
                                    : 'Minimal ${_rupiah.format(minTopup)} • Maksimal ${_rupiah.format(maxTopup)}',
                                style: TextStyle(color: t.muted, fontSize: 12)),
                            const SizedBox(height: 12),
                            SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                    onPressed: (loading ||
                                            creating ||
                                            minTopup == null ||
                                            maxTopup == null)
                                        ? null
                                        : _topup,
                                    icon: const Icon(Icons.qr_code_2),
                                    label: Text(creating
                                        ? 'Membuat invoice...'
                                        : 'BUAT QRIS TOP UP'))),
                          ]))),
              if (invoice != null) ...[
                const SizedBox(height: 18),
                Card(
                    color: t.card,
                    child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(children: [
                          Text('INVOICE ${invoice!['id']}',
                              style: TextStyle(
                                  color: t.text, fontWeight: FontWeight.w800)),
                          if (invoiceFromHistory) ...[
                            const SizedBox(height: 6),
                            Text(
                                'Invoice sebelumnya yang masih pending. Nominal QRIS ini bukan nominal baru yang diketik.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: t.muted, fontSize: 12)),
                          ],
                          const SizedBox(height: 10),
                          Text(
                              _rupiah.format(
                                  invoice!['total'] ?? invoice!['amount'] ?? 0),
                              style: TextStyle(
                                  color: t.text,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 8),
                          _qrisCard(invoice!, t),
                          const SizedBox(height: 8),
                          _statusBadge(invoice!, t),
                          if (invoice!['status'] == 'pending') ...[
                            const SizedBox(height: 6),
                            Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.timer_outlined,
                                      size: 16,
                                      color: secondsLeft <= 60
                                          ? t.accentRed
                                          : t.muted),
                                  const SizedBox(width: 6),
                                  Text('Batal otomatis dalam $_countdown',
                                      style: TextStyle(
                                          color: secondsLeft <= 60
                                              ? t.accentRed
                                              : t.muted,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                ]),
                            const SizedBox(height: 2),
                            Text(
                                'Invoice tidak dibayar akan dibatalkan otomatis setelah $cancelMinutes menit.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: t.muted, fontSize: 11)),
                          ],
                          const SizedBox(height: 8),
                          if (invoice!['status'] == 'pending' &&
                              (invoice!['paymentLink']?.toString() ?? '')
                                  .startsWith('https://'))
                            TextButton.icon(
                                onPressed: () async {
                                  final u = Uri.tryParse(
                                      invoice!['paymentLink'].toString());
                                  if (u != null)
                                    await launchUrl(u,
                                        mode: LaunchMode.externalApplication);
                                },
                                icon: const Icon(Icons.open_in_new),
                                label: const Text('Buka pembayaran')),
                          if (invoice!['status'] == 'pending')
                            Row(children: [
                              Expanded(
                                  child: OutlinedButton.icon(
                                      onPressed: checking ? null : _check,
                                      icon: const Icon(Icons.refresh),
                                      label: Text(checking
                                          ? 'Memeriksa...'
                                          : 'CEK PEMBAYARAN'))),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: OutlinedButton.icon(
                                      onPressed:
                                          creating ? null : _cancelInvoice,
                                      style: OutlinedButton.styleFrom(
                                          foregroundColor: t.accentRed,
                                          side: BorderSide(color: t.accentRed)),
                                      icon: const Icon(Icons.close_rounded),
                                      label: const Text('BATALKAN'))),
                            ])
                          else
                            SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                    onPressed: creating
                                        ? null
                                        : () => setState(() {
                                              invoice = null;
                                              _syncCancelTimer();
                                              timer?.cancel();
                                            }),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('BUAT INVOICE BARU'))),
                          const SizedBox(height: 5),
                          Text(
                              invoice!['status'] == 'pending'
                                  ? 'Saldo bertambah otomatis setelah pembayaran terkonfirmasi oleh Averpay.'
                                  : invoice!['status'] == 'paid'
                                      ? 'Pembayaran terkonfirmasi. Saldo sudah ditambahkan.'
                                      : 'Invoice sudah tidak aktif. Buat invoice baru untuk top up.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: t.muted)),
                        ]))),
              ],
              const SizedBox(height: 15),
              TextButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh saldo')),
            ]),
          ]),
        ),
      );
}
