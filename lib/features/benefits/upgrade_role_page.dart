import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../api_config.dart';
import 'role_upgrade_payment_sheet.dart';
import 'role_upgrade_approval_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/theme_backdrop.dart';

// Upgrade role adalah katalog harga + kontak pemesanan, bukan auto-grant.
// Semua nominal berasal dari API/upgrade.js, bukan daftar harga lokal di APK.
class UpgradeRolePage extends StatefulWidget {
  const UpgradeRolePage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  final String sessionKey;
  final String username;
  final String role;

  @override
  State<UpgradeRolePage> createState() => _UpgradeRolePageState();
}

class _UpgradeOption {
  const _UpgradeOption({
    required this.id,
    required this.label,
    required this.price,
    required this.available,
    required this.needsApproval,
    this.listPrice = 0,
    this.discount = 0,
  });
  final String id;
  final String label;
  final int price;
  final bool available;
  final bool needsApproval;
  final int listPrice;
  final int discount;

  bool get discounted => discount > 0 && listPrice > price;

  factory _UpgradeOption.fromJson(Map<String, dynamic> json) => _UpgradeOption(
        id: (json['role'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        price: (json['price'] as num?)?.toInt() ?? 0,
        available: json['available'] == true &&
            ((json['price'] as num?)?.toInt() ?? 0) > 0,
        needsApproval: json['needsApproval'] == true,
        listPrice: (json['listPrice'] as num?)?.toInt() ?? 0,
        discount: (json['discount'] as num?)?.toInt() ?? 0,
      );
}

class _UpgradeRolePageState extends State<UpgradeRolePage>
    with SingleTickerProviderStateMixin {
  final http.Client _client = http.Client();
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  List<_UpgradeOption> _options = [];
  bool _loading = true;
  String? _error;
  String? _note;
  String? _channelUrl;
  String? _orderTelegram;
  String _currentRole = '';
  bool _enabled = true;
  bool _creating = false;
  Map<String, dynamic>? _activeOrder;
  String _voucherCode = '';
  int _voucherPercent = 0;
  String? _voucherMessage;

  @override
  void initState() {
    super.initState();
    _currentRole = widget.role.toUpperCase().replaceAll('_', ' ');
    _fetchPrices();
    _fetchActiveOrder();
  }

  @override
  void dispose() {
    _client.close();
    _glow.dispose();
    super.dispose();
  }

  Future<void> _fetchPrices() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      final uri = Uri.parse('$baseUrl/api/role-upgrades/catalog').replace(
        queryParameters:
            _voucherCode.isEmpty ? null : {'voucher': _voucherCode},
      );
      final response = await _client.get(
        uri,
        headers: {'x-xonxy-key': widget.sessionKey},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 401)
        throw StateError('Sesi berakhir. Silakan login ulang.');
      if (response.statusCode != 200)
        throw StateError('Server tidak bisa memuat katalog.');
      final data = jsonDecode(response.body);
      if (data is! Map || data['valid'] != true) {
        throw StateError('Data harga dari server tidak valid.');
      }
      final raw = data['upgrades'];
      if (raw is! List) throw StateError('Daftar upgrade tidak tersedia.');
      final options = raw
          .whereType<Map>()
          .map((e) => _UpgradeOption.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.id.isNotEmpty && e.id != 'high_admin' && e.price >= 0)
          .toList();
      if (!mounted) return;
      setState(() {
        _options = options;
        _currentRole = (data['currentLabel'] ?? widget.role).toString();
        _note = (data['note'] ?? '').toString();
        _channelUrl = (data['channelUrl'] ?? '').toString();
        _orderTelegram = (data['orderTelegram'] ?? '').toString();
        _enabled = data['enabled'] != false;
        final vc = data['voucher'];
        _voucherCode = vc is Map ? (vc['code'] ?? '').toString() : '';
        _voucherPercent = vc is Map ? (vc['percent'] as num?)?.toInt() ?? 0 : 0;
        _voucherMessage = (data['voucherMessage'] ?? '').toString();
        if (_voucherCode.isEmpty) _voucherPercent = 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is StateError
            ? e.message
            : 'Gagal tersambung ke API. Pastikan API sudah diperbarui dan internet aktif.';
        _loading = false;
      });
    }
  }

  String _currency(int value) {
    final digits = value.toString();
    final groups = <String>[];
    for (int i = digits.length; i > 0; i -= 3) {
      final start = i - 3 < 0 ? 0 : i - 3;
      groups.insert(0, digits.substring(start, i));
    }
    return 'Rp${groups.join('.')}';
  }

  Color _contrast(Color color) =>
      ThemeData.estimateBrightnessForColor(color) == Brightness.dark
          ? Colors.white
          : const Color(0xFF101522);

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _openLink(String raw) async {
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      _notify('Link belum diatur di upgrade.js');
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _notify('Tautan gagal dibuka.');
      }
    } catch (_) {
      _notify('Aplikasi untuk membuka tautan tidak tersedia.');
    }
  }

  String get _contactLink {
    final user = (_orderTelegram ?? '').trim().replaceFirst(RegExp(r'^@'), '');
    if (!RegExp(r'^[a-zA-Z0-9_]{5,32}$').hasMatch(user)) return '';
    return 'https://t.me/$user';
  }

  Future<void> _fetchActiveOrder() async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl/api/role-upgrades/active'),
        headers: {'x-xonxy-key': widget.sessionKey},
      ).timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (data is! Map || data['valid'] != true || !mounted) return;
      setState(() {
        _activeOrder = data['order'] is Map
            ? Map<String, dynamic>.from(data['order'] as Map)
            : null;
      });
    } catch (_) {
      // Katalog tetap bisa dilihat ketika daftar invoice sementara gagal dimuat.
    }
  }

  Future<void> _createCheckout(_UpgradeOption target) async {
    if (!target.available) {
      _notify('Role ini tidak tersedia. Hubungi pengelola untuk informasi.');
      return;
    }
    if (_creating || _activeOrder != null) {
      _notify('Selesaikan pesanan sebelumnya sebelum membuat QRIS baru.');
      return;
    }
    setState(() => _creating = true);
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/api/role-upgrades/checkout'),
            headers: {
              'x-xonxy-key': widget.sessionKey,
              'content-type': 'application/json'
            },
            body: jsonEncode({
              'role': target.id,
              if (_voucherCode.isNotEmpty) 'voucher': _voucherCode,
            }),
          )
          .timeout(const Duration(seconds: 25));
      final data = jsonDecode(response.body);
      if (data is! Map) throw StateError('Respons dari server tidak valid.');
      if (response.statusCode == 409 && data['order'] is Map) {
        final active = Map<String, dynamic>.from(data['order'] as Map);
        if (!mounted) return;
        setState(() => _activeOrder = active);
        _notify('Masih ada invoice aktif. Lanjutkan pesanan sebelumnya.');
        _openInvoice();
        return;
      }
      if (data['valid'] != true || data['order'] is! Map) {
        throw StateError(
            (data['message'] ?? 'Gagal membuat QRIS Averpay.').toString());
      }
      if (!mounted) return;
      setState(
          () => _activeOrder = Map<String, dynamic>.from(data['order'] as Map));
      _openInvoice();
    } catch (e) {
      _notify(e is StateError
          ? e.message
          : 'Gagal membuat invoice. Cek koneksi API.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _openInvoice() async {
    final order = _activeOrder;
    if (order == null || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoleUpgradePaymentSheet(
        sessionKey: widget.sessionKey,
        order: order,
        onOrderChanged: () {
          _fetchPrices();
          _fetchActiveOrder();
        },
      ),
    );
    if (mounted) {
      await _fetchPrices();
      await _fetchActiveOrder();
    }
  }

  void _showOrder(_UpgradeOption target) {
    if (!target.available) {
      _notify('Role ini sedang tidak tersedia.');
      return;
    }
    final theme = AppThemeController.current;
    final accent = theme.primary;
    final ink = theme.text;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 13, 22, 24),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: theme.border.withOpacity(.6)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 45,
                height: 5,
                decoration: BoxDecoration(
                    color: theme.muted.withOpacity(.4),
                    borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 20),
            CircleAvatar(
                radius: 28,
                backgroundColor: accent.withOpacity(.16),
                child: Icon(Icons.workspace_premium_rounded,
                    color: accent, size: 30)),
            const SizedBox(height: 12),
            Text('UPGRADE KE ${target.label}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: ink, fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 9),
            Text(_currency(target.price),
                style: TextStyle(
                    color: accent, fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(
                target.needsApproval
                    ? 'Bayar melalui QRIS Averpay, lalu tunggu persetujuan pengelola.'
                    : 'QRIS Averpay otomatis dibuat dan role berubah setelah pembayaran valid.',
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.muted, height: 1.5)),
            const SizedBox(height: 12),
            Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                    color: theme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.border.withOpacity(.3))),
                child: Text(
                    'Nominal akhir termasuk biaya gateway (jika ada). '
                    'Masa aktif akun tidak berubah setelah upgrade role.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ink, fontSize: 12, height: 1.5))),
            const SizedBox(height: 18),
            SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _creating
                      ? null
                      : () {
                          Navigator.pop(sheetContext);
                          _createCheckout(target);
                        },
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: const Text('BAYAR QRIS AVERPAY'),
                  style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: _contrast(accent),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15))),
                )),
          ]),
        ),
      ),
    );
  }

  Widget _activePaymentCard(AppThemePreset theme) {
    final order = _activeOrder;
    if (order == null) return const SizedBox.shrink();
    final status = (order['status'] ?? 'pending').toString();
    return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openInvoice,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: theme.card.withOpacity(.97),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: theme.primary.withOpacity(.65), width: 1.3)),
            child: Row(children: [
              Icon(
                  status == 'pending'
                      ? Icons.qr_code_2_rounded
                      : Icons.hourglass_top_rounded,
                  color: theme.primary,
                  size: 29),
              const SizedBox(width: 13),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('PESANAN UPGRADE AKTIF',
                        style: TextStyle(
                            color: theme.text,
                            fontWeight: FontWeight.w900,
                            fontSize: 12)),
                    const SizedBox(height: 3),
                    Text(
                        '${order['targetLabel']} • ${status == 'pending' ? 'Menunggu pembayaran' : 'Menunggu pengelola'}',
                        style: TextStyle(color: theme.muted, fontSize: 11)),
                  ])),
              Icon(Icons.chevron_right_rounded, color: theme.primary),
            ]),
          ),
        ));
  }

  Widget _backdrop(AppThemePreset theme) {
    if (AppThemeHelper.isNebulaTheme) return const ThemeBackdrop();
    if (AppThemeHelper.isComicPopTheme) return const ThemeBackdrop();
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(color: theme.background),
      const ThemeBackdrop(),
      ColoredBox(
          color: theme.background
              .withOpacity(theme.brightness == Brightness.dark ? .84 : .88)),
      Align(
          alignment: Alignment.topRight,
          child: Container(
            width: 235,
            height: 235,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  theme.primary.withOpacity(.15),
                  Colors.transparent
                ])),
          )),
    ]);
  }

  Widget _hero(AppThemePreset theme) {
    final primary = Color.lerp(theme.primary, Colors.black, .40)!;
    final secondary = Color.lerp(theme.secondary, Colors.black, .62)!;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 190),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [primary, secondary]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(.17)),
        boxShadow: [
          BoxShadow(
              color: primary.withOpacity(.25),
              blurRadius: 25,
              offset: const Offset(0, 12))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(children: [
          Positioned(
              right: -18,
              top: -18,
              child: AnimatedBuilder(
                animation: _glow,
                builder: (_, __) => Transform.scale(
                  scale: .92 + _glow.value * .16,
                  child: Container(
                      width: 155,
                      height: 155,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white
                              .withOpacity(.08 + _glow.value * .04))),
                ),
              )),
          const Positioned(
              right: 15,
              top: 26,
              child: Icon(Icons.workspace_premium_rounded,
                  color: Color(0x44FFFFFF), size: 115)),
          Padding(
            padding: const EdgeInsets.all(22),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                    color: AppThemeController.current.card.withOpacity(.16),
                    borderRadius: BorderRadius.circular(30)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified_rounded, size: 15, color: Colors.white),
                  SizedBox(width: 6),
                  Text('X-ONXY PROJECT',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                          letterSpacing: 1.2)),
                ]),
              ),
              const SizedBox(height: 22),
              const Text('UPGRADE\nYOUR ROLE',
                  style: TextStyle(
                      color: Colors.white,
                      height: 1.02,
                      fontSize: 31,
                      letterSpacing: .2,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Text('Premium access • Special price list',
                  style: TextStyle(
                      color: Colors.white.withOpacity(.85), fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _roleInfo(AppThemePreset theme) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.card.withOpacity(.97),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.border.withOpacity(.45)),
        ),
        child: Row(children: [
          Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                  color: theme.primary.withOpacity(.14),
                  borderRadius: BorderRadius.circular(14)),
              child:
                  Icon(Icons.person_pin_circle_rounded, color: theme.primary)),
          const SizedBox(width: 13),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('ROLE AKTIF',
                    style: TextStyle(
                        color: theme.muted,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1)),
                const SizedBox(height: 3),
                Text(_currentRole,
                    style: TextStyle(
                        color: theme.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 16)),
                Text('@${widget.username}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: theme.muted, fontSize: 11)),
              ])),
          Icon(Icons.verified_user_rounded, color: theme.primary, size: 25),
        ]),
      );

  Future<void> _openVoucherDialog() async {
    final theme = AppThemeController.current;
    final controller = TextEditingController(text: _voucherCode);
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(children: [
          Icon(Icons.confirmation_number_rounded,
              color: theme.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
              child: Text('Kode Voucher',
                  style: TextStyle(
                      color: theme.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w900))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Masukkan kode voucher untuk potongan harga upgrade role.',
              style: TextStyle(color: theme.muted, fontSize: 12, height: 1.5)),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            style: TextStyle(
                color: theme.text,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2),
            decoration: InputDecoration(
              hintText: 'VOUCHER10',
              hintStyle: TextStyle(
                  color: theme.muted.withOpacity(.7), letterSpacing: 1.2),
              filled: true,
              fillColor: theme.card,
              prefixIcon: Icon(Icons.local_offer_rounded,
                  color: theme.primary, size: 19),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.border.withOpacity(.5))),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.border.withOpacity(.5))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.primary, width: 1.6)),
            ),
            onSubmitted: (v) => Navigator.pop(dialogContext, v.trim()),
          ),
        ]),
        actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, ''),
              child: Text('HAPUS',
                  style: TextStyle(
                      color: theme.muted, fontWeight: FontWeight.w800))),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            style: FilledButton.styleFrom(
                backgroundColor: theme.primary,
                foregroundColor: _contrast(theme.primary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('TERAPKAN',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ),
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
    await _fetchPrices();
    if (!mounted) return;
    if (code.isEmpty) {
      _notify('Kode voucher dihapus. Harga kembali normal.');
    } else if (_voucherPercent > 0) {
      _notify('Voucher $_voucherCode aktif • potongan $_voucherPercent%.');
    } else {
      _notify(_voucherMessage?.isNotEmpty == true
          ? _voucherMessage!
          : 'Kode voucher tidak ditemukan atau sudah kedaluwarsa.');
    }
  }

  Widget _voucherCard(AppThemePreset theme) {
    final active = _voucherPercent > 0 && _voucherCode.isNotEmpty;
    final accent = active ? theme.primary : theme.muted;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _openVoucherDialog,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: theme.card.withOpacity(.94),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: active
                    ? theme.primary.withOpacity(.55)
                    : theme.border.withOpacity(.4),
                width: active ? 1.4 : 1),
          ),
          child: Row(children: [
            Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      accent.withOpacity(.22),
                      accent.withOpacity(.07)
                    ]),
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(
                    active
                        ? Icons.verified_rounded
                        : Icons.confirmation_number_rounded,
                    color: accent,
                    size: 21)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(active ? _voucherCode : 'PUNYA KODE VOUCHER?',
                      style: TextStyle(
                          color: active ? theme.primary : theme.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .6)),
                  const SizedBox(height: 3),
                  Text(
                      active
                          ? 'Potongan $_voucherPercent% aktif untuk semua role'
                          : 'Ketuk untuk memasukkan kode diskon',
                      style: TextStyle(color: theme.muted, fontSize: 11)),
                ])),
            Icon(active ? Icons.edit_rounded : Icons.chevron_right_rounded,
                color: theme.muted, size: 20),
          ]),
        ),
      ),
    );
  }

  Widget _roleCard(AppThemePreset theme, _UpgradeOption option, int index) {
    final accent = theme.primary;
    final ink = theme.text;
    final available = option.available;
    return TweenAnimationBuilder<double>(
      key: ValueKey(option.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 290 + ((index > 8 ? 8 : index) * 48)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
            offset: Offset(0, (1 - value) * 14), child: child),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: available ? () => _showOrder(option) : null,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              color: theme.card.withOpacity(.96),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: available
                      ? theme.border.withOpacity(.45)
                      : theme.muted.withOpacity(.30)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(.07),
                    blurRadius: 12,
                    offset: const Offset(0, 5))
              ],
            ),
            child: Row(children: [
              Container(
                width: 51,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: available
                          ? [accent.withOpacity(.22), accent.withOpacity(.08)]
                          : [
                              theme.muted.withOpacity(.14),
                              theme.muted.withOpacity(.06)
                            ]),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                    index >= 7
                        ? Icons.military_tech_rounded
                        : index >= 4
                            ? Icons.diamond_rounded
                            : Icons.workspace_premium_rounded,
                    color: available ? accent : theme.muted,
                    size: 27),
              ),
              const SizedBox(width: 13),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(option.label,
                        style: TextStyle(
                            color: ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .3)),
                    const SizedBox(height: 6),
                    if (!available)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.block_rounded, color: theme.muted, size: 12),
                        const SizedBox(width: 4),
                        Text('TIDAK TERSEDIA',
                            style: TextStyle(
                                color: theme.muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w800)),
                      ])
                    else if (option.needsApproval)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.info_outline_rounded,
                            color: theme.muted, size: 12),
                        const SizedBox(width: 4),
                        Flexible(
                            child: Text('PERLU PERSETUJUAN',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: theme.muted,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700))),
                      ])
                    else
                      Text('UPGRADE TERSEDIA',
                          style: TextStyle(
                              color: theme.muted,
                              fontSize: 9,
                              letterSpacing: .4,
                              fontWeight: FontWeight.w700)),
                  ])),
              const SizedBox(width: 7),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(available ? _currency(option.price) : 'NONAKTIF',
                    style: TextStyle(
                        color: available ? ink : theme.muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(available ? 'DETAIL' : 'DITUTUP',
                      style: TextStyle(
                          color: available ? accent : theme.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(width: 1),
                  Icon(
                      available
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.lock_outline_rounded,
                      size: 10,
                      color: available ? accent : theme.muted),
                ]),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _footer(AppThemePreset theme) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: theme.card.withOpacity(.94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.border.withOpacity(.35))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.info_outline_rounded, color: theme.primary, size: 19),
            const SizedBox(width: 9),
            Text('CATATAN PENTING',
                style: TextStyle(
                    color: theme.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 12)),
          ]),
          const SizedBox(height: 9),
          Text(
              _note?.isNotEmpty == true
                  ? _note!
                  : 'Harga upgrade mengikuti konfigurasi server.',
              style: TextStyle(color: theme.muted, fontSize: 12, height: 1.6)),
          const SizedBox(height: 16),
          Divider(height: 1, color: theme.border.withOpacity(.45)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            OutlinedButton.icon(
              onPressed: () => _openLink(_channelUrl ?? ''),
              icon: const Icon(Icons.campaign_rounded, size: 17),
              label: const Text('OFFICIAL CHANNEL'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: theme.text,
                  side: BorderSide(color: theme.border.withOpacity(.55))),
            ),
            OutlinedButton.icon(
              onPressed: () => _openLink(_contactLink),
              icon: const Icon(Icons.support_agent_rounded, size: 17),
              label: const Text('ORDER ADMIN'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: theme.text,
                  side: BorderSide(color: theme.border.withOpacity(.55))),
            ),
          ]),
          const SizedBox(height: 10),
          Center(
              child: Text('X-ONXY PROJECT  •  PREMIUM  •  OFFICIAL',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: theme.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final theme = AppThemeController.current;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: theme.surface,
        foregroundColor: theme.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('UPGRADE ROLE',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        actions: [
          if (['staff', 'developer']
              .contains(widget.role.toLowerCase().replaceAll(' ', '_')))
            IconButton(
                tooltip: 'Persetujuan upgrade',
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => RoleUpgradeApprovalPage(
                            sessionKey: widget.sessionKey))),
                icon: const Icon(Icons.fact_check_rounded)),
          IconButton(
              tooltip: 'Muat ulang harga',
              onPressed: () {
                _fetchPrices();
                _fetchActiveOrder();
              },
              icon: const Icon(Icons.refresh_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: Stack(fit: StackFit.expand, children: [
        _backdrop(theme),
        RefreshIndicator(
          color: theme.primary,
          onRefresh: _fetchPrices,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(17, 19, 17, 32),
                children: [
                  _hero(theme),
                  const SizedBox(height: 16),
                  _roleInfo(theme),
                  const SizedBox(height: 13),
                  _voucherCard(theme),
                  if (_activeOrder != null) ...[
                    const SizedBox(height: 15),
                    _activePaymentCard(theme),
                  ],
                  const SizedBox(height: 23),
                  Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('DAFTAR UPGRADE',
                              style: TextStyle(
                                  color: theme.text,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                  letterSpacing: .3)),
                          const SizedBox(height: 4),
                          Text('Harga tujuan • spesial 50% off',
                              style:
                                  TextStyle(color: theme.muted, fontSize: 11)),
                        ])),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                          color: theme.primary.withOpacity(.14),
                          borderRadius: BorderRadius.circular(30)),
                      child: Text('${_options.length} ROLE',
                          style: TextStyle(
                              color: theme.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 10)),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  if (_loading) ...[
                    const SizedBox(height: 45),
                    Center(
                        child: CircularProgressIndicator(color: theme.primary)),
                    const SizedBox(height: 45),
                  ] else if (_error != null) ...[
                    _messageCard(theme, Icons.wifi_off_rounded, _error!,
                        action: TextButton.icon(
                            onPressed: _fetchPrices,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('COBA LAGI'))),
                  ] else if (!_enabled) ...[
                    _messageCard(theme, Icons.lock_clock_rounded,
                        'Upgrade role sedang ditutup oleh pengelola.'),
                  ] else if (_options.isEmpty) ...[
                    _messageCard(theme, Icons.verified_rounded,
                        'Role kamu sudah di tingkat tertinggi yang tersedia untuk upgrade.'),
                  ] else ...[
                    for (int i = 0; i < _options.length; i++) ...[
                      _roleCard(theme, _options[i], i),
                      const SizedBox(height: 11),
                    ],
                  ],
                  const SizedBox(height: 15),
                  if (!_loading && _error == null) _footer(theme),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _messageCard(AppThemePreset theme, IconData icon, String message,
          {Widget? action}) =>
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: theme.card.withOpacity(.97),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.border.withOpacity(.4))),
        child: Column(children: [
          Icon(icon, size: 34, color: theme.primary),
          const SizedBox(height: 11),
          Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.text, height: 1.5)),
          if (action != null) action,
        ]),
      );
}
