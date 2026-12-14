import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Riwayat pembelian lokal (Nokos & SMM) yang bertahan setelah aplikasi ditutup.
///
/// Disimpan di SharedPreferences sebagai JSON list, maksimal [_maxEntries]
/// entri terbaru per jenis. Dipakai agar nomor + kode OTP tidak hilang saat
/// aplikasi keluar.
class PurchaseEntry {
  final String id;
  final String kind; // 'nokos' | 'smm'
  final String title; // nama layanan / paket
  final String number; // nomor virtual (Nokos)
  final String otp; // kode OTP / SMS
  final String status; // pending / success / canceled
  final String price; // nominal rupiah (string angka)
  final String target; // link/username (SMM)
  final String quantity; // jumlah (SMM)
  final String note; // info tambahan (server, dll)
  final int createdAt; // epoch ms

  const PurchaseEntry({
    required this.id,
    required this.kind,
    this.title = '',
    this.number = '',
    this.otp = '',
    this.status = '',
    this.price = '',
    this.target = '',
    this.quantity = '',
    this.note = '',
    required this.createdAt,
  });

  bool get otpReady {
    final o = otp.trim().toLowerCase();
    return o.isNotEmpty && o != 'waiting';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        'number': number,
        'otp': otp,
        'status': status,
        'price': price,
        'target': target,
        'quantity': quantity,
        'note': note,
        'createdAt': createdAt,
      };

  static PurchaseEntry fromJson(Map<String, dynamic> m) => PurchaseEntry(
        id: m['id']?.toString() ?? '',
        kind: m['kind']?.toString() ?? 'nokos',
        title: m['title']?.toString() ?? '',
        number: m['number']?.toString() ?? '',
        otp: m['otp']?.toString() ?? '',
        status: m['status']?.toString() ?? '',
        price: m['price']?.toString() ?? '',
        target: m['target']?.toString() ?? '',
        quantity: m['quantity']?.toString() ?? '',
        note: m['note']?.toString() ?? '',
        createdAt: (m['createdAt'] is int)
            ? m['createdAt'] as int
            : int.tryParse('${m['createdAt']}') ?? 0,
      );

  PurchaseEntry copyWith({
    String? title,
    String? number,
    String? otp,
    String? status,
    String? price,
    String? target,
    String? quantity,
    String? note,
  }) =>
      PurchaseEntry(
        id: id,
        kind: kind,
        title: title ?? this.title,
        number: number ?? this.number,
        otp: otp ?? this.otp,
        status: status ?? this.status,
        price: price ?? this.price,
        target: target ?? this.target,
        quantity: quantity ?? this.quantity,
        note: note ?? this.note,
        createdAt: createdAt,
      );
}

class PurchaseHistoryStore {
  static const int _maxEntries = 100;

  static String _key(String kind) => 'xonxy_purchase_history_v1_$kind';

  static Future<List<PurchaseEntry>> load(String kind) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(kind));
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final out = <PurchaseEntry>[];
      for (final item in decoded) {
        if (item is Map) {
          out.add(PurchaseEntry.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return out;
    } catch (_) {
      return [];
    }
  }

  /// Simpan/segarkan satu entri. Entri dengan [PurchaseEntry.id] sama akan
  /// diperbarui (mis. OTP baru masuk) tanpa menduplikasi baris.
  static Future<List<PurchaseEntry>> upsert(PurchaseEntry entry) async {
    final list = await load(entry.kind);
    final idx = list.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      list[idx] = entry;
    } else {
      list.insert(0, entry);
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final trimmed =
        list.length > _maxEntries ? list.sublist(0, _maxEntries) : list;
    await _save(entry.kind, trimmed);
    return trimmed;
  }

  static Future<List<PurchaseEntry>> remove(String kind, String id) async {
    final list = await load(kind);
    list.removeWhere((e) => e.id == id);
    await _save(kind, list);
    return list;
  }

  static Future<void> clear(String kind) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(kind));
  }

  static Future<void> _save(String kind, List<PurchaseEntry> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key(kind), jsonEncode(list.map((e) => e.toJson()).toList()));
  }
}
