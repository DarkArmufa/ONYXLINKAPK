import 'package:flutter/material.dart';
import 'dart:async';
import '../../core/services/smm_api.dart';
import '../../core/services/purchase_history.dart';
import '../../core/utils/error_text.dart';
import '../../core/theme/app_theme.dart';
import 'purchase_history_view.dart';

/// Halaman SMM Panel — Social Media Marketing via Ditznesia.
/// Pembayaran memotong Saldo X-ONXY otomatis.
class SmmPage extends StatefulWidget {
  final String sessionKey;
  const SmmPage({super.key, required this.sessionKey});

  @override
  State<SmmPage> createState() => _SmmPageState();
}

class _SmmPageState extends State<SmmPage> {
  bool _ready = false;
  bool _loadingReady = true;
  bool _busy = false;
  String? _error;
  String _statusNote = '';

  List<dynamic> _platforms = [];
  List<dynamic> _services = [];

  String? _platformKey;
  String? _type;
  dynamic _selectedService;

  // Riwayat pembelian (bertahan setelah aplikasi ditutup)
  List<PurchaseEntry> _history = [];

  final TextEditingController _targetCtrl = TextEditingController();
  final TextEditingController _qtyCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _bootstrap();
  }

  Future<void> _loadHistory() async {
    final list = await PurchaseHistoryStore.load('smm');
    if (mounted) setState(() => _history = list);
  }

  Future<void> _saveHistory(
      {required String id,
      required String title,
      required String target,
      required String quantity,
      required String status,
      required String price}) async {
    if (id.isEmpty) return;
    final list = await PurchaseHistoryStore.upsert(PurchaseEntry(
      id: id,
      kind: 'smm',
      title: title,
      target: target,
      quantity: quantity,
      status: status.isEmpty ? 'pending' : status,
      price: price,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    if (mounted) setState(() => _history = list);
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _qtyCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loadingReady = true;
      _error = null;
      _statusNote = '';
    });
    try {
      final st = await SmmApi.statusServer(widget.sessionKey);
      _ready = st['ready'] == true;
      final note = (st['note'] ?? '').toString();
      if (_ready && note.isNotEmpty) _statusNote = humanizeSmmError(note);
      if (_ready) await _loadPlatforms();
    } catch (e) {
      _error = humanizeSmmError(e.toString());
    } finally {
      if (mounted) setState(() => _loadingReady = false);
    }
  }

  Future<void> _loadPlatforms() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final d = await SmmApi.platforms(widget.sessionKey);
      final list = (d['platforms'] as List?) ?? [];
      if (mounted) setState(() => _platforms = list);
    } catch (e) {
      if (mounted) setState(() => _error = humanizeSmmError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadServices() async {
    if (_platformKey == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _services = [];
      _selectedService = null;
    });
    try {
      final list = await SmmApi.services(widget.sessionKey,
          platform: _platformKey!, type: _type ?? '');
      if (mounted) setState(() => _services = list);
    } catch (e) {
      if (mounted) setState(() => _error = humanizeSmmError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _field(dynamic m, String key) =>
      m is Map ? (m[key]?.toString() ?? '') : '';

  Map<String, dynamic>? _plat(String key) {
    for (final p in _platforms) {
      if (_field(p, 'key') == key) return p is Map<String, dynamic> ? p : null;
    }
    return null;
  }

  List<String> _typesFor(String key) {
    final p = _plat(key);
    if (p == null) return [];
    final t = p['types'];
    return (t is List) ? t.map((e) => e.toString()).toList() : [];
  }

  Future<void> _order() async {
    if (_selectedService == null) {
      _snack('Pilih layanan terlebih dahulu.');
      return;
    }
    final target = _targetCtrl.text.trim();
    if (target.isEmpty) {
      _snack('Isi target (link/username).');
      return;
    }
    final qty = int.tryParse(_qtyCtrl.text.trim());
    if (qty == null || qty <= 0) {
      _snack('Isi quantity yang valid (> 0).');
      return;
    }

    final svc = _selectedService as Map<String, dynamic>;
    final min = int.tryParse(_field(svc, 'min')) ?? 0;
    final max = int.tryParse(_field(svc, 'max')) ?? 0;
    if (min > 0 && qty < min) {
      _snack('Quantity minimal $min.');
      return;
    }
    if (max > 0 && qty > max) {
      _snack('Quantity maksimal $max.');
      return;
    }

    final svcId = _field(svc, 'id');
    final name = _field(svc, 'name');

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Order'),
        content: Text(
            '$name\n\nTarget: $target\nQuantity: $qty\n\nSaldo X-ONXY akan dipotong otomatis.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('BATAL')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ORDER')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await SmmApi.order(widget.sessionKey,
          serviceId: svcId, target: target, quantity: qty);
      if (mounted) {
        final o = res['order'];
        _snack(
            'Order SMM berhasil! Status: ${_field(o, 'status')} • Saldo dipotong.');
        await _saveHistory(
          id: _field(o, 'id').isEmpty ? _field(res, 'id') : _field(o, 'id'),
          title: name,
          target: target,
          quantity: '$qty',
          status: _field(o, 'status'),
          price: _field(o, 'price').isEmpty
              ? _field(res, 'price')
              : _field(o, 'price'),
        );
        _targetCtrl.clear();
        _qtyCtrl.clear();
        setState(() => _selectedService = null);
      }
    } catch (e) {
      if (mounted) setState(() => _error = humanizeSmmError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _formatPrice(String raw) {
    final n = int.tryParse(raw) ?? 0;
    return n
        .toString()
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
          backgroundColor: t.surface,
          foregroundColor: t.text,
          title: const Text('SMM Panel')),
      body: SafeArea(
        child: _loadingReady
            ? Center(child: CircularProgressIndicator(color: t.primary))
            : !_ready
                ? _buildNotReady(t)
                : _buildBody(t),
      ),
    );
  }

  Widget _buildNotReady(dynamic t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 110),
      children: [
        Column(children: [
          Icon(Icons.rocket_launch_outlined, color: t.accentRed, size: 56),
          const SizedBox(height: 16),
          Text('SMM Panel belum aktif',
              style: TextStyle(
                  color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('API key Ditznesia belum dipasang di server.',
              textAlign: TextAlign.center, style: TextStyle(color: t.muted)),
          const SizedBox(height: 20),
          OutlinedButton.icon(
              onPressed: _bootstrap,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat Ulang')),
        ]),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 20),
          PurchaseHistoryView(
            kind: 'smm',
            entries: _history,
            busy: _busy,
            onDelete: (e) async {
              final list = await PurchaseHistoryStore.remove('smm', e.id);
              if (mounted) setState(() => _history = list);
            },
            onClear: () async {
              await PurchaseHistoryStore.clear('smm');
              if (mounted) setState(() => _history = []);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildBody(dynamic t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        // Header
        _card(t,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.rocket_launch_rounded, color: t.primary, size: 30),
                const SizedBox(width: 10),
                Text('SMM Panel',
                    style: TextStyle(
                        color: t.text,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 6),
              Text(
                  'Follower, likes, views & lainnya. Pilih platform, layanan, isi target + quantity, lalu order.',
                  style: TextStyle(color: t.muted)),
            ])),
        if (_statusNote.isNotEmpty) ...[
          const SizedBox(height: 12),
          _card(t,
              child: Row(children: [
                Icon(Icons.info_outline, color: t.primary),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Catatan server: $_statusNote',
                        style: TextStyle(color: t.muted, fontSize: 12))),
              ])),
        ],
        const SizedBox(height: 12),

        // Platform
        _card(t,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sectionTitle(t, 'Platform'),
              if (_platforms.isEmpty)
                Text(_busy ? 'Memuat...' : 'Tidak ada platform.',
                    style: TextStyle(color: t.muted))
              else
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in _platforms)
                    ChoiceChip(
                      label: Text(_field(p, 'label').isNotEmpty
                          ? _field(p, 'label')
                          : _field(p, 'key')),
                      selected: _platformKey == _field(p, 'key'),
                      onSelected: (_) {
                        final key = _field(p, 'key');
                        final types = _typesFor(key);
                        setState(() {
                          _platformKey = key;
                          _type = types.isNotEmpty ? types.first : null;
                          _services = [];
                          _selectedService = null;
                          _searchCtrl.clear();
                        });
                        _loadServices();
                      },
                      selectedColor: t.primary,
                      labelStyle: TextStyle(
                          color: _platformKey == _field(p, 'key')
                              ? (ThemeData.estimateBrightnessForColor(
                                          t.primary) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black)
                              : t.text),
                    ),
                ]),
              if (_platformKey != null &&
                  _typesFor(_platformKey!).isNotEmpty) ...[
                const SizedBox(height: 14),
                _sectionTitle(t, 'Jenis Layanan'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final ty in _typesFor(_platformKey!))
                    ChoiceChip(
                      label: Text(ty),
                      selected: _type == ty,
                      onSelected: (_) {
                        setState(() {
                          _type = ty;
                          _services = [];
                          _selectedService = null;
                        });
                        _loadServices();
                      },
                      selectedColor: t.primary,
                      labelStyle: TextStyle(
                          color: _type == ty
                              ? (ThemeData.estimateBrightnessForColor(
                                          t.primary) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black)
                              : t.text),
                    ),
                ]),
              ],
            ])),
        const SizedBox(height: 12),

        // Layanan
        _card(t,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sectionTitle(t, 'Pilih Layanan'),
              if (_platformKey == null)
                Text('Pilih platform terlebih dahulu.',
                    style: TextStyle(color: t.muted))
              else if (_services.isEmpty)
                Text(
                    _busy
                        ? 'Memuat layanan...'
                        : 'Tidak ada layanan untuk pilihan ini.',
                    style: TextStyle(color: t.muted))
              else ...[
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: t.text),
                  decoration: InputDecoration(
                    hintText: 'Cari layanan...',
                    prefixIcon: Icon(Icons.search, color: t.primary),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredServices.length,
                    itemBuilder: (_, i) {
                      final s = _filteredServices[i];
                      final id = _field(s, 'id');
                      final name = _field(s, 'name');
                      final per1000 = _field(s, 'per_1000');
                      final selected = _selectedService is Map &&
                          _field(_selectedService, 'id') == id;
                      return RadioListTile<String>(
                        value: id,
                        groupValue: selected ? id : null,
                        activeColor: t.primary,
                        dense: true,
                        onChanged: (v) => setState(() => _selectedService = s),
                        title: Text(name, style: TextStyle(color: t.text)),
                        subtitle: Text(
                            'Rp${_formatPrice(per1000)} / 1000 • min ${_field(s, 'min')} • max ${_field(s, 'max')}',
                            style: TextStyle(color: t.muted)),
                      );
                    },
                  ),
                ),
              ],
            ])),
        const SizedBox(height: 12),

        // Order form
        _card(t,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sectionTitle(t, 'Detail Order'),
              TextField(
                controller: _targetCtrl,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(
                  labelText: 'Target (link / username)',
                  prefixIcon: Icon(Icons.link, color: t.primary),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _qtyCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: t.text),
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  prefixIcon: Icon(Icons.numbers, color: t.primary),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: t.primary,
                      foregroundColor:
                          ThemeData.estimateBrightnessForColor(t.primary) ==
                                  Brightness.dark
                              ? Colors.white
                              : Colors.black,
                      padding: const EdgeInsets.all(15),
                    ),
                    onPressed:
                        (_busy || _selectedService == null) ? null : _order,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.rocket_launch),
                    label: Text(_busy ? 'Memproses...' : 'ORDER SMM'),
                  )),
            ])),

        if (_error != null) ...[
          const SizedBox(height: 12),
          _card(t,
              child: Row(children: [
                Icon(Icons.error_outline, color: t.accentRed),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(_error!, style: TextStyle(color: t.accentRed))),
              ])),
        ],

        // ── Riwayat pembelian (tersimpan permanen) ──
        const SizedBox(height: 12),
        PurchaseHistoryView(
          kind: 'smm',
          entries: _history,
          busy: _busy,
          onDelete: (e) async {
            final list = await PurchaseHistoryStore.remove('smm', e.id);
            if (mounted) setState(() => _history = list);
          },
          onClear: () async {
            await PurchaseHistoryStore.clear('smm');
            if (mounted) setState(() => _history = []);
          },
        ),
      ],
    );
  }

  List<dynamic> get _filteredServices {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _services;
    return _services.where((s) {
      final name = '${_field(s, 'name')} ${_field(s, 'id')}'.toLowerCase();
      return name.contains(q);
    }).toList();
  }

  Widget _card(dynamic t, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.border),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(dynamic t, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label,
            style: TextStyle(
                color: t.text, fontWeight: FontWeight.bold, fontSize: 15)),
      );
}
