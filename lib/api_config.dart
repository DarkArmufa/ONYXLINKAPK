import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// ─────────────────────────────────────────────────────────────────────
/// KONFIGURASI API X-ONXY
///
/// Alamat API tidak lagi mati di dalam APK. Saat aplikasi dibuka, alamat
/// dibaca dari Config.json publik di GitHub. Jadi kalau server pindah /
/// mati, cukup ubah Config.json — tanpa build ulang APK.
///
/// Urutan sumber (yang terakhir menang):
///   1. Nilai default di bawah (fallback bila offline pada sesi pertama)
///   2. Cache lokal dari sesi terakhir yang berhasil
///   3. Config.json dari GitHub
/// ─────────────────────────────────────────────────────────────────────

/// Alamat API bawaan APK. Hanya fallback.
const String defaultBaseUrl = 'http://89.144.30.51:4045';

/// Config.json publik — sumber alamat API saat runtime.
const String remoteConfigUrl =
    'https://raw.githubusercontent.com/DarkArmufa/apkxonxy/refs/heads/main/Config.json';

/// Alamat aktif. Dipakai seluruh aplikasi lewat `import '.../api_config.dart';`
String baseUrl = defaultBaseUrl;
String apiBaseUrl = defaultBaseUrl;

/// Kunci cache lokal konfigurasi terakhir yang valid.
const String _prefsKey = 'xonxy_api_config_v1';

/// Terakhir kali konfigurasi berhasil dimuat dari GitHub.
DateTime? lastRemoteConfigSync;

bool _loading = false;

/// Muat konfigurasi API: cache lokal lalu GitHub.
/// Tidak pernah melempar error — bila gagal, alamat lama tetap dipakai.
Future<void> loadRemoteConfig({
  Duration timeout = const Duration(seconds: 6),
  bool force = false,
}) async {
  if (_loading && !force) return;
  _loading = true;
  try {
    // 1) Cache lokal: aplikasi tetap bisa dipakai tanpa internet.
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_prefsKey);
      if (cached != null && cached.isNotEmpty) {
        final decoded = jsonDecode(cached);
        if (decoded is Map) {
          _apply(Map<String, dynamic>.from(decoded), persist: false);
        }
      }
    } catch (error) {
      debugPrint('X-ONXY config cache: $error');
    }

    // 2) GitHub — sumber utama.
    try {
      final response = await http
          .get(
            Uri.parse(remoteConfigUrl),
            headers: const {'Cache-Control': 'no-cache'},
          )
          .timeout(timeout);
      if (response.statusCode != 200) {
        debugPrint('X-ONXY config: HTTP ${response.statusCode}, pakai alamat lama');
        return;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        debugPrint('X-ONXY config: format JSON tidak dikenali');
        return;
      }
      final map = Map<String, dynamic>.from(decoded);
      final changed = _apply(map, persist: true);
      lastRemoteConfigSync = DateTime.now();
      debugPrint(
        'X-ONXY config dari GitHub: $apiBaseUrl'
        '${changed ? ' (diperbarui)' : ' (sama)'}',
      );
    } catch (error) {
      debugPrint('X-ONXY config GitHub gagal: $error');
    }
  } finally {
    _loading = false;
  }
}

/// Terapkan nilai dari JSON. Mengembalikan true bila alamat aktif berubah.
bool _apply(Map<String, dynamic> json, {required bool persist}) {
  final nextApi = _normalize(
    _read(json, const [
      'apiBaseUrl',
      'api_base_url',
      'baseUrl',
      'base_url',
      'url',
      'api',
    ]),
  );
  if (nextApi == null) return false;

  final nextBase = _normalize(
        _read(json, const [
          'baseUrl',
          'base_url',
          'apiBaseUrl',
          'api_base_url',
          'url',
          'api',
        ]),
      ) ??
      nextApi;

  final changed = nextApi != apiBaseUrl || nextBase != baseUrl;
  apiBaseUrl = nextApi;
  baseUrl = nextBase;

  if (persist) {
    unawaited(_cache(<String, dynamic>{'baseUrl': baseUrl, 'apiBaseUrl': apiBaseUrl}));
  }
  return changed;
}

/// Terapkan isi Config.json secara langsung (dipakai juga oleh pengujian).
bool applyConfigJson(Map<String, dynamic> json) => _apply(json, persist: false);

String? _read(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value;
  }
  return null;
}

/// Validasi + rapikan: hanya http/https, tanpa garis miring di akhir.
String? _normalize(String? raw) {
  if (raw == null) return null;
  var value = raw.trim();
  if (value.isEmpty) return null;
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !uri.hasScheme ||
      !(uri.isScheme('http') || uri.isScheme('https'))) {
    debugPrint('X-ONXY config: alamat tidak valid -> $raw');
    return null;
  }
  if (uri.host.isEmpty) return null;
  return value;
}

Future<void> _cache(Map<String, dynamic> value) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(value));
  } catch (error) {
    debugPrint('X-ONXY config simpan cache: $error');
  }
}

/// Paksa ambil ulang dari GitHub (mis. setelah API lama mati).
Future<void> refreshRemoteConfig() =>
    loadRemoteConfig(timeout: const Duration(seconds: 8), force: true);
