import 'package:flutter/material.dart';
import '../../core/widgets/ramadan_backdrop.dart';

const _emerald = Color(0xFF0B241A);
const _panel = Color(0xE61A382B);
const _gold = Color(0xFFFFD675);
const _mint = Color(0xFF8FECC0);

class OnxycraffHubPage extends StatelessWidget {
  const OnxycraffHubPage({super.key, required this.username});
  final String username;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _emerald,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RamadanBackdrop(),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: _emerald.withOpacity(.88),
                  foregroundColor: Colors.white,
                  title: const Text('ONXYCRAFF',
                      style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                  actions: [
                    IconButton(
                      tooltip: 'Kembali ke X-ONXY',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const _HeroPanel(),
                      const SizedBox(height: 18),
                      Text('Selamat datang, $username',
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 18),
                      const Text('PILIH MODE',
                          style: TextStyle(color: _gold, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                      const SizedBox(height: 10),
                      const _ModeTile(
                        icon: Icons.construction_rounded,
                        title: 'Creative',
                        description: 'Bangun dan rancang dunia voxel tanpa batas.',
                        status: 'ENGINE BELUM TERPASANG',
                      ),
                      const _ModeTile(
                        icon: Icons.terrain_rounded,
                        title: 'Survival',
                        description: 'Eksplorasi, kumpulkan sumber daya, dan bertahan.',
                        status: 'ENGINE BELUM TERPASANG',
                      ),
                      const _ModeTile(
                        icon: Icons.explore_rounded,
                        title: 'Adventure',
                        description: 'Jelajahi area dan selesaikan tantangan.',
                        status: 'ENGINE BELUM TERPASANG',
                      ),
                      const SizedBox(height: 18),
                      const Text('MULTIPLAYER',
                          style: TextStyle(color: _gold, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                      const SizedBox(height: 10),
                      const _StatusPanel(
                        icon: Icons.public_rounded,
                        title: 'Public Worlds',
                        detail: 'Menunggu game server, autentikasi pemain, dan protokol sinkronisasi.',
                      ),
                      const _StatusPanel(
                        icon: Icons.lock_rounded,
                        title: 'Private Room',
                        detail: 'Room ID, password, undangan, dan penyimpanan dunia belum diaktifkan.',
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Status integrasi: halaman ini adalah pintu masuk ONXYCRAFF. '
                        'Belum ada engine 3D, world persistence, atau multiplayer aktif. '
                        'Fitur tersebut tidak ditampilkan sebagai siap sampai backend dan gameplay benar-benar tersedia.',
                        style: TextStyle(color: Colors.white60, height: 1.5, fontSize: 12),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _gold.withOpacity(.55)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xE62A5B42), Color(0xE610241B)],
          ),
          boxShadow: [BoxShadow(color: _mint.withOpacity(.10), blurRadius: 28, spreadRadius: 1)],
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.nightlight_round, color: _gold, size: 34),
          SizedBox(height: 14),
          Text('RAMADAN KAREEM EDITION',
              style: TextStyle(color: _mint, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.8)),
          SizedBox(height: 8),
          Text('Craft your own world.',
              style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900, height: 1.08)),
          SizedBox(height: 8),
          Text('Emerald • Gold • Midnight',
              style: TextStyle(color: _gold, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.icon, required this.title, required this.description, required this.status});
  final IconData icon;
  final String title;
  final String description;
  final String status;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _gold.withOpacity(.22)),
        ),
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(color: _mint.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: _mint),
          ),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text(description, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 7),
            Text(status, style: const TextStyle(color: _gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .8)),
          ])),
        ]),
      );
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(.10)),
        ),
        child: Row(children: [
          Icon(icon, color: _gold, size: 25),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(detail, style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.4)),
          ])),
          const Icon(Icons.hourglass_top_rounded, color: _gold, size: 17),
        ]),
      );
}
