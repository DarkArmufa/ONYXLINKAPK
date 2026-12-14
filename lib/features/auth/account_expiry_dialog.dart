import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

/// Dialog untuk role berbayar, keputusan tersimpan di API.
/// Free tidak punya opsi perpanjang, dan akun permanen tidak ditampilkan.
/// Role yang bisa expired: member dan vip. Semua role lain bersifat permanen.
const _expiryRoles = {'member', 'vip', 'free'};

Future<void> showAccountExpiryDialog(
  BuildContext context, {
  required String username,
  required String password,
  required Map<String, dynamic> status,
  required VoidCallback onFinish,
}) async {
  final role = (status['role'] ?? '').toString().toLowerCase();
  // Role selain member/vip/free bersifat permanen — dialog expired tidak ditampilkan.
  if (!_expiryRoles.contains(role)) {
    if (context.mounted) onFinish();
    return;
  }
  final canRenew = status['canRenew'] == true &&
      role != 'free' && status['state'] == 'renewal_grace';
  final Color accent = AppThemeController.current.primary;
  final endAt = DateTime.tryParse((status['renewalDeadline'] ?? '').toString())?.toLocal();
  final deadline = endAt == null ? 'sesuai batas dari server'
      : '${endAt.day.toString().padLeft(2, '0')}/${endAt.month.toString().padLeft(2, '0')}/${endAt.year} '
        '${endAt.hour.toString().padLeft(2, '0')}:${endAt.minute.toString().padLeft(2, '0')}';
  if (!context.mounted) return;

  final action = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppThemeHelper.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: accent, width: 2),
      ),
      title: Row(children: [
        Icon(Icons.timer_off_rounded, color: accent),
        const SizedBox(width: 10),
        const Expanded(child: Text('Masa Akun Habis',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19))),
      ]),
      content: Text(canRenew
        ? 'Akses akun @$username sudah expired. Mau perpanjang? Jika tidak, akun dihapus sekarang. Hubungi admin sebelum $deadline, karena setelah itu akun otomatis dihapus.'
        : 'Akun @$username sudah expired dan dihapus otomatis. Akun yang sudah dihapus tidak dapat dipakai lagi.',
        style: const TextStyle(fontSize: 14, height: 1.5)),
      actions: [
        if (canRenew) ...[
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('TIDAK, HAPUS'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: accent),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.autorenew_rounded),
            label: const Text('PERPANJANG'),
          ),
        ] else FilledButton(
          onPressed: () => Navigator.pop(dialogContext, null),
          child: const Text('MENGERTI'),
        ),
      ],
    ),
  );

  if (!context.mounted) return;
  if (canRenew && action == true) {
    final uri = Uri.parse('https://t.me/DarkArmufa');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka Telegram. Hubungi admin secara manual.')),
      );
    }
  } else if (canRenew && action == false) {
    try {
      final response = await http.post(Uri.parse('$baseUrl/api/account/expiry-decision'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password, 'decision': 'decline'}),
      );
      final data = jsonDecode(response.body);
      if (data is! Map || data['deleted'] != true) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Penghapusan belum berhasil. Akun tetap terkunci; hubungi admin.')),
        );
      }
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa menghubungi server untuk menghapus akun.')),
      );
    }
  }
  if (context.mounted) onFinish();
}
