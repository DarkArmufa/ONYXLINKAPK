/// Penerjemah pesan error teknis (HTTP / socket) menjadi pesan yang ramah user.
///
/// Dipakai oleh NokosApi dan SmmApi agar user tidak melihat teks mentah seperti
/// "Request failed with status code 400" atau "Connection refused".
String humanizeNokosError(String raw) => humanizeHttpError(raw);

String humanizeSmmError(String raw) => humanizeHttpError(raw);

String humanizeHttpError(String raw) {
  final msg = raw.trim();
  if (msg.isEmpty) return 'Terjadi kesalahan. Coba lagi.';
  final lower = msg.toLowerCase();

  // Pesan teknis dari package http / socket.
  if (lower.contains('connection refused') ||
      lower.contains('connection closed') ||
      lower.contains('failed host lookup') ||
      lower.contains('nodename nor servname') ||
      lower.contains('network is unreachable') ||
      lower.contains('connection reset')) {
    return 'Tidak dapat terhubung ke server X-ONXY. Periksa koneksi internet lalu coba lagi.';
  }
  if (lower.contains('timeout') || lower.contains('timed out')) {
    return 'Server terlalu lama merespons. Coba lagi sebentar.';
  }
  if (lower.contains('socketexception') || lower.contains('clientexception')) {
    return 'Koneksi ke server terputus. Periksa internet lalu coba lagi.';
  }

  // Pesan generik axios / http yang tidak informatif.
  final statusOnly = RegExp(r'^request failed with status code (\d{3})\.?$',
      caseSensitive: false);
  final m = statusOnly.firstMatch(msg);
  if (m != null) {
    final code = int.tryParse(m.group(1) ?? '') ?? 0;
    switch (code) {
      case 400:
        return 'Permintaan ditolak server. Periksa kembali pilihan layanan, negara, dan target.';
      case 401:
        return 'Sesi login kedaluwarsa. Silakan logout lalu login ulang.';
      case 402:
        return 'Saldo X-ONXY tidak mencukupi untuk order ini.';
      case 403:
        return 'Akses ditolak server. Coba login ulang.';
      case 404:
        return 'Layanan tidak ditemukan di server. Coba pilih ulang.';
      case 429:
        return 'Terlalu banyak permintaan. Tunggu beberapa saat lalu coba lagi.';
      case 500:
      case 502:
      case 503:
      case 504:
        return 'Server sedang bermasalah. Coba lagi beberapa saat lagi.';
      default:
        return 'Permintaan gagal (kode $code). Coba lagi.';
    }
  }

  // Pesan dari backend X-ONXY yang sudah ramah — teruskan apa adanya.
  return msg;
}
