// X-ONXY: Kebijakan UI pembuatan akun VIP.
// Catatan keamanan: API wajib mengecek role session di server juga.
const Set<String> vipCreatorRoles = {'developer', 'staff', 'mafia', 'high_admin'};

bool canCreateVip(String? creatorRole) {
  final role = (creatorRole ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s-]+'), '_');
  return vipCreatorRoles.contains(role);
}

List<String> creatableRolesFor(List<String> roles, String? creatorRole) {
  final actor = (creatorRole ?? '').trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  return roles.where((role) {
    final target = role.toLowerCase();
    if (target == 'mafia' && actor != 'developer') return false;
    if (target == 'vip' && !canCreateVip(creatorRole)) return false;
    if (target == 'free' && !{'staff', 'developer'}.contains(actor)) return false;
    return true;
  }).toList(growable: false);
}
