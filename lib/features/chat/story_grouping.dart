/// Pengelompokan Story: satu lingkaran per akun, berisi semua upload aktifnya.
/// Murni Dart, supaya dapat diuji tanpa backend/API.
DateTime storyCreatedAt(Map<String, dynamic> story) {
  final raw = story['time'] ?? story['createdAt'] ??
      story['created_at'] ?? story['timestamp'] ?? story['date'];
  if (raw is num) {
    final number = raw.toInt();
    final milliseconds = number.abs() < 100000000000 ? number * 1000 : number;
    return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
  }
  return DateTime.tryParse(raw?.toString() ?? '') ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

/// Urutkan slide dalam tiap grup dari lama ke baru, dan grup dari
/// upload terbaru ke terlama. Username dibandingkan tanpa membedakan kapital.
List<List<Map<String, dynamic>>> groupStoriesByOwner(
  Iterable<Map<String, dynamic>> stories,
) {
  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final story in stories) {
    final owner = (story['username']?.toString() ?? '').trim().toLowerCase();
    // Record tanpa pemilik jangan sembarang digabung ke akun lain.
    final groupKey = owner.isEmpty
        ? 'unknown:${story['id']?.toString() ?? identityHashCode(story)}'
        : owner;
    grouped.putIfAbsent(groupKey, () => []).add(story);
  }
  final groups = grouped.values.toList();
  for (final group in groups) {
    group.sort((a, b) => storyCreatedAt(a).compareTo(storyCreatedAt(b)));
  }
  groups.sort((a, b) => storyCreatedAt(b.last).compareTo(storyCreatedAt(a.last)));
  return groups;
}
