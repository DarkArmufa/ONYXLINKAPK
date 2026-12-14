import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../api_config.dart';

/// Durasi Free hanya dari API/config.js, bukan durasi yang dikirim user.
Future<int?> fetchFreeRoleDurationDays() async {
  try {
    final response = await http.get(Uri.parse('$apiBaseUrl/api/free-role/settings'))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body);
    if (data is! Map || data['valid'] != true || data['role'] != 'free') return null;
    final days = data['durationDays'];
    if (days is int && days >= 1 && days <= 36500) return days;
  } catch (_) { // Gagal ambil kebijakan: nonaktifkan create Free, jangan nebak durasi.
  }
  return null;
}
