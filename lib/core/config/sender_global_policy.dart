// Kebijakan UI Sender Global mengikuti config.js pada backend X-ONXY.
// Server tetap menjadi sumber otoritatif untuk izin dan penghitung kuota.
//
// FIX: Sinkronisasi dengan globalSenderQuota.js (backend):
//   - member    → 3  (sesuai config.js)
//   - vip       → -1 (unlimited, hardcode di backend)
//   - developer → -1 (unlimited, hardcode di backend)
//   - role lain → 3  (dari config.js senderGlobal.roleLimits)
const int senderGlobalWindowHours = 20;
const int senderGlobalDefaultLimit = 3;

const Map<String, int> senderGlobalRoleLimits = {
  'free':        0,   // role Free terkunci permanen
  'member':      3,   // 3 / 20 jam
  'vip':         -1,  // unlimited
  'developer':   -1,  // unlimited
  'reseller':    3,
  'admin':       3,
  'tk':          3,
  'owner':       3,
  'high_owner':  3,
  'kingz':       3,
  'founder':     3,
  'moderator':   3,
  'admin_atas':  3,
  'high_admin':  3,
  'mafia':       3,
  'staff':       3,
};

int senderGlobalLimitForRole(String role) {
  final normalized = role.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  // Fail closed untuk role tak dikenal, sama seperti pemeriksaan backend.
  return senderGlobalRoleLimits[normalized] ?? 0;
}

bool canUseSenderGlobal(String role) => senderGlobalLimitForRole(role) != 0;


/// Pesan diagnostik role yang konsisten dengan nilai lokal config.js.
/// Tidak mengubah izin atau mengaktifkan metode pengiriman apa pun.
String senderGlobalPolicyMessage(String role) {
  final normalized = role.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  final limit = senderGlobalLimitForRole(normalized);
  if (limit == 0) {
    return 'Role $normalized belum mendapat akses Sender Global dari API.';
  }
  if (limit < 0) {
    return 'Role $normalized: kuota Sender Global tidak dibatasi. Status akhir tetap ditentukan API.';
  }
  return 'Role $normalized: kuota Sender Global $limit setiap $senderGlobalWindowHours jam. API tetap menentukan izin.';
}
