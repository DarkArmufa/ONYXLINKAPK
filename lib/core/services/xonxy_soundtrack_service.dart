import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// Pemutar soundtrack X-ONXY tunggal untuk satu sesi aplikasi.
/// Tidak dimiliki oleh sebuah halaman, jadi perpindahan route tidak mematikan audio.
/// Audio dijeda saat aplikasi tidak berada di depan dan berhenti saat logout.
class XonxySoundtrackService extends ChangeNotifier with WidgetsBindingObserver {
  XonxySoundtrackService._() {
    WidgetsBinding.instance.addObserver(this);
    _player = AudioPlayer();
    _stateSubscription = _player.onPlayerStateChanged.listen((state) {
      final current = state == PlayerState.playing;
      if (_playing != current) {
        _playing = current;
        notifyListeners();
      }
    });
    // Trek BGM terikat ke tema: ganti tema dari halaman mana pun
    // (landing, ThemePage, dashboard) langsung mengganti treknya.
    _themeId = AppThemeController.current.id;
    AppThemeController.instance.addListener(_onThemeChanged);
  }

  String _themeId = '';

  void _onThemeChanged() {
    final id = AppThemeController.current.id;
    if (id == _themeId) return;
    _themeId = id;
    unawaited(syncThemeAsset());
  }

  static final XonxySoundtrackService instance = XonxySoundtrackService._();

  /// BGM per tema:
  /// - Ramadhan × Modern → `maher.mp3` (Ramadhan)
  /// - Konoha × Modern   → `naruto.mp3` (Naruto)
  /// - Crimson Noir      → `maher.mp3` (fallback, satu-satunya trek netral)
  static const String ramadhanTrack = AppThemes.ramadhanTrack;
  static const String konohaTrack = AppThemes.konohaTrack;
  static const String crimsonTrack = AppThemes.ramadhanTrack;

  /// Aset BGM yang sesuai tema aktif.
  String get soundtrackAsset =>
      AppThemes.soundtrackFor(AppThemeController.current.id);

  static const double introVolume = 1.0;
  static const double backgroundVolume = 0.30;

  late final AudioPlayer _player;
  StreamSubscription<PlayerState>? _stateSubscription;
  bool _playing = false;
  bool _ready = true;
  bool _muted = false;
  double _volume = introVolume;
  bool _started = false;
  bool _starting = false;
  int _sessionVersion = 0;
  bool _foreground = true;
  bool _resumeWhenForeground = false;
  bool _miniBarHidden = false;
  int _externalPageCount = 0;
  bool _resumeAfterExternal = false;
  String? _loadedAsset;

  bool get isPlaying => _playing;
  bool get isReady => _ready;
  bool get isMuted => _muted;
  bool get isStarted => _started;
  bool get isMiniBarHidden => _miniBarHidden;
  bool get isExternalMusicOpen => _externalPageCount > 0;

  /// Jeda BGM saat halaman Musik memutar lagu lain: tidak ada dua player
  /// yang terdengar bersamaan. Posisi BGM dipertahankan oleh pause/resume.
  Future<void> enterMusicPage() async {
    _externalPageCount++;
    if (_externalPageCount != 1) return;
    _resumeAfterExternal = _playing || _resumeWhenForeground;
    _resumeWhenForeground = false;
    try {
      if (_started) await _player.pause();
    } catch (error) {
      debugPrint('X-ONXY pause before music page: $error');
    }
    notifyListeners();
  }

  /// Musik halaman lain dihentikan sebelum BGM kembali dilanjutkan.
  Future<void> leaveMusicPage() async {
    if (_externalPageCount == 0) return;
    _externalPageCount--;
    if (_externalPageCount > 0) return;
    final resume = _resumeAfterExternal && _started;
    _resumeAfterExternal = false;
    if (!resume) {
      notifyListeners();
      return;
    }
    if (!_foreground) {
      _resumeWhenForeground = true;
      return;
    }
    try {
      await _player.resume();
    } catch (error) {
      debugPrint('X-ONXY BGM resume after music: $error');
    }
    notifyListeners();
  }

  /// Tombol X hanya tersedia setelah pengguna menjeda musik.
  Future<void> hideMiniBar() async {
    if (_playing || _externalPageCount > 0) return;
    await stop();
    _miniBarHidden = true;
    notifyListeners();
  }


  /// Halaman X-ONXY Audio Engine: volume penuh.
  Future<void> setIntroVolume() => _setSceneVolume(introVolume);

  /// Dashboard dan semua halaman berikutnya: volume 30%.
  Future<void> setBackgroundVolume() => _setSceneVolume(backgroundVolume);

  Future<void> _setSceneVolume(double level) async {
    _volume = level.clamp(0.0, 1.0).toDouble();
    try {
      await _player.setVolume(_muted ? 0.0 : _volume);
    } catch (error) {
      debugPrint('X-ONXY scene volume error: $error');
    }
  }

  Future<void> start() async {
    if (_starting || _started) return;
    _miniBarHidden = false;
    _starting = true;
    final version = _sessionVersion;
    _ready = true;
    notifyListeners();
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(_muted ? 0.0 : _volume);
      if (version != _sessionVersion) return;
      final asset = soundtrackAsset;
      _loadedAsset = asset;
      await _player.play(AssetSource(asset));
      if (version != _sessionVersion) {
        await _player.stop();
        return;
      }
      _started = true;
      if (_externalPageCount > 0) {
        await _player.pause();
      } else if (!_foreground) {
        _resumeWhenForeground = true;
        await _player.pause();
      }
    } catch (error) {
      debugPrint('X-ONXY soundtrack unavailable: $error');
      _ready = false;
      _started = false;
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  /// Dipanggil saat tema berganti: ganti trek BGM tanpa menunggu restart app.
  /// Jika musik sedang dijeda, trek baru dipakai saat pengguna memutar lagi.
  Future<void> syncThemeAsset() async {
    final target = soundtrackAsset;
    if (_loadedAsset == target) return;
    if (!_started) {
      _loadedAsset = null;
      return;
    }
    final wasPlaying = _playing;
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('X-ONXY BGM stop before theme switch: $error');
    }
    _started = false;
    _loadedAsset = null;
    if (!wasPlaying) {
      notifyListeners();
      return;
    }
    await start();
  }

  Future<void> togglePlayback() async {
    if (_starting || _externalPageCount > 0) return;
    if (!_started || !_ready) {
      await start();
      return;
    }
    try {
      if (_playing) {
        _resumeWhenForeground = false;
        await _player.pause();
      } else if (_foreground) {
        _miniBarHidden = false;
        _resumeWhenForeground = false;
        await _player.resume();
      }
    } catch (error) {
      debugPrint('X-ONXY playback error: $error');
      _ready = false;
      notifyListeners();
    }
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    try {
      await _player.setVolume(_muted ? 0.0 : _volume);
    } catch (error) {
      debugPrint('X-ONXY volume error: $error');
    }
    notifyListeners();
  }

  /// Dipanggil ketika logout / sesi berakhir.
  Future<void> stop() async {
    _loadedAsset = null;
    _sessionVersion++;
    _resumeWhenForeground = false;
    _resumeAfterExternal = false;
    _miniBarHidden = false;
    _started = false;
    _playing = false;
    _ready = true;
    _muted = false;
    _volume = introVolume;
    notifyListeners();
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('X-ONXY stop error: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      if (_resumeWhenForeground && _started && _externalPageCount == 0) {
        _resumeWhenForeground = false;
        _player.resume().catchError((Object error) {
          debugPrint('X-ONXY resume error: $error');
        });
      }
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_foreground && _started && _playing) {
        _resumeWhenForeground = state != AppLifecycleState.detached;
        _player.pause().catchError((Object error) {
          debugPrint('X-ONXY pause error: $error');
        });
      }
      _foreground = false;
      if (state == AppLifecycleState.detached) {
        _resumeWhenForeground = false;
        // Hentikan saat aplikasi ditutup. Proses OS dapat dihentikan tanpa
        // callback; dalam kondisi itu pemutaran juga berhenti bersama proses.
        stop();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppThemeController.instance.removeListener(_onThemeChanged);
    _stateSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }
}
