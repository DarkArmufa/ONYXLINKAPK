import 'dart:convert';
import 'package:http/http.dart' as http;

/// AM PREM Toolkit endpoints documented at:
/// https://am.noxxyrorr.biz.id/docs
///
/// Endpoint publik ini tidak memerlukan API key.
/// Operasi terbatas pada statistik publik dan permintaan email login yang
/// dilakukan pengguna secara sadar; kredensial/magic link tidak ditransfer
/// oleh aplikasi ini. Generator lisensi dan verifikasi token tidak dipanggil.
class AmPremPublicApi {
  static const String baseUrl = 'https://am.noxxyrorr.biz.id';
  static const String statsPath = '/api/stats';
  static const String sendLinkPath = '/api/send-link';

  static Future<AmPremPublicStats> getStats() async {
    final response = await http.get(Uri.parse('$baseUrl$statsPath'))
        .timeout(const Duration(seconds: 12));
    final data = _decode(response);
    if (response.statusCode != 200 || data['success'] != true) {
      throw AmPremApiException(response.statusCode,
        _apiMessage(data, response.statusCode));
    }
    return AmPremPublicStats(
      total: _count(data['total']),
      today: _count(data['today']),
    );
  }

  /// Meminta layanan pihak ketiga mengirim tautan ke email yang sudah
  /// dikonfirmasi oleh pengguna sebagai miliknya. Tidak memproses tautan,
  /// token, OTP, kata sandi, atau status berlangganan.
  static Future<AmPremSendResult> sendLoginLink(String email) async {
    final response = await http.post(
      Uri.parse('$baseUrl$sendLinkPath'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim()}),
    ).timeout(const Duration(seconds: 20));
    final data = _decode(response);
    if (response.statusCode < 200 || response.statusCode >= 300 ||
        data['success'] != true) {
      throw AmPremApiException(response.statusCode,
        _apiMessage(data, response.statusCode));
    }
    return AmPremSendResult(
      email: (data['email'] ?? email).toString(),
      message: (data['message'] ?? 'Permintaan email diproses').toString(),
    );
  }

  static Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Kesalahan JSON dijelaskan tanpa menampilkan isi server mentah.
    }
    throw AmPremApiException(response.statusCode,
      'Server mengembalikan respons yang bukan JSON valid.');
  }

  static String _apiMessage(Map<String, dynamic> data, int code) {
    final message = data['message'] ?? data['error'];
    if (message is String && message.trim().isNotEmpty) return message;
    switch (code) {
      case 400: return 'Alamat email tidak diterima oleh server.';
      case 403: return 'Akses permintaan ditolak oleh server.';
      case 429: return 'Batas permintaan telah tercapai, coba lagi nanti.';
      case 500: return 'Layanan sedang mengalami gangguan.';
      default: return 'Permintaan gagal (HTTP $code).';
    }
  }

  static int _count(dynamic value) =>
      value is num ? value.toInt() : (int.tryParse('$value') ?? 0);
}

class AmPremPublicStats {
  final int total;
  final int today;
  const AmPremPublicStats({required this.total, required this.today});
}

class AmPremSendResult {
  final String email;
  final String message;
  const AmPremSendResult({required this.email, required this.message});
}

class AmPremApiException implements Exception {
  final int statusCode;
  final String message;
  const AmPremApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}
