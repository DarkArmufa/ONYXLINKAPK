import '../../core/config/xonxy_role_labels.dart';
import '../../core/theme/app_theme.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../api_config.dart';

// Harga role dan paket SELALU berasal dari API X-ONXY/config.js.
// API Key Averpay tidak pernah dimasukkan ke APK.
Color get _bg => AppThemeController.current.background;
Color get _blue => AppThemeController.current.primary;
// _dark dipakai sebagai warna TEKS utama. Dulu keliru memakai surface
// (sama dengan latar panel) sehingga judul & label tidak terlihat.
Color get _dark => AppThemeController.current.text;
Color get _muted => AppThemeController.current.muted;

/// Warna teks/ikon di atas tombol ber-primary: gelap untuk primary terang
/// (hijau/oranye), putih untuk primary gelap. Menjaga kontras tetap tinggi.
Color get _onPrimary {
  final c = AppThemeController.current.primary;
  final l = (0.2126 * c.red + 0.7152 * c.green + 0.0722 * c.blue) / 255;
  return l > 0.55 ? const Color(0xFF07101F) : Colors.white;
}

Color get _stroke => AppThemeController.current.border;

class _AccessPlan {
  final String id, label;
  final int days, price, listPrice, discount;
  const _AccessPlan(
      {required this.id,
      required this.label,
      required this.days,
      required this.price,
      this.listPrice = 0,
      this.discount = 0});
  bool get discounted => discount > 0 && listPrice > price;
  factory _AccessPlan.fromJson(Map<String, dynamic> j) => _AccessPlan(
        id: (j['id'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        days: int.tryParse('${j['days']}') ?? 30,
        price: int.tryParse('${j['price']}') ?? 0,
        listPrice: int.tryParse('${j['listPrice']}') ?? 0,
        discount: int.tryParse('${j['discount']}') ?? 0,
      );
}

class _AccessRole {
  final String role, label;
  final List<_AccessPlan> plans;
  const _AccessRole(
      {required this.role, required this.label, required this.plans});
  factory _AccessRole.fromJson(Map<String, dynamic> j) => _AccessRole(
        role: (j['role'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        plans: ((j['plans'] as List?) ?? const [])
            .map((p) =>
                _AccessPlan.fromJson(Map<String, dynamic>.from(p as Map)))
            .toList(),
      );
}

String _rupiah(int amount) =>
    'Rp ${NumberFormat.decimalPattern('id_ID').format(amount)}';

// Menyimpan batas retry selama proses aplikasi masih berjalan, termasuk
// jika bottom sheet ditutup kemudian dibuka lagi. Ini menghormati limit API,
// bukan mencoba menghindarinya.
DateTime? _nextInvoiceAttemptAt;

int _invoiceWaitSeconds() {
  final until = _nextInvoiceAttemptAt;
  if (until == null) return 0;
  final remainingMs = until.difference(DateTime.now()).inMilliseconds;
  return remainingMs <= 0 ? 0 : (remainingMs / 1000).ceil();
}

String _invoiceWaitLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
}

bool _isInvoiceRateLimited(int status, String message) {
  final normalized = message.toLowerCase();
  return status == 429 ||
      normalized.contains('terlalu banyak invoice') ||
      normalized.contains('too many invoice') ||
      normalized.contains('too many requests') ||
      normalized.contains('rate limit') ||
      normalized.contains('coba lagi setelah 10 menit');
}

// Prioritaskan durasi resmi dari server jika ada; fallback 10 menit
// digunakan hanya untuk error invoice-limit yang ditunjukkan API.
Duration _invoiceRetryDelay(http.Response response, Map<String, dynamic> body) {
  final header = response.headers['retry-after'];
  final headerSeconds = int.tryParse(header?.trim() ?? '');
  if (headerSeconds != null && headerSeconds > 0) {
    return Duration(seconds: headerSeconds);
  }
  final candidates = [
    body['retryAfterSeconds'],
    body['retry_after_seconds'],
    body['remainingSeconds'],
    body['retryAfter'],
    body['retry_after'],
  ];
  for (final value in candidates) {
    if (value is num && value > 0) return Duration(seconds: value.ceil());
    final seconds = int.tryParse(value?.toString() ?? '');
    if (seconds != null && seconds > 0) return Duration(seconds: seconds);
  }
  return const Duration(minutes: 10);
}

class _BuyAksesSheet extends StatefulWidget {
  const _BuyAksesSheet();
  @override
  State<_BuyAksesSheet> createState() => _BuyAksesSheetState();
}

class _BuyAksesSheetState extends State<_BuyAksesSheet> {
  List<_AccessRole> _roles = [];
  int _roleIndex = 0;
  int _planIndex = 0;
  bool _loading = true;
  bool _working = false;
  bool _providerReady = false;
  String? _error;
  Map<String, dynamic>? _order;
  String? _token;
  Timer? _pollTimer;
  Timer? _cooldownTimer;
  bool _checkingStatus = false;
  String _voucherCode = '';
  int _voucherPercent = 0;
  String? _voucherMessage;
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _http = http.Client();

  @override
  void initState() {
    super.initState();
    _startCooldownTicker();
    _loadCatalog();
  }

  void _startCooldownTicker() {
    _cooldownTimer?.cancel();
    if (_invoiceWaitSeconds() == 0) return;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {});
      if (_invoiceWaitSeconds() == 0) timer.cancel();
    });
  }

  void _applyInvoiceCooldown(Duration delay) {
    final limit = DateTime.now().add(delay);
    if (_nextInvoiceAttemptAt == null ||
        limit.isAfter(_nextInvoiceAttemptAt!)) {
      _nextInvoiceAttemptAt = limit;
    }
    _startCooldownTicker();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _pollTimer?.cancel();
    _http.close();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      final catalogUri = Uri.parse('$baseUrl/api/averpay/catalog').replace(
          queryParameters:
              _voucherCode.isEmpty ? null : {'voucher': _voucherCode});
      final response =
          await _http.get(catalogUri).timeout(const Duration(seconds: 20));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['valid'] != true)
        throw Exception(body['message'] ?? 'Gagal memuat harga');
      if (!mounted) return;
      final list = ((body['roles'] as List?) ?? const [])
          .map((r) => _AccessRole.fromJson(Map<String, dynamic>.from(r as Map)))
          .where((r) => r.plans.isNotEmpty)
          .toList();
      setState(() {
        _roles = list;
        _roleIndex = 0;
        _planIndex = 0;
        _providerReady = body['ready'] == true;
        final vc = body['voucher'];
        _voucherPercent =
            vc is Map ? (int.tryParse('${vc['percent']}') ?? 0) : 0;
        _voucherMessage = (body['voucherMessage'] ?? '').toString();
        _loading = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _loading = false;
          _error =
              'Tidak bisa mengambil harga dari API. Periksa koneksi/server.';
        });
    }
  }

  Future<void> _checkout() async {
    // Validasi lokal sebelum mengirim permintaan agar tidak membuat invoice
    // duplikat karena tap berulang atau limit dari backend.
    if (_working ||
        _order != null ||
        !_providerReady ||
        _invoiceWaitSeconds() > 0 ||
        _roles.isEmpty ||
        !_form.currentState!.validate()) return;
    final role = _roles[_roleIndex];
    final plan = role.plans[_planIndex];
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final response = await _http
          .post(
            Uri.parse('$baseUrl/api/averpay/checkout'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'role': role.role,
              'planId': plan.id,
              'username': _username.text.trim(),
              'password': _password.text,
              if (_voucherCode.isNotEmpty) 'voucher': _voucherCode,
            }),
          )
          .timeout(const Duration(seconds: 30));
      Map<String, dynamic> body;
      try {
        final decoded = jsonDecode(response.body);
        body = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : <String, dynamic>{};
      } catch (_) {
        body = <String, dynamic>{};
      }
      final message = (body['message'] ?? body['error'] ?? '').toString();
      if (_isInvoiceRateLimited(response.statusCode, message)) {
        if (!mounted) return;
        _applyInvoiceCooldown(_invoiceRetryDelay(response, body));
        setState(() => _error = 'Server membatasi pembuatan invoice sementara. '
            'Tunggu hitung mundur selesai sebelum mencoba pembayaran lagi. '
            'Jangan menekan tombol berulang kali.');
        return;
      }
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          body['valid'] != true) {
        throw Exception(message.isNotEmpty
            ? message
            : 'Gagal membuat invoice (HTTP ${response.statusCode}).');
      }
      final order = body['order'];
      if (order is! Map ||
          order['orderId'] == null ||
          body['accessToken'] == null) {
        throw Exception(
            'Data invoice dari server belum lengkap. Jangan langsung membuat invoice baru; periksa transaksi pada server.');
      }
      if (!mounted) return;
      setState(() {
        _order = Map<String, dynamic>.from(order);
        _token = body['accessToken'].toString();
      });
      _pollTimer?.cancel();
      _pollTimer =
          Timer.periodic(const Duration(seconds: 7), (_) => _checkStatus());
    } on TimeoutException {
      if (mounted)
        setState(() => _error =
            'Server tidak merespons dalam 30 detik. Invoice mungkin sudah dibuat. '
                'Periksa transaksi terlebih dahulu sebelum mengulangi pembayaran.');
    } catch (e) {
      if (mounted)
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _working = false);
    }
    if (_order != null) await _checkStatus();
  }

  Future<void> _checkStatus() async {
    if (_order == null || _token == null || _working || _checkingStatus) return;
    final id = _order!['orderId']?.toString() ?? '';
    if (id.isEmpty) return;
    _checkingStatus = true;
    try {
      final response = await _http.get(
        Uri.parse('$baseUrl/api/averpay/orders/${Uri.encodeComponent(id)}'),
        headers: {'x-order-token': _token!},
      ).timeout(const Duration(seconds: 25));
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['valid'] != true) return;
      if (!mounted) return;
      final item = Map<String, dynamic>.from(body['order'] as Map);
      setState(() => _order = item);
      if (['paid', 'paid_review', 'expired', 'failed', 'cancelled']
          .contains(item['status'])) {
        _pollTimer?.cancel();
      }
    } catch (_) {
      // Jika koneksi lambat, polling berikutnya akan mencoba ulang.
    } finally {
      _checkingStatus = false;
    }
  }

  Future<void> _openPayment() async {
    final value = _order?['paymentLink']?.toString() ?? '';
    final url = Uri.tryParse(value);
    if (url != null && (url.scheme == 'https' || url.scheme == 'http')) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Widget _panel({required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppThemeController.current.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _stroke, width: 1.5)),
        child: child,
      );

  Widget _invoice() {
    final order = _order!;
    final status = order['status']?.toString() ?? 'pending';
    final paid = order['accountCreated'] == true;
    final failed =
        ['expired', 'failed', 'cancelled', 'paid_review'].contains(status);
    final qr = order['qrisImage']?.toString() ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('PEMBAYARAN AVERPAY',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w900, color: _dark)),
      const SizedBox(height: 12),
      _panel(
          child: Column(children: [
        Text(
            paid
                ? '✅ AKUN BERHASIL DIBUAT'
                : failed
                    ? '⚠️ PEMBAYARAN PERLU DICEK'
                    : '⌛ MENUNGGU PEMBAYARAN',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w900, color: _dark)),
        const SizedBox(height: 12),
        if (!paid && !failed && qr.startsWith('https://'))
          Image.network(qr,
              height: 240,
              width: 240,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Text(
                  'Gambar QRIS tidak dapat ditampilkan',
                  style: TextStyle(color: _muted))),
        const SizedBox(height: 12),
        Text('Total bayar: ${_rupiah(int.tryParse('${order['total']}') ?? 0)}',
            style: TextStyle(
                fontSize: 19, fontWeight: FontWeight.w900, color: _blue)),
        const SizedBox(height: 6),
        Text('Role: ${order['role']} • Paket: ${order['plan']}',
            textAlign: TextAlign.center, style: TextStyle(color: _dark)),
        Text('Username: ${order['username']}',
            textAlign: TextAlign.center, style: TextStyle(color: _dark)),
        const SizedBox(height: 8),
        Text('Invoice: ${order['orderId']}',
            style: TextStyle(fontSize: 11, color: _muted)),
        if (order['expiredAt'] != null && !paid)
          Text('Berlaku sampai: ${order['expiredAt']}',
              style: TextStyle(fontSize: 11, color: _muted)),
        if (order['message'] != null)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('${order['message']}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red))),
        if (paid)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                  'Silakan login menggunakan username dan password yang tadi kamu isi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _dark))),
      ])),
      if (!paid &&
          !failed &&
          (order['paymentLink']?.toString().isNotEmpty ?? false))
        Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ElevatedButton.icon(
                onPressed: _openPayment,
                icon: const Icon(Icons.open_in_new),
                label: const Text('BUKA PEMBAYARAN QRIS'))),
      if (!paid && !failed)
        ElevatedButton.icon(
            onPressed: _checkStatus,
            icon: const Icon(Icons.refresh),
            label: const Text('CEK STATUS PEMBAYARAN')),
      if (paid || failed)
        OutlinedButton(
            onPressed: () {
              _pollTimer?.cancel();
              setState(() {
                _order = null;
                _token = null;
                _error = null;
              });
            },
            child: const Text('KEMBALI KE PILIH PAKET')),
    ]);
  }

  Future<void> _promptVoucher() async {
    final controller = TextEditingController(text: _voucherCode);
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Kode Voucher'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Masukkan kode voucher untuk potongan harga paket role.',
              style: TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'VOUCHER10',
              prefixIcon: Icon(Icons.local_offer_rounded),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: const Text('HAPUS')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('TERAPKAN')),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final code = result.toUpperCase();
    if (code == _voucherCode) return;
    setState(() {
      _voucherCode = code;
      if (code.isEmpty) {
        _voucherPercent = 0;
        _voucherMessage = null;
      }
    });
    await _loadCatalog();
    if (!mounted) return;
    if (code.isEmpty) {
      _snack('Kode voucher dihapus. Harga kembali normal.');
    } else if (_voucherPercent > 0) {
      _snack('Voucher $_voucherCode aktif • potongan $_voucherPercent%.');
    } else {
      _snack(_voucherMessage?.isNotEmpty == true
          ? _voucherMessage!
          : 'Kode voucher tidak ditemukan atau sudah kedaluwarsa.');
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  Widget _voucherTile() {
    final active = _voucherPercent > 0 && _voucherCode.isNotEmpty;
    final color = active ? _blue : _muted;
    return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _promptVoucher,
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppThemeController.current.surface,
                border: Border.all(
                    color: active ? _blue.withOpacity(.6) : _stroke,
                    width: active ? 1.4 : 1)),
            child: Row(children: [
              Icon(
                  active
                      ? Icons.verified_rounded
                      : Icons.confirmation_number_rounded,
                  color: color,
                  size: 20),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                      active
                          ? '$_voucherCode • potongan $_voucherPercent%'
                          : 'Punya kode voucher? Ketuk di sini',
                      style: TextStyle(
                          color: active ? _blue : _dark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800))),
              Icon(active ? Icons.edit_rounded : Icons.chevron_right_rounded,
                  color: _muted, size: 18),
            ])));
  }

  Widget _catalog() {
    final role = _roles[_roleIndex];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('PILIH AKSES',
          style: TextStyle(
              color: _dark, fontSize: 15, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      SizedBox(
          height: 44,
          child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _roles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                  label: Text(xonxyRoleDisplay(_roles[i].role,
                          fallback: _roles[i].label)
                      .toUpperCase()),
                  selected: i == _roleIndex,
                  selectedColor: _blue,
                  labelStyle: TextStyle(
                      color: i == _roleIndex ? _onPrimary : _dark,
                      fontWeight: FontWeight.bold),
                  backgroundColor: AppThemeController.current.surface,
                  side: BorderSide(color: _stroke),
                  onSelected: (_) => setState(() {
                        _roleIndex = i;
                        _planIndex = 0;
                      })))),
      const SizedBox(height: 12),
      _voucherTile(),
      const SizedBox(height: 12),
      _panel(
          child: Row(children: [
        Icon(Icons.workspace_premium, color: _blue, size: 33),
        const SizedBox(width: 10),
        Expanded(
            child: Text(
                xonxyRoleDisplay(role.role, fallback: role.label).toUpperCase(),
                style: TextStyle(
                    color: _dark, fontSize: 19, fontWeight: FontWeight.w900))),
      ])),
      ...List.generate(role.plans.length, (i) {
        final plan = role.plans[i];
        final selected = _planIndex == i;
        return InkWell(
            onTap: () => setState(() => _planIndex = i),
            child: _panel(
                child: Row(children: [
              Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _blue),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(plan.label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _dark))),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (plan.discounted)
                  Text(_rupiah(plan.listPrice),
                      style: TextStyle(
                          color: _muted,
                          fontSize: 10,
                          decoration: TextDecoration.lineThrough)),
                Text(_rupiah(plan.price),
                    style:
                        TextStyle(color: _blue, fontWeight: FontWeight.w900)),
              ]),
            ])));
      }),
      const SizedBox(height: 7),
      Form(
          key: _form,
          child: Column(children: [
            TextFormField(
                controller: _username,
                autocorrect: false,
                style: TextStyle(color: _dark),
                decoration: InputDecoration(
                  labelText: 'Username akun baru',
                  labelStyle: TextStyle(color: _muted),
                  floatingLabelStyle: TextStyle(color: _blue),
                  hintStyle: TextStyle(color: _muted.withOpacity(.85)),
                  prefixIcon: Icon(Icons.person_outline_rounded, color: _muted),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    RegExp(r'^[A-Za-z0-9_.-]{3,32}$').hasMatch(v?.trim() ?? '')
                        ? null
                        : 'Username 3–32 karakter'),
            const SizedBox(height: 12),
            TextFormField(
                controller: _password,
                obscureText: true,
                style: TextStyle(color: _dark),
                decoration: InputDecoration(
                  labelText: 'Password akun baru',
                  labelStyle: TextStyle(color: _muted),
                  floatingLabelStyle: TextStyle(color: _blue),
                  hintStyle: TextStyle(color: _muted.withOpacity(.85)),
                  prefixIcon: Icon(Icons.lock_outline_rounded, color: _muted),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v?.length ?? 0) >= 4 && (v?.length ?? 0) <= 64
                        ? null
                        : 'Password 4–64 karakter'),
          ])),
      const SizedBox(height: 15),
      ElevatedButton.icon(
          onPressed: !_providerReady || _working || _invoiceWaitSeconds() > 0
              ? null
              : _checkout,
          icon: _working
              ? SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: _onPrimary))
              : Icon(_invoiceWaitSeconds() > 0
                  ? Icons.timer_outlined
                  : Icons.qr_code),
          label: Text(_working
              ? 'MEMBUAT INVOICE...'
              : _invoiceWaitSeconds() > 0
                  ? 'COBA LAGI ${_invoiceWaitLabel(_invoiceWaitSeconds())}'
                  : 'BAYAR VIA AVERPAY'),
          style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: _onPrimary,
              minimumSize: const Size(double.infinity, 52))),
      if (_invoiceWaitSeconds() > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: Row(children: [
            const Icon(Icons.info_outline, color: Color(0xFFB26D19), size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text(
              'Terlalu banyak invoice. Batas dari server aktif selama '
              '${_invoiceWaitLabel(_invoiceWaitSeconds())}. '
              'Tunggu sebelum membuat invoice baru.',
              style: TextStyle(
                  color: _dark, fontSize: 12, fontWeight: FontWeight.w600),
            )),
          ]),
        ),
      if (!_providerReady)
        Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
                'Payment belum aktif. Owner harus mengisi AVERPAY_API_KEY di API.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted))),
    ]);
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
        initialChildSize: .88,
        minChildSize: .5,
        maxChildSize: .97,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
          child: Column(children: [
            const SizedBox(height: 12),
            Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                    color: _stroke, borderRadius: BorderRadius.circular(5))),
            Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.shopping_bag_rounded, color: _blue),
                  SizedBox(width: 10),
                  Text('BELI AKSES • X-ONXY',
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: _dark)),
                ])),
            Expanded(
                child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(17, 6, 17, 30),
                    children: [
                  if (_loading)
                    const Center(
                        child: Padding(
                            padding: EdgeInsets.all(60),
                            child: CircularProgressIndicator()))
                  else if (_order != null)
                    _invoice()
                  else if (_roles.isEmpty)
                    Text('Paket belum tersedia pada API.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _dark))
                  else
                    _catalog(),
                  if (_error != null)
                    Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(_error!,
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center)),
                  if (_order == null)
                    TextButton.icon(
                        onPressed: _loadCatalog,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Muat ulang daftar harga')),
                ])),
          ]),
        ),
      );
}

void showBuyAksesSheet(BuildContext context) {
  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BuyAksesSheet());
}
