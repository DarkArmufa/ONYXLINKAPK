import 'dart:math';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/theme/app_theme.dart';
import '../../core/services/xonxy_soundtrack_service.dart';

// ═══════════════════════════════════════════════════════════════
// MUSIC THEME — DYNAMIC dari AppThemeController
// ═══════════════════════════════════════════════════════════════
class _C {
  static Color get bg       => AppThemeController.current.background;
  static Color get surface  => AppThemeController.current.card;
  static Color get elevated => AppThemeController.current.surface;
  static Color get border   => AppThemeController.current.border;

  // Aksen — pakai primary
  static Color get accent   => AppThemeController.current.primary;

  // Text
  static Color get textP    => AppThemeController.current.text;
  static Color get textS    => AppThemeController.current.muted;
  static Color get textM    => AppThemeController.current.muted.withOpacity(0.7);
}

class MusikPage extends StatefulWidget {
  final AudioPlayer? sharedPlayer;
  final int? initialTrack;
  const MusikPage({super.key, this.sharedPlayer, this.initialTrack});

  @override
  State<MusikPage> createState() => _MusikPageState();
}

class _MusikPageState extends State<MusikPage> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Music Page memakai player tersendiri, tetapi BGM ditahan oleh service
  // selama halaman dibuka sehingga tidak saling menimpa suara.
  late final AudioPlayer _player;
  late final AnimationController _vinylAnimation;
  bool _stoppedByUser = false;
  bool _loadingTrack = false;
  String _activeGenre = 'Semua';
  final _bgm = XonxySoundtrackService.instance;
  late final Future<void> _bgmPaused;
  final _searchCtrl = TextEditingController();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;
  bool _closing = false;
  bool _resumePreviewOnForeground = false;
  int _playVersion = 0;
  /// Lagu lokal mengikuti tema aktif: Ramadhan → Maher, Konoha → Naruto.
  Map<String, dynamic> get _localSong => <String, dynamic>{
        'title': _isKonoha ? 'Konoha Soundtrack' : 'Ramadhan Soundtrack',
        'artist': 'X-ONXY Audio Engine',
        'album': 'Offline Music',
        'img': '',
        'preview': XonxySoundtrackService.instance.soundtrackAsset,
        'local': true,
        'itunesUrl': '',
      };

  bool get _isKonoha =>
      AppThemeController.current.id == AppThemes.konohaModern.id;

  bool _playing    = false;
  bool _shuffle    = false;
  bool _repeat     = false;
  Duration _pos    = Duration.zero;
  Duration _dur    = Duration.zero;

  late List<Map<String, dynamic>> _results = [Map<String, dynamic>.from(_localSong)];
  bool _searching  = false;
  String _errMsg   = '';

  Map<String, dynamic>? _nowPlaying;

  /// Perbarui entri lagu lokal saat tema diganti dari halaman lain.
  void _onThemeChanged() {
    if (!mounted) return;
    final local = _results.isNotEmpty && _results.first['local'] == true;
    if (!local) return;
    setState(() => _results[0] = Map<String, dynamic>.from(_localSong));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppThemeController.instance.addListener(_onThemeChanged);
    _vinylAnimation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    _bgmPaused = _bgm.enterMusicPage();
    _player = AudioPlayer();
    // 30% mengikuti volume halaman lain di luar layar intro musik.
    _player.setVolume(XonxySoundtrackService.backgroundVolume);
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final nowPlaying = state == PlayerState.playing;
      if (nowPlaying) {
        if (!_vinylAnimation.isAnimating) _vinylAnimation.repeat();
      } else {
        _vinylAnimation.stop();
      }
      setState(() => _playing = nowPlaying);
    });
    _positionSub = _player.onPositionChanged.listen((position) {
      if (mounted) setState(() => _pos = position);
    });
    _durationSub = _player.onDurationChanged.listen((duration) {
      if (mounted) setState(() => _dur = duration);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!_closing) _nextTrack();
    });
    // Selalu sediakan lagu lokal; katalog online hanya pelengkap.
    _search('Top Hits');
  }

  @override
  void dispose() {
    _closing = true;
    WidgetsBinding.instance.removeObserver(this);
    AppThemeController.instance.removeListener(_onThemeChanged);
    _playVersion++;
    _vinylAnimation.dispose();
    _searchCtrl.dispose();
    _stateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    unawaited(_closeAudio());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_closing) return;
    if (state == AppLifecycleState.resumed) {
      if (_resumePreviewOnForeground) {
        _resumePreviewOnForeground = false;
        _player.resume().catchError((Object error) {
          debugPrint('X-ONXY preview resume error: $error');
        });
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_playing) {
        _resumePreviewOnForeground = state != AppLifecycleState.detached;
        _player.pause().catchError((Object error) {
          debugPrint('X-ONXY preview pause error: $error');
        });
      }
    }
  }

  Future<void> _closeAudio() async {
    try {
      await _player.stop();
      await _player.dispose();
    } catch (error) {
      debugPrint('X-ONXY music player cleanup: $error');
    } finally {
      await _bgmPaused;
      await _bgm.leaveMusicPage();
    }
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _searching = true;
      _errMsg = '';
    });
    try {
      final url = Uri.https('itunes.apple.com', '/search', {
        'term': query.trim(),
        'media': 'music',
        'limit': '30',
        'entity': 'song',
        'country': 'ID',
      });
      final res = await http.get(url).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final raw = (data['results'] as List?) ?? [];
      final online = raw.whereType<Map>().map((t) => <String, dynamic>{
        'title': (t['trackName'] ?? '').toString(),
        'artist': (t['artistName'] ?? '').toString(),
        'album': (t['collectionName'] ?? '').toString(),
        'img': (t['artworkUrl100'] ?? '').toString().replaceAll('100x100', '300x300'),
        'preview': (t['previewUrl'] ?? '').toString(),
        'itunesUrl': (t['trackViewUrl'] ?? '').toString(),
        'local': false,
      }).where((t) => (t['preview'] as String).startsWith('https://')).toList();
      if (!mounted || _closing) return;
      setState(() {
        _results = [Map<String, dynamic>.from(_localSong), ...online];
        _searching = false;
        if (online.isEmpty) _errMsg = 'Belum ada cuplikan online. Lagu X-ONXY lokal tetap bisa diputar.';
      });
    } catch (error) {
      debugPrint('X-ONXY search error: $error');
      if (!mounted || _closing) return;
      setState(() {
        _results = [Map<String, dynamic>.from(_localSong)];
        _errMsg = 'Katalog online tidak tersedia. Lagu X-ONXY lokal bisa diputar tanpa internet.';
        _searching = false;
      });
    }
  }

  Future<void> _play(Map<String, dynamic> track) async {
    final url = (track['preview'] ?? '').toString();
    if (url.isEmpty || _closing) return;
    final version = ++_playVersion;
    setState(() {
      _errMsg = '';
      _nowPlaying = track;
      _stoppedByUser = false;
      _loadingTrack = true;
      _pos = Duration.zero;
      _dur = Duration.zero;
    });
    try {
      // Jeda BGM selesai sebelum lagu pilihan mulai berbunyi.
      await _bgmPaused;
      if (_closing || version != _playVersion) return;
      await _player.stop();
      if (_closing || version != _playVersion) return;
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setVolume(XonxySoundtrackService.backgroundVolume);
      if (_closing || version != _playVersion) return;
      final isLocal = track['local'] == true;
      await _player.play(isLocal ? AssetSource(url) : UrlSource(url));
      if (mounted && !_closing && version == _playVersion) {
        setState(() => _loadingTrack = false);
      }
    } catch (error) {
      debugPrint('X-ONXY track play error: $error');
      if (!mounted || _closing || version != _playVersion) return;
      setState(() {
        _playing = false;
        _loadingTrack = false;
        _vinylAnimation.stop();
        _errMsg = track['local'] == true
            ? 'MP3 lokal tidak tersedia. Pastikan ${XonxySoundtrackService.instance.soundtrackAsset} ada di APK.'
            : 'Pratinjau lagu gagal diputar. Coba lagu lain atau X-ONXY lokal.';
      });
    }
  }

  Future<void> _togglePlay() async {
    try {
      if (_playing) {
        await _player.pause();
      } else if (_nowPlaying != null) {
        if (_stoppedByUser) {
          await _play(_nowPlaying!);
        } else {
          await _player.resume();
        }
      } else {
        await _play(_results.first);
      }
    } catch (error) {
      if (mounted) setState(() => _errMsg = 'Tidak dapat melanjutkan lagu. Pilih lagu lagi.');
    }
  }

  Future<void> _stopPlayback() async {
    if (_closing) return;
    ++_playVersion; // Batalkan request play sebelumnya jika masih berlangsung.
    _vinylAnimation.stop();
    _vinylAnimation.value = 0;
    setState(() {
      _loadingTrack = false;
      _playing = false;
      _stoppedByUser = true;
      _pos = Duration.zero;
    });
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('X-ONXY music stop error: $error');
    }
  }

  void _nextTrack() {
    if (_results.isEmpty || _nowPlaying == null) return;
    final idx = _results.indexWhere((t) => t['preview'] == _nowPlaying!['preview']);
    if (idx < 0) return;
    int next;
    if (_shuffle && _results.length > 1) {
      next = Random().nextInt(_results.length - 1);
      if (next >= idx) next++;
    } else if (_repeat) {
      next = idx;
    } else {
      next = (idx + 1) % _results.length;
    }
    unawaited(_play(_results[next]));
  }

  void _prevTrack() {
    if (_results.isEmpty || _nowPlaying == null) return;
    final idx = _results.indexWhere((t) => t['preview'] == _nowPlaying!['preview']);
    if (idx < 0) return;
    unawaited(_play(_results[(idx - 1 + _results.length) % _results.length]));
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) => Scaffold(
        backgroundColor: Colors.transparent,
        body: NebulaPageBody(child: Stack(
          children: [
            Positioned(
              top: -95,
              right: -105,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [theme.primary.withOpacity(0.17), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 80,
              left: -120,
              child: IgnorePointer(
                child: Container(
                  width: 270,
                  height: 270,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [theme.secondary.withOpacity(0.13), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(theme),
                  _buildSearchBar(theme),
                  _buildGenreChips(theme),
                  _buildPlayerCard(theme),
                  _buildLibraryTitle(theme),
                  Expanded(child: _buildResults(theme)),
                ],
              ),
            ),
          ],
        )),
      ),
    );
  }

  Widget _buildHeader(AppThemePreset theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 13),
      child: Row(
        children: [
          _roundAction(theme, Icons.arrow_back_ios_new_rounded, () => Navigator.pop(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'X-ONXY MUSIC',
                  style: TextStyle(
                    color: theme.text,
                    fontFamily: 'Astral',
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'YOUR COSMIC PLAYLIST',
                  style: TextStyle(
                    color: theme.muted,
                    fontFamily: 'Astral',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.border.withOpacity(0.7)),
            ),
            child: Row(children: [
              Icon(Icons.headphones_rounded, size: 17, color: theme.primary),
              const SizedBox(width: 6),
              Text('AUDIO', style: TextStyle(color: theme.text, fontSize: 10,
                  fontWeight: FontWeight.w800, fontFamily: 'Astral')),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _roundAction(AppThemePreset theme, IconData icon, VoidCallback onTap) {
    return Material(
      color: theme.card,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          width: 41,
          height: 41,
          decoration: BoxDecoration(
            border: Border.all(color: theme.border.withOpacity(0.6)),
            borderRadius: BorderRadius.circular(13),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: theme.text),
        ),
      ),
    );
  }

  Widget _buildSearchBar(AppThemePreset theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 49,
        decoration: BoxDecoration(
          color: theme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border.withOpacity(0.7)),
          boxShadow: [BoxShadow(color: theme.primary.withOpacity(0.07),
              blurRadius: 13, offset: const Offset(0, 4))],
        ),
        child: TextField(
          controller: _searchCtrl,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: theme.text, fontSize: 13,
              fontWeight: FontWeight.w700, fontFamily: 'Astral'),
          decoration: InputDecoration(
            hintText: 'Cari lagu atau artis...',
            hintStyle: TextStyle(color: theme.muted, fontSize: 12,
                fontFamily: 'Astral'),
            prefixIcon: Icon(Icons.search_rounded, color: theme.primary, size: 22),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Cari lagu',
                    icon: Icon(Icons.arrow_forward_rounded, color: theme.primary),
                    onPressed: () => _search(_searchCtrl.text),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _buildGenreChips(AppThemePreset theme) {
    const genres = ['Semua', 'Pop', 'Hip-Hop', 'Lo-Fi', 'K-Pop', 'Indonesia'];
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 9),
        itemCount: genres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final genre = genres[index];
          final selected = _activeGenre == genre;
          return GestureDetector(
            onTap: () {
              setState(() => _activeGenre = genre);
              _search(genre == 'Semua' ? 'Top Hits' : genre);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
              decoration: BoxDecoration(
                gradient: selected ? LinearGradient(colors: [theme.primary, theme.secondary]) : null,
                color: selected ? null : theme.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: selected ? theme.primary : theme.border.withOpacity(0.7)),
              ),
              child: Center(child: Text(genre, style: TextStyle(
                color: selected ? Colors.white : theme.text,
                fontFamily: 'Astral', fontSize: 11,
                fontWeight: FontWeight.w800,
              ))),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlayerCard(AppThemePreset theme) {
    final song = _nowPlaying ?? _localSong;
    final progress = _dur.inMilliseconds > 0
        ? (_pos.inMilliseconds / _dur.inMilliseconds).clamp(0.0, 1.0).toDouble()
        : 0.0;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [theme.card, Color.lerp(theme.card, theme.primary, 0.10)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: theme.primary.withOpacity(0.30)),
        boxShadow: [BoxShadow(color: theme.primary.withOpacity(0.12),
            blurRadius: 24, offset: const Offset(0, 11))],
      ),
      child: Column(
        children: [
          Row(children: [
            Icon(Icons.circle, color: _playing ? const Color(0xFF26CE9A) : theme.muted, size: 8),
            const SizedBox(width: 7),
            Text(_loadingTrack ? 'MEMUAT LAGU' : _playing ? 'NOW PLAYING' : 'MUSIC READY',
                style: TextStyle(color: theme.muted, fontSize: 10,
                    letterSpacing: 1.1, fontWeight: FontWeight.w800, fontFamily: 'Astral')),
            const Spacer(),
            _animatedEqualizer(theme, height: 16),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            height: 142,
            child: Center(child: _vinylDisc(theme, song)),
          ),
          const SizedBox(height: 10),
          Text((song['title'] ?? 'X-ONXY Soundtrack').toString(),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.text, fontSize: 17,
                  fontWeight: FontWeight.w900, fontFamily: 'Astral')),
          const SizedBox(height: 3),
          Text((song['artist'] ?? 'X-ONXY Audio Engine').toString(),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.muted, fontSize: 11,
                  fontWeight: FontWeight.w700, fontFamily: 'Astral')),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: theme.primary,
              inactiveTrackColor: theme.border.withOpacity(0.5),
              thumbColor: theme.primary,
              overlayColor: theme.primary.withOpacity(0.10),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 13),
            ),
            child: Slider(
              min: 0,
              max: 1,
              value: progress,
              onChanged: _dur.inMilliseconds > 0
                  ? (value) {
                      _player.seek(Duration(milliseconds: (value * _dur.inMilliseconds).round()));
                    }
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(_fmt(_pos), style: TextStyle(color: theme.muted,
                  fontSize: 10, fontFamily: 'Astral')),
              Text(_dur == Duration.zero ? '--:--' : _fmt(_dur),
                  style: TextStyle(color: theme.muted, fontSize: 10, fontFamily: 'Astral')),
            ]),
          ),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _smallMusicControl(theme, Icons.skip_previous_rounded, _prevTrack),
            const SizedBox(width: 12),
            _bigPlayButton(theme),
            const SizedBox(width: 10),
            _stopButton(theme),
            const SizedBox(width: 12),
            _smallMusicControl(theme, Icons.skip_next_rounded, _nextTrack),
          ]),
        ],
      ),
    );
  }

  Widget _vinylDisc(AppThemePreset theme, Map<String, dynamic> song) {
    return AnimatedBuilder(
      animation: _vinylAnimation,
      builder: (context, _) => Transform.rotate(
        angle: _vinylAnimation.value * 2 * pi,
        child: Container(
          width: 142,
          height: 142,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF101323),
            border: Border.all(color: theme.secondary.withOpacity(0.65), width: 2.3),
            boxShadow: [
              BoxShadow(
                color: theme.primary.withOpacity(_playing ? 0.37 : 0.12),
                blurRadius: _playing ? 27 : 13,
                spreadRadius: _playing ? 3 : 0,
              ),
            ],
          ),
          child: Stack(alignment: Alignment.center, children: [
            for (final radius in [126.0, 111.0, 96.0, 81.0])
              Container(
                width: radius,
                height: radius,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.12), width: 1),
                ),
              ),
            Container(
              width: 73,
              height: 73,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [theme.primary, theme.secondary]),
              ),
              child: ClipOval(
                child: _songArtwork(song, 67, localImage: true),
              ),
            ),
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.card,
                border: Border.all(color: theme.primary, width: 1.4),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _songArtwork(Map<String, dynamic> song, double size, {bool localImage = false}) {
    final imageUrl = (song['img'] ?? '').toString();
    if (song['local'] == true || imageUrl.isEmpty) {
      return Image.asset(
        'assets/images/logo.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          color: _C.elevated,
          child: Icon(Icons.music_note_rounded, color: _C.accent, size: size * 0.4),
        ),
      );
    }
    return Image.network(
      imageUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        width: size,
        height: size,
        color: _C.elevated,
        child: Icon(Icons.music_note_rounded, color: _C.accent, size: size * 0.4),
      ),
    );
  }

  Widget _animatedEqualizer(AppThemePreset theme, {double height = 17}) {
    return AnimatedBuilder(
      animation: _vinylAnimation,
      builder: (_, __) => SizedBox(
        height: height,
        width: 31,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(5, (index) {
            final wave = (sin((_vinylAnimation.value * 30 * pi) + index * 1.1) + 1) / 2;
            final h = _playing ? 4.0 + wave * (height - 4) : 4.0;
            return Container(
              width: 3.3,
              height: h,
              decoration: BoxDecoration(
                color: index.isEven ? theme.primary : theme.secondary,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _bigPlayButton(AppThemePreset theme) {
    return GestureDetector(
      onTap: _loadingTrack ? null : _togglePlay,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: 64,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [theme.primary, theme.secondary]),
          borderRadius: BorderRadius.circular(19),
          boxShadow: [BoxShadow(color: theme.primary.withOpacity(_playing ? 0.35 : 0.15),
              blurRadius: _playing ? 19 : 9, offset: const Offset(0, 7))],
        ),
        child: _loadingTrack
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey(_playing),
                  color: Colors.white,
                  size: 36,
                ),
              ),
      ),
    );
  }

  Widget _stopButton(AppThemePreset theme) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _nowPlaying == null || _stoppedByUser ? null : _stopPlayback,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _stoppedByUser ? theme.primary.withOpacity(0.13) : theme.surface,
            border: Border.all(color: _stoppedByUser ? theme.primary : theme.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 230),
            child: Icon(
              _stoppedByUser ? Icons.check_rounded : Icons.stop_rounded,
              key: ValueKey(_stoppedByUser),
              color: _stoppedByUser ? theme.primary : theme.text,
              size: 23,
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallMusicControl(AppThemePreset theme, IconData icon, VoidCallback onTap) {
    return IconButton(
      tooltip: icon == Icons.skip_next_rounded ? 'Lagu berikutnya' : 'Lagu sebelumnya',
      icon: Icon(icon, size: 28, color: theme.text),
      onPressed: _loadingTrack ? null : onTap,
    );
  }

  Widget _buildLibraryTitle(AppThemePreset theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 13, 20, 6),
      child: Row(children: [
        Text('PLAYLIST', style: TextStyle(color: theme.text,
            fontWeight: FontWeight.w900, fontSize: 15, fontFamily: 'Astral')),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: theme.primary.withOpacity(0.13),
              borderRadius: BorderRadius.circular(9)),
          child: Text('${_results.length} LAGU', style: TextStyle(
              color: theme.primary, fontSize: 10, fontWeight: FontWeight.w800)),
        ),
        const Spacer(),
        if (_searching)
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(
              color: theme.primary, strokeWidth: 2)),
      ]),
    );
  }

  Widget _buildResults(AppThemePreset theme) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
      itemCount: _results.length + (_errMsg.isNotEmpty ? 1 : 0),
      itemBuilder: (_, index) {
        if (_errMsg.isNotEmpty && index == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: theme.primary.withOpacity(0.08),
            ),
            child: Text(_errMsg, style: TextStyle(color: theme.muted,
                fontSize: 11, fontFamily: 'Astral')),
          );
        }
        final i = index - (_errMsg.isNotEmpty ? 1 : 0);
        final song = _results[i];
        final selected = _nowPlaying != null &&
            (_nowPlaying!['preview'] == song['preview']);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: selected ? theme.primary.withOpacity(0.10) : theme.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _play(song),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? theme.primary.withOpacity(0.65)
                      : theme.border.withOpacity(0.50)),
                ),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: _songArtwork(song, 45),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((song['title'] ?? '').toString(),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: selected ? theme.primary : theme.text,
                              fontSize: 12.5, fontWeight: FontWeight.w900,
                              fontFamily: 'Astral')),
                      const SizedBox(height: 4),
                      Text((song['artist'] ?? '').toString(),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: theme.muted, fontSize: 11,
                              fontFamily: 'Astral')),
                    ]),
                  ),
                  const SizedBox(width: 5),
                  if (selected && _playing)
                    _animatedEqualizer(theme, height: 22)
                  else
                    Icon(Icons.play_circle_outline_rounded, color: selected ? theme.primary
                        : theme.muted, size: 25),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
