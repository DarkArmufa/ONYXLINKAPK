import 'package:flutter/material.dart';
import 'dart:async';
import '../../core/services/nokos_api.dart';
import '../../core/services/purchase_history.dart';
import '../../core/utils/error_text.dart';
import '../../core/theme/app_theme.dart';
import 'purchase_history_view.dart';

/// Halaman Nokos — beli nomor virtual / OTP via Ditznesia.
/// Pembayaran memotong Saldo X-ONXY otomatis.
class NokosPage extends StatefulWidget {
  final String sessionKey;
  const NokosPage({super.key, required this.sessionKey});

  @override
  State<NokosPage> createState() => _NokosPageState();
}

class _NokosPageState extends State<NokosPage> {
  bool _ready = false;
  bool _loadingReady = true;
  bool _busy = false;
  String? _error;

  // Data katalog
  List<dynamic> _countries = [];
  List<dynamic> _services = [];
  List<dynamic> _operators = [];

  String _server = '1';
  String _country = '6';
  String? _produk;
  String? _operator; // server 1
  String? _provider; // server 2/4/5/6/7/10
  // Server 9: 1 nomor untuk 2–5 layanan sekaligus.
  final List<String> _multiProduk = <String>[];
  String _statusNote = '';

  // Order aktif
  Map<String, dynamic>? _order;
  Timer? _pollTimer;

  // Riwayat pembelian (bertahan setelah aplikasi ditutup)
  List<PurchaseEntry> _history = [];

  // Kontroler input pencarian layanan (ganti dropdown panjang dengan pencarian)
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _providerCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadHistory(restoreActive: true);
    _bootstrap();
  }

  /// Muat riwayat lokal; bila ada order pending, pulihkan sebagai order aktif
  /// supaya nomor + kode OTP tidak hilang setelah aplikasi ditutup.
  Future<void> _loadHistory({bool restoreActive = false}) async {
    final list = await PurchaseHistoryStore.load('nokos');
    if (!mounted) return;
    setState(() => _history = list);
    if (!restoreActive || _order != null) return;
    final active = list.where((e) {
      final s = e.status.toLowerCase();
      return e.id.isNotEmpty && (s == 'pending' || s == 'processing');
    }).toList();
    if (active.isEmpty) return;
    final e = active.first;
    setState(() {
      _order = {
        'id': e.id,
        'number': e.number,
        'otp': e.otp,
        'status': e.status,
        'service_name': e.title,
        'price': e.price,
        'server': e.note,
      };
    });
    _startPolling();
  }

  Future<void> _saveHistoryEntry(Map<String, dynamic> order,
      {String? title, String? note}) async {
    final id = _field(order, 'id');
    if (id.isEmpty) return;

    // Respons /status sering hanya membawa status + otp: pertahankan data lama
    // (nomor, layanan, harga) agar riwayat tidak kosong setelah polling.
    PurchaseEntry? prev;
    for (final e in _history) {
      if (e.id == id) {
        prev = e;
        break;
      }
    }

    String pick(String incoming, String fallback) =>
        incoming.trim().isEmpty ? fallback : incoming;

    final otp = _field(order, 'otp');
    final entry = PurchaseEntry(
      id: id,
      kind: 'nokos',
      title: title ?? pick(_field(order, 'service_name'), prev?.title ?? ''),
      number: pick(_field(order, 'number'), prev?.number ?? ''),
      otp: otp.toLowerCase() == 'waiting' ? (prev?.otp ?? '') : otp,
      status: pick(_field(order, 'status'), prev?.status ?? 'pending'),
      price: pick(_field(order, 'price'), prev?.price ?? ''),
      note: note ?? prev?.note ?? '',
      createdAt: prev?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
    );
    final list = await PurchaseHistoryStore.upsert(entry);
    if (mounted) setState(() => _history = list);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _searchCtrl.dispose();
    _providerCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loadingReady = true;
      _error = null;
      _statusNote = '';
    });
    try {
      final st = await NokosApi.statusServer(widget.sessionKey);
      _ready = st['ready'] == true;
      final note = (st['note'] ?? '').toString();
      if (_ready && note.isNotEmpty) _statusNote = note;
      if (_ready) {
        await _loadCatalog();
      }
    } catch (e) {
      _error = humanizeNokosError(e.toString());
    } finally {
      if (mounted) setState(() => _loadingReady = false);
    }
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Server 9: 1 nomor untuk 2–5 layanan, tanpa negara.
      if (_server == '9') {
        final services = await NokosApi.services(widget.sessionKey,
            server: '9', country: '');
        if (mounted) {
          setState(() {
            _countries = [];
            _country = '';
            _services = services;
            _operators = [];
            _produk = null;
            _multiProduk.clear();
            _operator = null;
            _provider = null;
            _searchCtrl.clear();
            _providerCtrl.clear();
          });
        }
        return;
      }

      final countries =
          await NokosApi.countries(widget.sessionKey, server: _server);

      // Pastikan negara terpilih benar-benar ada di daftar server ini.
      var country = _country;
      final codes = countries.map((c) => _field(c, 'code')).toList();
      if (codes.isNotEmpty && !codes.contains(country)) {
        country = codes.first;
      }
      if (codes.isEmpty) country = '';

      List<dynamic> services = [];
      List<dynamic> ops = [];
      if (country.isNotEmpty) {
        services = await NokosApi.services(widget.sessionKey,
            server: _server, country: country);
        try {
          ops = await NokosApi.operators(widget.sessionKey,
              server: _server, country: country);
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _countries = countries;
          _country = country;
          _services = services;
          _operators = ops;
          _produk = null;
          _multiProduk.clear();
          _operator = null;
          _provider = null;
          _searchCtrl.clear();
          _providerCtrl.clear();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = humanizeNokosError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _field(dynamic m, String key) =>
      m is Map ? (m[key]?.toString() ?? '') : '';

  bool get _needsProvider =>
      const {'2', '4', '5', '6', '7', '10'}.contains(_server);

  Future<void> _buy() async {
    if (_server == '9') {
      if (_multiProduk.isEmpty) {
        _snack('Pilih 2–5 layanan sekaligus untuk Server 9.');
        return;
      }
      if (_multiProduk.length < 2) {
        _snack('Server 9 butuh minimal 2 layanan.');
        return;
      }
      if (_multiProduk.length > 5) {
        _snack('Server 9 maksimal 5 layanan.');
        return;
      }
    } else if (_produk == null) {
      _snack('Pilih layanan terlebih dahulu.');
      return;
    }
    if (_needsProvider && (_provider == null || _provider!.isEmpty)) {
      final hasProviderRows =
          _services.any((s) => _field(s, 'provider').isNotEmpty);
      _snack(hasProviderRows
          ? 'Pilih varian layanan yang ada provider-nya.'
          : 'Server ini butuh kode provider. Isi kolom Provider / Varian.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await NokosApi.order(
        widget.sessionKey,
        server: _server,
        country: _server == '9' ? '' : _country,
        produk: _server == '9' ? _multiProduk.join(',') : _produk!,
        // Operator hanya untuk server 1/4/6; server 2/4/5/6/7/10 memakai provider.
        operator: (_server == '1' || _server == '4' || _server == '6')
            ? (_operator ?? 'any')
            : null,
        provider: _needsProvider ? _provider : null,
      );
      if (mounted) {
        final order = (res['order'] is Map)
            ? res['order'] as Map<String, dynamic>
            : <String, dynamic>{...res};
        setState(() => _order = order);
        _snack('Order berhasil! Saldo dipotong. Nomor akan tampil di bawah.');
        _startPolling();
        await _saveHistoryEntry(order, note: 'Server $_server');
      }
    } catch (e) {
      if (mounted) setState(() => _error = humanizeNokosError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestWaCode() async {
    final id = _field(_order, 'id');
    if (id.isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await NokosApi.requestCode(widget.sessionKey, id);
      if (mounted) {
        setState(() {
          _order = {...?_order, ...r};
        });
        await _saveHistoryEntry({...?_order});
        _snack(
            'Permintaan kode WhatsApp dikirim. Kode muncul di bawah dalam ±3 menit.');
        _startPolling();
      }
    } catch (e) {
      if (mounted) _snack(humanizeNokosError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    final id = _field(_order, 'id');
    if (id.isEmpty) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _poll(id));
  }

  Future<void> _poll(String id) async {
    try {
      final st = await NokosApi.status(widget.sessionKey, id);
      if (!mounted) return;
      setState(() => _order = st);
      final s = _field(st, 'status').toLowerCase();
      final otp = _field(st, 'otp');
      await _saveHistoryEntry(st);
      if (s == 'success' ||
          s == 'canceled' ||
          s == 'failed' ||
          (otp.isNotEmpty && otp.toLowerCase() != 'waiting')) {
        _pollTimer?.cancel();
      }
    } catch (_) {
      // Abaikan error polling agar tidak mengganggu UI
    }
  }

  Future<void> _resend() async {
    final id = _field(_order, 'id');
    if (id.isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await NokosApi.resend(widget.sessionKey, id);
      if (mounted) {
        setState(() => _order = r);
        _snack('Permintaan kirim ulang dikirim.');
        await _saveHistoryEntry(r);
      }
    } catch (e) {
      if (mounted) _snack(humanizeNokosError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final id = _field(_order, 'id');
    if (id.isEmpty) return;
    setState(() => _busy = true);
    try {
      await NokosApi.cancel(widget.sessionKey, id);
      if (mounted) {
        _pollTimer?.cancel();
        final cur = _order;
        if (cur != null) {
          await _saveHistoryEntry({...cur, 'status': 'canceled'});
        }
        setState(() => _order = null);
        _snack('Order dibatalkan. Saldo dikembalikan.');
      }
    } catch (e) {
      if (mounted) _snack(humanizeNokosError(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
        backgroundColor: t.surface,
        foregroundColor: t.text,
        title: const Text('Nokos — Beli Nomor'),
      ),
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
        Column(
          children: [
            Icon(Icons.sim_card_alert_outlined, color: t.accentRed, size: 56),
            const SizedBox(height: 16),
            Text('Layanan Nokos belum aktif',
                style: TextStyle(
                    color: t.text, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
                'API key Ditznesia belum dipasang di server (config.js / DITZNESIA_API_KEY).',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.muted)),
            const SizedBox(height: 20),
            OutlinedButton.icon(
                onPressed: _bootstrap,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat Ulang')),
          ],
        ),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 20),
          PurchaseHistoryView(
            kind: 'nokos',
            entries: _history,
            busy: _busy,
            onDelete: (e) async {
              final list = await PurchaseHistoryStore.remove('nokos', e.id);
              if (mounted) setState(() => _history = list);
            },
            onClear: () async {
              await PurchaseHistoryStore.clear('nokos');
              if (mounted) setState(() => _history = []);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildBody(dynamic t) {
    return ListView(
      // padding bawah ekstra agar tombol aksi tidak tertutup bubble AI mengambang
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        _card(t,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.sim_card_rounded, color: t.primary, size: 30),
                const SizedBox(width: 10),
                Text('Beli Nomor Virtual',
                    style: TextStyle(
                        color: t.text,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 6),
              Text(
                  'Pilih layanan, lalu order. Saldo X-ONXY dipotong otomatis. OTP muncul saat SMS diterima.',
                  style: TextStyle(color: t.muted)),
            ])),
        const SizedBox(height: 12),

        // ── Pilihan server, negara, layanan ──
        _card(t,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _sectionTitle(t, 'Server'),
              _chips(_servers, (v) {
                setState(() {
                  _server = v;
                  _provider = null;
                });
                _loadCatalog();
              }),
              if (_server != '9') ...[
                const SizedBox(height: 14),
                _sectionTitle(t, 'Negara'),
                _countryDropdown(t),
              ],
              const SizedBox(height: 14),
              _sectionTitle(
                  t, _server == '9' ? 'Layanan (pilih 2–5)' : 'Layanan'),
              _serviceList(t),
              if (_needsProvider) ...[
                const SizedBox(height: 4),
                _sectionTitle(t, 'Provider / Varian'),
                _providerDropdown(t),
              ] else if (_operators.isNotEmpty) ...[
                const SizedBox(height: 4),
                _sectionTitle(t, 'Operator'),
                _operatorDropdown(t),
              ],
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
                    onPressed: (_busy ||
                            (_server == '9'
                                ? _multiProduk.isEmpty
                                : _produk == null))
                        ? null
                        : _buy,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.shopping_cart_checkout),
                    label: Text(_busy ? 'Memproses...' : 'ORDER NOMOR'),
                  )),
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

        // ── Order aktif ──
        if (_order != null) ...[
          const SizedBox(height: 12),
          _orderCard(t),
        ],

        // ── Riwayat pembelian (tersimpan permanen) ──
        const SizedBox(height: 12),
        PurchaseHistoryView(
          kind: 'nokos',
          entries: _history,
          busy: _busy,
          onDelete: (e) async {
            final list = await PurchaseHistoryStore.remove('nokos', e.id);
            if (mounted) setState(() => _history = list);
          },
          onClear: () async {
            await PurchaseHistoryStore.clear('nokos');
            if (mounted) setState(() => _history = []);
          },
        ),
      ],
    );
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

  final List<String> _servers = const [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10'
  ];

  Widget _chips(List<String> options, void Function(String) onSelected) {
    final t = AppThemeController.current;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final o in options)
        ChoiceChip(
          label: Text('Server $o'),
          selected: _server == o,
          onSelected: (_) => onSelected(o),
          selectedColor: t.primary,
          labelStyle: TextStyle(
              color: _server == o
                  ? (ThemeData.estimateBrightnessForColor(t.primary) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black)
                  : t.text),
        ),
    ]);
  }

  Widget _countryDropdown(dynamic t) {
    return DropdownButtonFormField<String>(
      value: _countries.any((c) => _field(c, 'code') == _country)
          ? _country
          : null,
      dropdownColor: t.surface,
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: 'Negara',
      ),
      items: [
        for (final c in _countries)
          DropdownMenuItem(
            value: _field(c, 'code'),
            child: Text(
                '${_field(c, 'flag').isNotEmpty ? _field(c, 'flag') + ' ' : ''}${_field(c, 'name')}',
                style: TextStyle(color: t.text)),
          ),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() {
            _country = v;
            _operator = null;
            _provider = null;
          });
          _loadCatalog();
        }
      },
    );
  }

  Widget _serviceList(dynamic t) {
    if (_services.isEmpty) {
      final waiting = _countries.isEmpty && _server != '9';
      final msg = _busy
          ? 'Memuat layanan...'
          : waiting
              ? 'Pilih negara terlebih dahulu untuk melihat layanan.'
              : 'Belum ada layanan dari server ini. Coba ganti server atau negara.';
      return Text(msg, style: TextStyle(color: t.muted));
    }
    final filtered = _searchCtrl.text.trim().isEmpty
        ? _services
        : _services.where((s) {
            final name =
                '${_field(s, 'service_name')} ${_field(s, 'produk')} ${_field(s, 'id')}'
                    .toLowerCase();
            return name.contains(_searchCtrl.text.trim().toLowerCase());
          }).toList();

    final multi = _server == '9';

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _searchCtrl,
        onChanged: (_) => setState(() {}),
        style: TextStyle(color: t.text),
        decoration: InputDecoration(
          hintText: 'Cari layanan (mis. wa, telegram)...',
          prefixIcon: Icon(Icons.search, color: t.primary),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
      if (multi) ...[
        const SizedBox(height: 8),
        Text(
          'Dipilih ${_multiProduk.length}/5 layanan',
          style: TextStyle(
              color: _multiProduk.isEmpty ? t.muted : t.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600),
        ),
      ],
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: filtered.length,
          itemBuilder: (_, i) {
            final s = filtered[i];
            final id = _field(s, 'produk').isNotEmpty
                ? _field(s, 'produk')
                : _field(s, 'id');
            final name = _field(s, 'service_name').isNotEmpty
                ? _field(s, 'service_name')
                : id;
            final price = _field(s, 'price');
            if (multi) {
              final checked = _multiProduk.contains(id);
              return CheckboxListTile(
                value: checked,
                activeColor: t.primary,
                dense: true,
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      if (_multiProduk.length >= 5) {
                        _snack('Server 9 maksimal 5 layanan.');
                        return;
                      }
                      if (!_multiProduk.contains(id)) _multiProduk.add(id);
                    } else {
                      _multiProduk.remove(id);
                    }
                  });
                },
                title: Text(name, style: TextStyle(color: t.text)),
                subtitle: Text(
                    price.isNotEmpty ? 'Rp${_formatPrice(price)}' : '',
                    style: TextStyle(color: t.muted)),
              );
            }
            return RadioListTile<String>(
              value: id,
              groupValue: _produk,
              activeColor: t.primary,
              dense: true,
              onChanged: (v) => setState(() => _produk = v),
              title: Text(name, style: TextStyle(color: t.text)),
              subtitle: Text(price.isNotEmpty ? 'Rp${_formatPrice(price)}' : '',
                  style: TextStyle(color: t.muted)),
            );
          },
        ),
      ),
    ]);
  }

  Widget _operatorDropdown(dynamic t) {
    return DropdownButtonFormField<String>(
      value: (_operators.any((o) => o.toString() == _operator) ||
              _operator == null)
          ? (_operator ?? 'any')
          : null,
      dropdownColor: t.surface,
      decoration: const InputDecoration(
          border: OutlineInputBorder(), labelText: 'Operator'),
      items: [
        for (final o in _operators)
          DropdownMenuItem(
              value: o.toString(),
              child: Text(o.toString(), style: TextStyle(color: t.text))),
      ],
      onChanged: (v) => setState(() => _operator = v),
    );
  }

  /// Ambil kode provider dari teks seperti "Telegram (provider 2500)" / "[532]".
  static String _providerCode(String text) {
    final m =
        RegExp(r'(?:provider|id|kode)\s*[:=]?\s*(\d{2,})', caseSensitive: false)
            .firstMatch(text);
    if (m != null) return m.group(1)!;
    final m2 = RegExp(r'(\d{2,})').firstMatch(text);
    return m2?.group(1) ?? '';
  }

  Widget _providerDropdown(dynamic t) {
    // provider = kode dari field provider, atau diekstrak dari nama varian layanan.
    final providers = <String>{};
    for (final s in _services) {
      final p = _field(s, 'provider');
      if (p.isNotEmpty) {
        providers.add(p);
      } else {
        final code = _providerCode(_field(s, 'service_name'));
        if (code.isNotEmpty) providers.add(code);
      }
    }
    if (providers.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: _providerCtrl,
          onChanged: (v) => setState(() => _provider = v.trim()),
          keyboardType: TextInputType.number,
          style: TextStyle(color: t.text),
          decoration: InputDecoration(
            labelText: 'Kode Provider',
            hintText: 'mis. 2500',
            helperText:
                'Server ini butuh kode provider dari daftar varian layanan.',
            helperStyle: TextStyle(color: t.muted, fontSize: 11),
            prefixIcon: Icon(Icons.router_outlined, color: t.primary),
            border: const OutlineInputBorder(),
          ),
        ),
      ]);
    }
    final list = providers.toList()..sort();
    return DropdownButtonFormField<String>(
      value: list.contains(_provider) ? _provider : null,
      dropdownColor: t.surface,
      decoration: const InputDecoration(
          border: OutlineInputBorder(), labelText: 'Provider'),
      items: [
        for (final p in list)
          DropdownMenuItem(
              value: p, child: Text(p, style: TextStyle(color: t.text))),
      ],
      onChanged: (v) => setState(() => _provider = v),
    );
  }

  String _formatPrice(String raw) {
    final n = int.tryParse(raw) ?? 0;
    return n
        .toString()
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  }

  Widget _orderCard(dynamic t) {
    final order = _order!;
    final id = _field(order, 'id');
    final number = _field(order, 'number');
    final otp = _field(order, 'otp');
    final status = _field(order, 'status');
    final service = _field(order, 'service_name');
    final price = _field(order, 'price');

    return _card(t,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.phone_android, color: t.primary, size: 26),
            const SizedBox(width: 8),
            Expanded(
                child: Text('Order Aktif',
                    style: TextStyle(
                        color: t.text,
                        fontSize: 18,
                        fontWeight: FontWeight.bold))),
            _statusBadge(t, status),
          ]),
          const SizedBox(height: 12),

          if (number.isNotEmpty)
            _row(t, 'Nomor', number, monospace: true, highlight: true),
          if (service.isNotEmpty) _row(t, 'Layanan', service),
          if (price.isNotEmpty) _row(t, 'Harga', 'Rp${_formatPrice(price)}'),
          if (id.isNotEmpty) _row(t, 'ID Order', id, monospace: true),
          const SizedBox(height: 14),

          // OTP besar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.primary.withOpacity(0.4)),
            ),
            child: Column(children: [
              Text('KODE OTP / SMS',
                  style: TextStyle(color: t.muted, fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                (otp.isEmpty || otp.toLowerCase() == 'waiting')
                    ? 'Menunggu SMS...'
                    : otp,
                style: TextStyle(
                  color: (otp.isEmpty || otp.toLowerCase() == 'waiting')
                      ? t.muted
                      : t.primary,
                  fontSize:
                      (otp.isEmpty || otp.toLowerCase() == 'waiting') ? 16 : 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
                textAlign: TextAlign.center,
              ),
            ]),
          ),

          const SizedBox(height: 14),
          if (_server == '8') ...[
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
                    padding: const EdgeInsets.all(13),
                  ),
                  onPressed: _busy ? null : _requestWaCode,
                  icon: const Icon(Icons.mark_chat_unread_outlined),
                  label: const Text('MINTA KODE WHATSAPP'),
                )),
            const SizedBox(height: 10),
          ],
          Row(children: [
            Expanded(
                child: OutlinedButton.icon(
              onPressed: _busy ? null : _resend,
              icon: const Icon(Icons.refresh),
              label: const Text('Kirim Ulang'),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: OutlinedButton.icon(
              onPressed: _busy ? null : _cancel,
              style: OutlinedButton.styleFrom(foregroundColor: t.accentRed),
              icon: const Icon(Icons.cancel),
              label: const Text('Batalkan'),
            )),
          ]),
        ]));
  }

  Widget _statusBadge(dynamic t, String status) {
    final s = status.toLowerCase();
    Color c = t.muted;
    if (s == 'success')
      c = const Color(0xFF27AE60);
    else if (s == 'pending')
      c = const Color(0xFFF39C12);
    else if (s == 'canceled' || s == 'failed') c = t.accentRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: c.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
      child: Text(status.isEmpty ? 'pending' : status.toUpperCase(),
          style:
              TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _row(dynamic t, String label, String value,
      {bool monospace = false, bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 90,
            child: Text(label, style: TextStyle(color: t.muted, fontSize: 13))),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: highlight ? t.primary : t.text,
              fontSize: highlight ? 17 : 14,
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              fontFamily: monospace ? 'monospace' : null,
            ),
          ),
        ),
      ]),
    );
  }
}
