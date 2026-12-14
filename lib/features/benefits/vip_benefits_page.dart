import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

/// Benefit hanya bisa diakses role selain Member; konten penuh khusus VIP, Staff, dan Developer.
/// Seluruh izin add/delete dicek kembali oleh API berdasarkan sesi dan database.
class VipBenefitsPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const VipBenefitsPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<VipBenefitsPage> createState() => _VipBenefitsPageState();
}

class _VipBenefitsPageState extends State<VipBenefitsPage> {
  List<Map<String, dynamic>> _benefits = [];
  Map<String, dynamic> _permissions = {};
  bool _loading = true;
  bool _busy = false;
  String? _error;

  bool get _canCreate => _permissions['canCreate'] == true;
  bool get _canViewAll => _permissions['canViewAll'] == true;
  bool get _canDeleteAny => _permissions['canDeleteAny'] == true;
  bool get _isVip => widget.role.toLowerCase().trim() == 'vip';
  bool get _isMember => ['member', 'free'].contains(widget.role.toLowerCase().trim());
  AppThemePreset get _theme => AppThemeController.current;

  @override
  void initState() {
    super.initState();
    if (_isMember) {
      _loading = false;
      _error = 'Role Free/Member tidak dapat mengakses fitur Benefit VIP.';
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (_isMember) {
      if (mounted) setState(() {
        _benefits = [];
        _permissions = {};
        _loading = false;
        _error = 'Role Free/Member tidak dapat mengakses fitur Benefit VIP.';
      });
      return;
    }
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final response = await http.get(
        Uri.parse('$apiBaseUrl/api/vip-benefits'),
        headers: {'x-xonxy-key': widget.sessionKey},
      ).timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || response.statusCode != 200 || decoded['valid'] != true) {
        throw Exception(decoded is Map ? (decoded['message'] ?? 'Gagal memuat benefit.') : 'Respons API tidak valid.');
      }
      if (!mounted) return;
      final rawList = decoded['benefits'];
      setState(() {
        _benefits = rawList is List
            ? rawList.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : [];
        _permissions = decoded['permissions'] is Map
            ? Map<String, dynamic>.from(decoded['permissions']) : {};
      });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _create({required String title, required String description, required String link}) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      final response = await http.post(
        Uri.parse('$apiBaseUrl/api/vip-benefits'),
        headers: {'Content-Type': 'application/json', 'x-xonxy-key': widget.sessionKey},
        body: jsonEncode({'title': title.trim(), 'description': description.trim(), 'link': link.trim()}),
      ).timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['valid'] != true || response.statusCode != 201) {
        throw Exception(decoded is Map ? (decoded['message'] ?? 'Gagal membuat benefit.') : 'Respons API tidak valid.');
      }
      if (mounted) _notice('Benefit berhasil ditambahkan.', success: true);
      await _load();
      return true;
    } catch (e) {
      if (mounted) _notice(e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    if (_busy || item['canDelete'] != true) return;
    final theme = _theme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.card,
        title: Text('Hapus benefit?', style: TextStyle(color: theme.text, fontWeight: FontWeight.bold)),
        content: Text('"${item['title']}" akan dihapus permanen dari daftar VIP.',
            style: TextStyle(color: theme.text)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('BATAL')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('HAPUS', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final response = await http.delete(
        Uri.parse('$apiBaseUrl/api/vip-benefits/${Uri.encodeComponent(item['id'].toString())}'),
        headers: {'x-xonxy-key': widget.sessionKey},
      ).timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['valid'] != true || response.statusCode != 200) {
        throw Exception(decoded is Map ? (decoded['message'] ?? 'Gagal menghapus benefit.') : 'Respons API tidak valid.');
      }
      if (mounted) _notice('Benefit berhasil dihapus.', success: true);
      await _load();
    } catch (e) {
      if (mounted) _notice(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: success ? const Color(0xFF237F59) : const Color(0xFFB53642),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _openLink(String raw) async {
    final uri = Uri.tryParse(raw);
    if (uri == null || !['http', 'https'].contains(uri.scheme) || uri.host.isEmpty) {
      _notice('Link tidak valid.');
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _notice('Tidak ada aplikasi yang bisa membuka link.');
    } catch (_) {
      if (mounted) _notice('Gagal membuka link.');
    }
  }

  InputDecoration _fieldDecoration(String label, IconData icon) {
    final theme = _theme;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: theme.muted),
      prefixIcon: Icon(icon, color: theme.primary),
      filled: true,
      fillColor: theme.surface,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.border.withOpacity(.7))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.primary, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
    );
  }

  Future<void> _showCreate() async {
    if (!_canCreate || _busy) return;
    final title = TextEditingController();
    final description = TextEditingController();
    final link = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool submitting = false;
    final theme = _theme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, sheetSetState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 24,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Icon(Icons.workspace_premium_rounded, color: theme.primary, size: 29),
                  const SizedBox(width: 10),
                  Expanded(child: Text('BUAT BENEFIT VIP', style: TextStyle(
                    color: theme.text, fontWeight: FontWeight.w900, fontSize: 19))),
                ]),
                const SizedBox(height: 8),
                Text('Benefit ini akan tampil khusus untuk akun VIP.',
                    style: TextStyle(color: theme.muted, fontSize: 13)),
                const SizedBox(height: 22),
                TextFormField(
                  controller: title, maxLength: 120,
                  style: TextStyle(color: theme.text),
                  decoration: _fieldDecoration('Judul benefit', Icons.title_rounded),
                  validator: (value) => (value ?? '').trim().isEmpty ? 'Judul wajib diisi' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: description, maxLength: 1500, minLines: 3, maxLines: 5,
                  style: TextStyle(color: theme.text),
                  decoration: _fieldDecoration('Deskripsi benefit', Icons.description_outlined),
                  validator: (value) => (value ?? '').trim().isEmpty ? 'Deskripsi wajib diisi' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: link,
                  keyboardType: TextInputType.url,
                  style: TextStyle(color: theme.text),
                  decoration: _fieldDecoration('Link (https://...)', Icons.link_rounded),
                  validator: (value) {
                    final uri = Uri.tryParse((value ?? '').trim());
                    return uri != null && ['http', 'https'].contains(uri.scheme) && uri.host.isNotEmpty
                        ? null : 'Isi link http:// atau https:// yang valid';
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: submitting ? null : () async {
                    if (formKey.currentState?.validate() != true) return;
                    sheetSetState(() => submitting = true);
                    final ok = await _create(
                      title: title.text, description: description.text, link: link.text,
                    );
                    if (sheetContext.mounted) {
                      if (ok) Navigator.pop(sheetContext);
                      else sheetSetState(() => submitting = false);
                    }
                  },
                  icon: submitting ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_circle_outline_rounded),
                  label: Text(submitting ? 'MENYIMPAN...' : 'TAMBAH BENEFIT'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.brightness == Brightness.dark ? Colors.black : Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    // Controller tidak boleh dibuang sebelum bottom sheet tertutup.
    title.dispose();
    description.dispose();
    link.dispose();
  }

  Widget _benefitCard(Map<String, dynamic> item) {
    final theme = _theme;
    final canDelete = item['canDelete'] == true;
    final title = (item['title'] ?? '').toString();
    final description = (item['description'] ?? '').toString();
    final link = (item['link'] ?? '').toString();
    final creator = (item['createdBy'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.card,
        border: Border.all(color: theme.border.withOpacity(.7), width: theme.isComic ? 2 : 1),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: theme.primary.withOpacity(.08), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(color: theme.primary.withOpacity(.14),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(Icons.diamond_outlined, color: theme.primary, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(color: theme.text, fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text('oleh $creator', style: TextStyle(color: theme.muted, fontSize: 12)),
            ])),
            if (canDelete)
              IconButton(
                tooltip: _canDeleteAny ? 'Hapus benefit (Staff/Developer)' : 'Hapus benefit milikmu',
                onPressed: _busy ? null : () => _delete(item),
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
              ),
          ]),
          const SizedBox(height: 14),
          Text(description, style: TextStyle(color: theme.text, height: 1.5, fontSize: 14)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(color: theme.surface, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(Icons.link_rounded, color: theme.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(link, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.text, fontSize: 12))),
              IconButton(
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: EdgeInsets.zero,
                tooltip: 'Salin link',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  if (mounted) _notice('Link disalin.', success: true);
                },
                icon: Icon(Icons.copy_rounded, color: theme.muted, size: 19),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: () => _openLink(link),
            icon: const Icon(Icons.open_in_new_rounded, size: 19),
            label: const Text('BUKA LINK'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.primary,
              side: BorderSide(color: theme.primary.withOpacity(.7)),
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          )),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    if (_isMember) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('AKSES DIBATASI'), backgroundColor: AppThemeHelper.isNarutoTheme ? Colors.transparent : theme.background,
            foregroundColor: theme.text),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.lock_outline_rounded, size: 52, color: theme.primary),
            const SizedBox(height: 16),
            Text('Benefit VIP tidak tersedia untuk role Free/Member.',
              textAlign: TextAlign.center, style: TextStyle(color: theme.text, fontWeight: FontWeight.w700)),
          ]),
        )),
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('BENEFIT VIP', style: TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        backgroundColor: AppThemeHelper.isNarutoTheme ? Colors.transparent : theme.background,
        foregroundColor: theme.text,
        elevation: 0,
        actions: [IconButton(tooltip: 'Muat ulang', onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded))],
      ),
      floatingActionButton: !_loading && _canCreate
          ? FloatingActionButton.extended(
              backgroundColor: theme.primary,
              foregroundColor: theme.brightness == Brightness.dark ? Colors.black : Colors.white,
              onPressed: _busy ? null : _showCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('TAMBAH BENEFIT', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
      body: RefreshIndicator(
        color: theme.primary,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(17, 12, 17, 100),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [const Color(0xFF111829),
                  Color.lerp(const Color(0xFF111829), theme.primary, .38)!],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.secondary.withOpacity(.6)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: theme.secondary.withOpacity(.20),
                      borderRadius: BorderRadius.circular(30)),
                  child: const Text('✦  X-ONXY PREMIUM',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1, fontSize: 11)),
                ),
                const SizedBox(height: 15),
                const Text('BENEFIT KHUSUS VIP',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 23)),
                const SizedBox(height: 7),
                Text(_isVip
                    ? 'Nikmati benefit eksklusif yang tersedia untuk akun VIP.'
                    : _canViewAll
                        ? 'Panel moderasi: kelola benefit VIP dan hapus benefit mana pun.'
                        : 'Tambah benefit untuk pengguna VIP. Kamu hanya bisa melihat dan menghapus benefit buatanmu.',
                    style: const TextStyle(color: Color(0xFFE0E8F3), height: 1.45, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: Text(
                _canViewAll ? 'DAFTAR BENEFIT' : 'BENEFIT BUATANKU',
                style: TextStyle(color: theme.text, fontSize: 16, fontWeight: FontWeight.w900),
              )),
              if (!_loading && _error == null)
                Text('${_benefits.length} item', style: TextStyle(color: theme.muted, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 14),
            if (_loading)
              Padding(padding: const EdgeInsets.symmetric(vertical: 65),
                child: Center(child: CircularProgressIndicator(color: theme.primary)))
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: theme.card, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  Icon(Icons.wifi_off_rounded, color: theme.primary, size: 38),
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.text)),
                  TextButton(onPressed: _load, child: const Text('COBA LAGI')),
                ]),
              )
            else if (_benefits.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 25),
                decoration: BoxDecoration(color: theme.card, borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.border)),
                child: Column(children: [
                  Icon(Icons.workspace_premium_outlined, size: 52, color: theme.primary),
                  const SizedBox(height: 13),
                  Text(_isVip ? 'Belum ada benefit VIP' : 'Belum ada benefit yang kamu buat',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.text, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('Benefit yang ditambahkan akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.muted)),
                ]),
              )
            else
              ..._benefits.map(_benefitCard),
          ],
        ),
      ),
    );
  }
}
