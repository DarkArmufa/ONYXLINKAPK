// Nama tampilan role X-ONXY; kode role API/database tidak berubah.
// admin_atas ditampilkan sebagai ADMIN, admin ditampilkan sebagai PARTNER.
String xonxyRoleDisplay(String role, {String? fallback}) {
  final normalized = role.trim().toLowerCase().replaceAll('-', '_');
  switch (normalized) {
    case 'free':
      return 'FREE';
    case 'mafia':
      return 'MAFIA';
    case 'admin_atas':
    case 'admin atas':
      return 'ADMIN';
    case 'admin':
      return 'PARTNER';
    default:
      if (fallback != null && fallback.trim().isNotEmpty) return fallback.trim();
      return role.trim().replaceAll('_', ' ');
  }
}
