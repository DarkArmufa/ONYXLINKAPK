import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../api_config.dart';
import '../utils/error_text.dart';

/// X-ONXY SMM Panel — Social Media Marketing via Ditznesia.
///
/// Semua request diproxy melalui backend X-ONXY (`/api/smm/*`) supaya API key
/// Ditznesia tetap aman di server dan pembayaran memotong Saldo X-ONXY otomatis.
class SmmApi {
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
    return m.trim().isEmpty ? fallback : humanizeSmmError(m);
  }

  static Future<bool> serverReady(String sessionKey) async {
    try {
      final r = await http
          .get(Uri.parse('$baseUrl/api/smm/status-server'),
              headers: _headers(sessionKey))
          .timeout(const Duration(seconds: 15));
      return _decode(r)['ready'] == true;
    } catch (e) {
      return false;
    }
  }

  /// Status server lengkap (ready + reachable ke Ditznesia).
  static Future<Map<String, dynamic>> statusServer(String sessionKey) async {
    try {
      final r = await http
          .get(Uri.parse('$baseUrl/api/smm/status-server'),
              headers: _headers(sessionKey))
          .timeout(const Duration(seconds: 15));
      final d = _decode(r);
      return {
        'ready': d['ready'] == true,
        'reachable': d['reachable'],
        'note': d['note']?.toString() ?? '',
      };
    } catch (e) {
      return {
        'ready': false,
        'reachable': false,
        'note': humanizeSmmError(e.toString())
      };
    }
  }

  /// `platforms` = daftar platform (key, label, total, types).
  static Future<Map<String, dynamic>> platforms(String sessionKey) async {
    final r = await http
        .get(Uri.parse('$baseUrl/api/smm/platforms'),
            headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw SmmException(_msg(d, 'Gagal memuat daftar platform.'));
    return (d['data'] is Map<String, dynamic>)
        ? d['data'] as Map<String, dynamic>
        : {'platforms': d['data']};
  }

  static Future<List<dynamic>> services(String sessionKey,
      {String platform = '', String type = ''}) async {
    var uri = '$baseUrl/api/smm/services';
    final q = <String>[];
    if (platform.isNotEmpty)
      q.add('platform=${Uri.encodeQueryComponent(platform)}');
    if (type.isNotEmpty) q.add('type=${Uri.encodeQueryComponent(type)}');
    if (q.isNotEmpty) uri += '?${q.join('&')}';
    final r = await http
        .get(Uri.parse(uri), headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw SmmException(_msg(d, 'Gagal memuat daftar layanan.'));
    return (d['data'] as List?) ?? [];
  }

  static Future<Map<String, dynamic>> order(
    String sessionKey, {
    required String serviceId,
    required String target,
    required int quantity,
  }) async {
    final r = await http
        .post(Uri.parse('$baseUrl/api/smm/order'),
            headers: _headers(sessionKey),
            body: jsonEncode({
              'serviceId': serviceId,
              'target': target,
              'quantity': quantity,
            }))
        .timeout(const Duration(seconds: 40));
    final d = _decode(r);
    if (d['valid'] != true)
      throw SmmException(_msg(d, 'Gagal membuat order SMM.'));
    return d;
  }

  static Future<List<dynamic>> history(String sessionKey,
      {int limit = 50}) async {
    final r = await http
        .get(Uri.parse('$baseUrl/api/smm/history?limit=$limit'),
            headers: _headers(sessionKey))
        .timeout(const Duration(seconds: 20));
    final d = _decode(r);
    if (d['valid'] != true)
      throw SmmException(_msg(d, 'Gagal memuat riwayat.'));
    return (d['data'] as List?) ?? [];
  }
}

class SmmException implements Exception {
  final String message;
  SmmException(this.message);
  @override
  String toString() => message;
}
