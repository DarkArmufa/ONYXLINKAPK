import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../api_config.dart';
import '../utils/error_text.dart';

/// X-ONXY Nokos — Nomor Virtual / OTP via Ditznesia.
///
/// Semua request diproxy melalui backend X-ONXY (`/api/nokos/*`) supaya API key
/// Ditznesia tetap aman di server dan pembayaran otomatis memotong Saldo X-ONXY.
class NokosApi {
  static Map<String, String> _headers(String sessionKey) => {
        'x-xonxy-key': sessionKey,
        'Content-Type': 'application/json',
      };

  static Map<String, dynamic> _decode(http.Response r) {
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) return d;
    } catch (_) {}
    return {
      'valid': false,
      'message': 'Respons server tidak valid (HTTP ${r.statusCode}).'
    };
  }

  static String _msg(Map<String, dynamic> d, String fallback) {
    final m = d['message']?.toString() ?? '';
    return m.trim().isEmpty ? fallback : humanizeNokosError(m);
  }

  /// Cek apakah server Nokos siap (API key Ditznesia terpasang).
  static Future<bool> serverReady(String sessionKey) async {
    final s = await statusServer(sessionKey);
    return s['ready'] == true;
  }

  /// Status server lengkap: ready, reachable ke Ditznesia, dan catatan error.
  static Future<Map<String, dynamic>> statusServer(String sessionKey) async {
    try {
      final r = await http
          .get(Uri.parse('$baseUrl/api/nokos/status-server'),
              headers: _headers(sessionKey))
          .timeout(const Duration(seconds: 15));
      final d = _decode(r);
      return {
        'ready': d['ready'] == true,
        'reachable': d['reachable'],
        'note': d['note']?.toString() ?? '',
        'message': d['message']?.toString() ?? '',
      };
    } catch (e) {
      return {
        'ready': false,
        'reachable': false,
        'note': humanizeNokosError(e.toString())
      };
    }
  }

  static Future<List<dynamic>> countries(String sessionKey,
      {String server = '1'}) async {
    final r = await http
        .get(Uri.parse('$baseUrl/api/nokos/countries?server=$server'),
            headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal memuat daftar negara.'));
    return (d['data'] as List?) ?? [];
  }

  static Future<List<dynamic>> services(String sessionKey,
      {String server = '1', String country = '6', String service = ''}) async {
    var uri = '$baseUrl/api/nokos/services?server=$server';
    if (country.isNotEmpty) uri += '&country=$country';
    if (service.isNotEmpty)
      uri += '&service=${Uri.encodeQueryComponent(service)}';
    final r = await http
        .get(Uri.parse(uri), headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal memuat daftar layanan.'));
    return (d['data'] as List?) ?? [];
  }

  static Future<List<dynamic>> operators(String sessionKey,
      {String server = '1', String country = '6'}) async {
    final r = await http
        .get(
            Uri.parse(
                '$baseUrl/api/nokos/operators?server=$server&country=$country'),
            headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal memuat daftar operator.'));
    return (d['data'] as List?) ?? [];
  }

  /// Buat order nomor baru. Memotong saldo X-ONXY otomatis di server.
  static Future<Map<String, dynamic>> order(
    String sessionKey, {
    required String server,
    required String country,
    required String produk,
    String? operator,
    String? provider,
  }) async {
    final r = await http
        .post(Uri.parse('$baseUrl/api/nokos/order'),
            headers: _headers(sessionKey),
            body: jsonEncode({
              'server': server,
              'country': country,
              'produk': produk,
              if (operator != null && operator.isNotEmpty) 'operator': operator,
              if (provider != null && provider.isNotEmpty) 'provider': provider,
            }))
        .timeout(const Duration(seconds: 40));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal membuat order Nokos.'));
    return d;
  }

  /// Cek status order + OTP.
  static Future<Map<String, dynamic>> status(
      String sessionKey, String orderId) async {
    final r = await http
        .get(
            Uri.parse(
                '$baseUrl/api/nokos/check-status?id=${Uri.encodeQueryComponent(orderId)}'),
            headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal memeriksa status order.'));
    return (d['data'] is Map<String, dynamic>)
        ? d['data'] as Map<String, dynamic>
        : d;
  }

  /// Minta SMS OTP diulang.
  static Future<Map<String, dynamic>> resend(
      String sessionKey, String orderId) async {
    final r = await http
        .post(Uri.parse('$baseUrl/api/nokos/resend'),
            headers: _headers(sessionKey), body: jsonEncode({'id': orderId}))
        .timeout(const Duration(seconds: 25));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal meminta kirim ulang SMS.'));
    return (d['data'] is Map<String, dynamic>)
        ? d['data'] as Map<String, dynamic>
        : d;
  }

  /// Server 8 (WhatsApp Siap Pakai): minta kode 6 digit.
  static Future<Map<String, dynamic>> requestCode(
      String sessionKey, String orderId) async {
    final r = await http
        .post(Uri.parse('$baseUrl/api/nokos/request-code'),
            headers: _headers(sessionKey), body: jsonEncode({'id': orderId}))
        .timeout(const Duration(seconds: 30));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal meminta kode WhatsApp.'));
    return (d['data'] is Map<String, dynamic>)
        ? d['data'] as Map<String, dynamic>
        : d;
  }

  /// Batalkan order (refund saldo otomatis).
  static Future<Map<String, dynamic>> cancel(
      String sessionKey, String orderId) async {
    final r = await http
        .post(Uri.parse('$baseUrl/api/nokos/cancel'),
            headers: _headers(sessionKey), body: jsonEncode({'id': orderId}))
        .timeout(const Duration(seconds: 25));
    final d = _decode(r);
    if (d['valid'] != true)
      throw NokosException(_msg(d, 'Gagal membatalkan order.'));
    return (d['data'] is Map<String, dynamic>)
        ? d['data'] as Map<String, dynamic>
        : d;
  }
}

class NokosException implements Exception {
  final String message;
  NokosException(this.message);
  @override
  String toString() => message;
}
