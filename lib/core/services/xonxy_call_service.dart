import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../api_config.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_floating_bubble.dart';
import '../../features/call/call_page.dart';

/// Tahapan panggilan suara X-ONXY.
enum XonxyCallPhase { idle, dialing, incoming, connecting, active, ended }

/// Satu sesi panggilan (dikirim server lewat WebSocket).
class XonxyCallSession {
  const XonxyCallSession({
    required this.id,
    required this.from,
    required this.to,
    this.video = false,
    this.state = 'ringing',
    this.duration = 0,
  });

  final String id;
  final String from;
  final String to;
  final bool video;
  final String state;
  final int duration;

  factory XonxyCallSession.fromJson(Map<String, dynamic> json) {
    return XonxyCallSession(
      id: (json['id'] ?? '').toString(),
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
      video: json['video'] == true,
      state: (json['state'] ?? 'ringing').toString(),
      duration: (json['duration'] is num)
          ? (json['duration'] as num).toInt()
          : 0,
    );
  }
}

/// Riwayat panggilan.
class XonxyCallLog {
  const XonxyCallLog({
    required this.id,
    required this.name,
    required this.outgoing,
    required this.state,
    required this.at,
    required this.duration,
  });

  final String id;
  final String name;
  final bool outgoing;
  final String state;
  final DateTime? at;
  final int duration;

  bool get missed => !outgoing && (state == 'missed' || state == 'rejected');

  factory XonxyCallLog.fromJson(Map<String, dynamic> json, String me) {
    final from = (json['from'] ?? '').toString();
    final to = (json['to'] ?? '').toString();
    final outgoing = json['outgoing'] == true || from == me;
    return XonxyCallLog(
      id: (json['id'] ?? '').toString(),
      name: outgoing ? to : from,
      outgoing: outgoing,
      state: (json['state'] ?? '').toString(),
      at: DateTime.tryParse((json['createdAt'] ?? '').toString())?.toLocal(),
      duration: (json['duration'] is num)
          ? (json['duration'] as num).toInt()
          : 0,
    );
  }
}

/// Layanan panggilan suara (WebRTC) X-ONXY.
///
/// Alur izin sesuai permintaan: mikrofon (suara) lebih dulu, lalu notifikasi
/// agar dering panggilan masuk terdengar seperti telepon biasa.
class XonxyCallService extends ChangeNotifier {
  XonxyCallService._();

  static final XonxyCallService instance = XonxyCallService._();

  // ── Konfigurasi koneksi ────────────────────────────────────────────────
  String _key = '';
  String _username = '';
  String _androidId = 'unknown';
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _reconnect;
  Timer? _ping;
  bool _attached = false;
  bool connected = false;
  String _role = '';
  String _pendingInvite = '';
  Timer? _inviteTimer;
  bool _pageVisible = false;
  String lastPeerName = '';

  // ── Status panggilan ───────────────────────────────────────────────────
  XonxyCallPhase phase = XonxyCallPhase.idle;
  XonxyCallSession? call;
  String? lastError;
  bool muted = false;
  bool speakerOn = true;
  Duration elapsed = Duration.zero;
  bool remoteAudioActive = false;
  Timer? _tick;

  // ── WebRTC ─────────────────────────────────────────────────────────────
  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();
  bool _renderersReady = false;
  List<Map<String, dynamic>> _iceServers = const [
    {'urls': 'stun:stun.l.google.com:19302'},
  ];
  int _ringTimeout = 45;

  // ── Dering ─────────────────────────────────────────────────────────────
  final AudioPlayer _ringPlayer = AudioPlayer();
  final AudioPlayer _ringbackPlayer = AudioPlayer();

  // ── Notifikasi panggilan ───────────────────────────────────────────────
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _notifReady = false;
  static const int _incomingNotificationId = 7801;
  static const String _callChannelId = 'xonxy_calls_v1';

  bool get isBusy =>
      phase == XonxyCallPhase.dialing ||
      phase == XonxyCallPhase.incoming ||
      phase == XonxyCallPhase.connecting ||
      phase == XonxyCallPhase.active;

  bool get isCaller => call != null && call!.from == _username;

  String get peerName {
    final current = call;
    if (current == null) return '';
    return isCaller ? current.to : current.from;
  }

  String get myUsername => _username;

  String get mySessionKey => _key;

  String get myRole => _role;

  // ══════════════════════════════════════════════════════════════════════
  // IZIN: suara dulu, lalu notifikasi
  // ══════════════════════════════════════════════════════════════════════

  /// Meminta izin mikrofon (voice). Mengembalikan `true` bila diizinkan.
  Future<bool> ensureMicrophonePermission() async {
    try {
      var status = await Permission.microphone.status;
      if (!status.isGranted) {
        status = await Permission.microphone.request();
      }
      if (status.isGranted) return true;
      lastError = status.isPermanentlyDenied
          ? 'Izin mikrofon diblokir permanen. Buka Pengaturan → Izin → Mikrofon.'
          : 'Izin mikrofon ditolak. Panggilan butuh akses suara.';
      notifyListeners();
      return false;
    } catch (error) {
      lastError = 'Gagal meminta izin mikrofon: $error';
      notifyListeners();
      return false;
    }
  }

  /// Meminta izin notifikasi (wajib agar dering panggilan masuk terdengar).
  Future<bool> ensureNotificationPermission() async {
    await _initNotifications();
    try {
      var status = await Permission.notification.status;
      if (!status.isGranted) {
        status = await Permission.notification.request();
      }
      if (status.isGranted) {
        lastError = null;
        notifyListeners();
        return true;
      }
      lastError = status.isPermanentlyDenied
          ? 'Izin notifikasi diblokir permanen. Buka Pengaturan → Notifikasi → X-ONXY.'
          : 'Izin notifikasi ditolak. Dering panggilan tidak akan muncul.';
      notifyListeners();
      return false;
    } catch (error) {
      lastError = 'Gagal meminta izin notifikasi: $error';
      notifyListeners();
      return false;
    }
  }

  /// Urutan izin wajib sebelum menelepon: mikrofon → notifikasi.
  Future<bool> ensureCallPermissions() async {
    if (!await ensureMicrophonePermission()) return false;
    if (!await ensureNotificationPermission()) return false;
    return true;
  }

  Future<void> _initNotifications() async {
    if (_notifReady) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _notifications.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) {
          if (response.actionId == 'decline') {
            rejectCall();
            return;
          }
          if (response.actionId == 'accept') {
            acceptCall();
            _openCallPage();
            return;
          }
          if (response.payload == 'incoming_call') _openCallPage();
        },
      );
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          _callChannelId,
          'Panggilan X-ONXY',
          description: 'Dering panggilan suara masuk',
          importance: Importance.max,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('call_ringtone'),
          enableVibration: true,
          vibrationPattern: Int64List.fromList(<int>[0, 800, 600, 800]),
        ),
      );
      _notifReady = true;
    } catch (error) {
      debugPrint('X-ONXY call notification tidak tersedia: $error');
      _notifReady = false;
    }
  }

  Future<void> _showIncomingNotification(String from) async {
    if (!_notifReady) return;
    try {
      await _notifications.show(
        _incomingNotificationId,
        'Panggilan masuk • X-ONXY',
        '$from sedang memanggil kamu. Ketuk untuk menerima.',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _callChannelId,
            'Panggilan X-ONXY',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.call,
            fullScreenIntent: true,
            ongoing: true,
            autoCancel: false,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('call_ringtone'),
            enableVibration: true,
            vibrationPattern: Int64List.fromList(<int>[0, 800, 600, 800]),
            visibility: NotificationVisibility.public,
            actions: const <AndroidNotificationAction>[
              AndroidNotificationAction(
                'accept',
                'TERIMA',
                showsUserInterface: true,
              ),
              AndroidNotificationAction(
                'decline',
                'TOLAK',
                showsUserInterface: false,
                cancelNotification: true,
              ),
            ],
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
        payload: 'incoming_call',
      );
    } catch (error) {
      debugPrint('Gagal menampilkan notifikasi panggilan: $error');
    }
  }

  Future<void> _cancelIncomingNotification() async {
    if (!_notifReady) return;
    try {
      await _notifications.cancel(_incomingNotificationId);
    } catch (_) {}
  }

  // ══════════════════════════════════════════════════════════════════════
  // KONEKSI SIGNALING
  // ══════════════════════════════════════════════════════════════════════

  String get _wsUrl {
    final base = apiBaseUrl.trim();
    if (base.startsWith('https://')) return 'wss://${base.substring(8)}';
    if (base.startsWith('http://')) return 'ws://${base.substring(7)}';
    return base;
  }

  Future<void> attach({
    required String sessionKey,
    required String username,
    String? androidId,
    String? role,
  }) async {
    if (sessionKey.trim().isEmpty || username.trim().isEmpty) return;
    _key = sessionKey.trim();
    _username = username.trim();
    if (role != null && role.isNotEmpty) _role = role;
    if (androidId != null && androidId.isNotEmpty) _androidId = androidId;
    _attached = true;
    await _initRenderers();
    _connect();
  }

  Future<void> _initRenderers() async {
    if (_renderersReady) return;
    try {
      await localRenderer.initialize();
      await remoteRenderer.initialize();
      _renderersReady = true;
    } catch (error) {
      debugPrint('Renderer panggilan tidak tersedia: $error');
    }
  }

  void _connect() {
    if (!_attached) return;
    _reconnect?.cancel();
    try {
      _sub?.cancel();
      _channel?.sink.close();
    } catch (_) {}
    try {
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      _sub = _channel!.stream.listen(
        _onMessage,
        onError: (Object error) {
          connected = false;
          notifyListeners();
          _scheduleReconnect();
        },
        onDone: () {
          connected = false;
          notifyListeners();
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
      _channel!.sink.add(jsonEncode({'type': 'call:hello', 'key': _key}));
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 10), (_) {
        try {
          _channel?.sink.add(jsonEncode({'type': 'call:ping'}));
        } catch (_) {}
      });
    } catch (error) {
      debugPrint('Koneksi panggilan gagal: $error');
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (!_attached) return;
    _reconnect?.cancel();
    _reconnect = Timer(const Duration(seconds: 5), _connect);
  }

  void detach() {
    _attached = false;
    _reconnect?.cancel();
    _ping?.cancel();
    _sub?.cancel();
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    connected = false;
    notifyListeners();
  }

  void _send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (error) {
      debugPrint('Gagal kirim signaling: $error');
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // PESAN MASUK
  // ══════════════════════════════════════════════════════════════════════

  Future<void> _onMessage(dynamic raw) async {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw as String) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final type = (data['type'] ?? '').toString();
    if (!type.startsWith('call:')) return;

    switch (type) {
      case 'call:ready':
        connected = true;
        final servers = data['iceServers'];
        if (servers is List && servers.isNotEmpty) {
          _iceServers = servers
              .whereType<Map>()
              .map((entry) => entry.map((k, v) => MapEntry(k.toString(), v)))
              .toList();
        }
        final timeout = data['ringTimeoutSeconds'];
        if (timeout is num) _ringTimeout = timeout.toInt();
        notifyListeners();
        // Undangan yang tertunda (dikirim saat WS belum siap) dikirim sekarang.
        if (_pendingInvite.isNotEmpty) {
          final target = _pendingInvite;
          _pendingInvite = '';
          _send({'type': 'call:invite', 'to': target});
        }
        break;

      case 'call:incoming':
        final incoming = data['call'];
        if (incoming is! Map) return;
        if (isBusy) {
          _send({
            'type': 'call:reject',
            'callId': incoming['id'],
            'reason': 'busy',
          });
          return;
        }
        call = XonxyCallSession.fromJson(incoming.cast<String, dynamic>());
        phase = XonxyCallPhase.incoming;
        lastError = null;
        await _startRingtone();
        await _showIncomingNotification(call!.from);
        _openCallPage();
        notifyListeners();
        break;

      case 'call:ringing':
        final ringing = data['call'];
        if (ringing is Map) {
          call = XonxyCallSession.fromJson(ringing.cast<String, dynamic>());
          phase = XonxyCallPhase.dialing;
          _pendingInvite = '';
          _inviteTimer?.cancel();
          await _startRingback();
          notifyListeners();
        }
        break;

      case 'call:accepted':
        final accepted = data['call'];
        if (accepted is Map) {
          call = XonxyCallSession.fromJson(accepted.cast<String, dynamic>());
        }
        await _stopRingtones();
        await _cancelIncomingNotification();
        phase = XonxyCallPhase.connecting;
        notifyListeners();
        if (isCaller) {
          await _createPeer();
          await _sendOffer();
        }
        break;

      case 'call:sdp':
        final sdp = data['sdp'];
        if (sdp is! Map) return;
        await _handleRemoteSdp(sdp.cast<String, dynamic>());
        break;

      case 'call:ice':
        final candidate = data['candidate'];
        if (candidate is! Map) return;
        try {
          await _pc?.addCandidate(
            RTCIceCandidate(
              candidate['candidate']?.toString(),
              candidate['sdpMid']?.toString(),
              (candidate['sdpMLineIndex'] is num)
                  ? (candidate['sdpMLineIndex'] as num).toInt()
                  : null,
            ),
          );
        } catch (error) {
          debugPrint('Kandidat ICE gagal: $error');
        }
        break;

      case 'call:rejected':
        lastError = 'Panggilan ditolak';
        await _finishCall('Panggilan ditolak');
        break;

      case 'call:cancelled':
        lastError = 'Panggilan dibatalkan';
        await _finishCall('Panggilan dibatalkan');
        break;

      case 'call:ended':
        final reason = (data['reason'] ?? '').toString();
        await _finishCall(
          reason == 'disconnected'
              ? 'Koneksi terputus'
              : (reason == 'timeout'
                    ? 'Tidak ada jawaban'
                    : 'Panggilan berakhir'),
        );
        break;

      case 'call:busy':
        lastError = 'Sedang dalam panggilan lain';
        await _finishCall('Sedang dalam panggilan lain');
        break;

      case 'call:busy_incoming':
        lastError = '${data['from'] ?? 'Seseorang'} sedang mencoba menelepon';
        notifyListeners();
        break;

      case 'call:unavailable':
        final reason = (data['reason'] ?? '').toString();
        lastError = reason == 'offline'
            ? 'Pengguna sedang offline'
            : 'Pengguna tidak ditemukan';
        await _finishCall(lastError!);
        break;

      case 'call:error':
        lastError = (data['message'] ?? 'Terjadi kesalahan panggilan')
            .toString();
        await _finishCall(lastError!);
        break;

      case 'call:active':
        final active = data['call'];
        if (active is Map && !isBusy) {
          call = XonxyCallSession.fromJson(active.cast<String, dynamic>());
          phase = XonxyCallPhase.active;
          notifyListeners();
        }
        break;

      default:
        break;
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // AKSI PENGGUNA
  // ══════════════════════════════════════════════════════════════════════

  Future<bool> startCall(String target) async {
    try {
      return await _startCallInner(target);
    } catch (error) {
      lastError = 'Panggilan gagal dimulai: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> _startCallInner(String target) async {
    final name = target.trim();
    if (name.isEmpty) {
      lastError = 'Nama pengguna kosong';
      notifyListeners();
      return false;
    }
    if (isBusy) {
      lastError = 'Masih ada panggilan berjalan';
      notifyListeners();
      return false;
    }
    if (!await ensureCallPermissions()) return false;
    lastError = null;
    lastPeerName = name;
    call = XonxyCallSession(id: 'pending', from: _username, to: name);
    phase = XonxyCallPhase.dialing;
    notifyListeners();
    // Layar panggilan selalu dibuka lebih dulu supaya pengguna tidak melihat
    // "tidak terjadi apa-apa" walau server belum tersambung.
    _openCallPage();
    if (connected) {
      _send({'type': 'call:invite', 'to': name});
    } else {
      _pendingInvite = name;
      _connect();
    }
    // Bila server tidak menjawab, tampilkan pesan di layar panggilan
    // (bukan crash / diam saja).
    _inviteTimer?.cancel();
    _inviteTimer = Timer(const Duration(seconds: 15), () {
      if (phase == XonxyCallPhase.dialing && (call?.id ?? '') == 'pending') {
        _finishCall(
          connected
              ? 'Penelepon tidak merespons. Coba lagi.'
              : 'Server panggilan tidak terjangkau. Periksa internet lalu coba lagi.',
        );
      }
    });
    return true;
  }

  Future<void> acceptCall() async {
    final current = call;
    if (current == null) return;
    if (!await ensureCallPermissions()) {
      await rejectCall();
      return;
    }
    await _stopRingtones();
    await _cancelIncomingNotification();
    phase = XonxyCallPhase.connecting;
    notifyListeners();
    await _createPeer();
    _send({'type': 'call:accept', 'callId': current.id});
  }

  Future<void> rejectCall() async {
    final current = call;
    await _stopRingtones();
    await _cancelIncomingNotification();
    if (current != null) {
      _send({
        'type': 'call:reject',
        'callId': current.id,
        'reason': 'declined',
      });
    }
    await _finishCall(null);
  }

  Future<void> hangup() async {
    _pendingInvite = '';
    _inviteTimer?.cancel();
    final current = call;
    if (current != null) {
      _send({
        'type': phase == XonxyCallPhase.dialing ? 'call:cancel' : 'call:end',
        'callId': current.id,
      });
    }
    await _finishCall(null);
  }

  Future<void> toggleMute() async {
    muted = !muted;
    try {
      for (final track
          in _localStream?.getAudioTracks() ?? <MediaStreamTrack>[]) {
        track.enabled = !muted;
      }
    } catch (error) {
      debugPrint('Gagal ubah mikrofon: $error');
    }
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    speakerOn = !speakerOn;
    try {
      await Helper.setSpeakerphoneOn(speakerOn);
    } catch (error) {
      debugPrint('Gagal ubah speaker: $error');
    }
    notifyListeners();
  }

  void dismissError() {
    lastError = null;
    notifyListeners();
  }

  // ══════════════════════════════════════════════════════════════════════
  // WEBRTC
  // ══════════════════════════════════════════════════════════════════════

  Future<void> _createPeer() async {
    if (_pc != null) return;
    await _initRenderers();
    final config = <String, dynamic>{
      'iceServers': _iceServers,
      'sdpSemantics': 'unified-plan',
      'bundlePolicy': 'max-bundle',
      'rtcpMuxPolicy': 'require',
    };
    final pc = await createPeerConnection(config);
    _pc = pc;

    pc.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      _send({
        'type': 'call:ice',
        'callId': call?.id,
        'candidate': {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      });
    };

    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
        remoteAudioActive = true;
        if (phase == XonxyCallPhase.connecting) {
          phase = XonxyCallPhase.active;
          _startTimer();
        }
        notifyListeners();
      }
    };

    pc.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        if (phase == XonxyCallPhase.connecting ||
            phase == XonxyCallPhase.active) {
          phase = XonxyCallPhase.active;
          _startTimer();
          notifyListeners();
        }
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        _finishCall('Koneksi panggilan gagal');
      }
    };

    try {
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
      localRenderer.srcObject = _localStream;
      for (final track in _localStream!.getTracks()) {
        await pc.addTrack(track, _localStream!);
      }
      try {
        await Helper.setSpeakerphoneOn(speakerOn);
      } catch (_) {}
    } catch (error) {
      lastError = 'Mikrofon tidak bisa dibuka: $error';
      notifyListeners();
      await _finishCall(lastError);
    }
  }

  Future<void> _sendOffer() async {
    final pc = _pc;
    if (pc == null) return;
    try {
      final offer = await pc.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': false,
      });
      await pc.setLocalDescription(offer);
      _send({
        'type': 'call:sdp',
        'callId': call?.id,
        'sdp': {'type': offer.type, 'sdp': offer.sdp},
      });
    } catch (error) {
      lastError = 'Gagal memulai panggilan: $error';
      notifyListeners();
    }
  }

  Future<void> _handleRemoteSdp(Map<String, dynamic> sdp) async {
    final type = (sdp['type'] ?? '').toString();
    final body = (sdp['sdp'] ?? '').toString();
    if (body.isEmpty) return;
    final pc =
        _pc ??
        await () async {
          await _createPeer();
          return _pc;
        }();
    if (pc == null) return;
    try {
      await pc.setRemoteDescription(RTCSessionDescription(body, type));
      if (type == 'offer') {
        final answer = await pc.createAnswer({
          'offerToReceiveAudio': true,
          'offerToReceiveVideo': false,
        });
        await pc.setLocalDescription(answer);
        _send({
          'type': 'call:sdp',
          'callId': call?.id,
          'sdp': {'type': answer.type, 'sdp': answer.sdp},
        });
      }
    } catch (error) {
      debugPrint('Gagal proses SDP: $error');
    }
  }

  Future<void> _finishCall(String? message) async {
    _inviteTimer?.cancel();
    _pendingInvite = '';
    final wasBusy = phase != XonxyCallPhase.idle;
    final name = peerName;
    if (name.isNotEmpty) lastPeerName = name;
    await _stopRingtones();
    await _cancelIncomingNotification();
    _tick?.cancel();
    _tick = null;
    elapsed = Duration.zero;
    remoteAudioActive = false;
    try {
      for (final track in _localStream?.getTracks() ?? <MediaStreamTrack>[]) {
        await track.stop();
      }
    } catch (_) {}
    try {
      await _localStream?.dispose();
    } catch (_) {}
    _localStream = null;
    try {
      localRenderer.srcObject = null;
      remoteRenderer.srcObject = null;
    } catch (_) {}
    try {
      await _pc?.close();
    } catch (_) {}
    _pc = null;
    call = null;
    // Layar panggilan tetap tampil (fase ended) agar pengguna melihat alasan
    // gagal/berakhir dan tetap punya tombol untuk menutup.
    phase = wasBusy ? XonxyCallPhase.ended : XonxyCallPhase.idle;
    muted = false;
    if (message != null) lastError = message;
    notifyListeners();
  }

  void _startTimer() {
    _tick?.cancel();
    elapsed = Duration.zero;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsed += const Duration(seconds: 1);
      notifyListeners();
    });
  }

  // ══════════════════════════════════════════════════════════════════════
  // DERING
  // ══════════════════════════════════════════════════════════════════════

  Future<void> _startRingtone() async {
    try {
      await _ringPlayer.stop();
      await _ringPlayer.setReleaseMode(ReleaseMode.loop);
      await _ringPlayer.play(AssetSource('sounds/ringtone.mp3'), volume: 1.0);
    } catch (error) {
      debugPrint('Dering masuk gagal: $error');
    }
  }

  Future<void> _startRingback() async {
    try {
      await _ringbackPlayer.stop();
      await _ringbackPlayer.setReleaseMode(ReleaseMode.loop);
      await _ringbackPlayer.play(
        AssetSource('sounds/ringback.mp3'),
        volume: 0.7,
      );
    } catch (error) {
      debugPrint('Nada panggil gagal: $error');
    }
  }

  Future<void> _stopRingtones() async {
    try {
      await _ringPlayer.stop();
    } catch (_) {}
    try {
      await _ringbackPlayer.stop();
    } catch (_) {}
  }

  // ══════════════════════════════════════════════════════════════════════
  // NAVIGASI & RIWAYAT
  // ══════════════════════════════════════════════════════════════════════

  void _openCallPage() {
    if (_pageVisible) return;
    final navigator = xonxyFloatingNavigatorKey.currentState;
    if (navigator == null) {
      // Navigator belum siap: coba lagi setelah frame berikutnya.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageVisible) return;
        final retry = xonxyFloatingNavigatorKey.currentState;
        if (retry == null) return;
        _pushCallPage(retry);
      });
      return;
    }
    _pushCallPage(navigator);
  }

  void _pushCallPage(NavigatorState navigator) {
    if (_pageVisible) return;
    _pageVisible = true;
    navigator
        .push(
          MaterialPageRoute(
            builder: (_) => const XonxyCallPage(),
            fullscreenDialog: true,
          ),
        )
        .whenComplete(() {
          _pageVisible = false;
          if (phase == XonxyCallPhase.ended) {
            phase = XonxyCallPhase.idle;
            lastError = null;
            notifyListeners();
          }
        });
  }

  /// Menutup layar panggilan (dipakai tombol Tutup).
  void closeCallSheet() {
    phase = XonxyCallPhase.idle;
    lastError = null;
    notifyListeners();
  }

  /// Aksi "Ingatkan" pada dering masuk: tolak panggilan lalu munculkan
  /// pengingat nyata (notifikasi + getar) setelah 60 detik.
  Future<void> remindLater() async {
    final name = peerName.isEmpty ? lastPeerName : peerName;
    await rejectCall();
    if (name.isEmpty) return;
    lastPeerName = name;
    await _initNotifications();
    Timer(const Duration(seconds: 60), () async {
      try {
        await _notifications.show(
          7802,
          'Pengingat panggilan',
          'Kamu belum membalas panggilan dari $name.',
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'xonxy_calls_v1',
              'Panggilan X-ONXY',
              importance: Importance.high,
              priority: Priority.high,
              enableVibration: true,
            ),
          ),
        );
      } catch (error) {
        debugPrint('Pengingat panggilan gagal: $error');
      }
    });
  }

  /// Aksi "Pesan" pada dering masuk: tolak panggilan, lalu buka chat pribadi.
  Future<void> declineAndMessage() async {
    await rejectCall();
  }

  /// Daftar pengguna yang bisa dipanggil sekarang.
  Future<List<String>> fetchOnlineUsers() async {
    try {
      final uri = Uri.parse(
        '$apiBaseUrl/api/call/online',
      ).replace(queryParameters: {'key': _key});
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const [];
      final body = jsonDecode(response.body);
      final users = (body is Map) ? body['users'] : null;
      if (users is! List) return const [];
      return users.map((e) => e.toString()).toList();
    } catch (error) {
      debugPrint('Gagal ambil user online: $error');
      return const [];
    }
  }

  /// Riwayat panggilan dari server.
  Future<List<XonxyCallLog>> fetchHistory({int limit = 50}) async {
    try {
      final uri = Uri.parse(
        '$apiBaseUrl/api/call/history',
      ).replace(queryParameters: {'key': _key, 'limit': '$limit'});
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const [];
      final body = jsonDecode(response.body);
      final calls = (body is Map) ? body['calls'] : null;
      if (calls is! List) return const [];
      return calls
          .whereType<Map>()
          .map(
            (entry) =>
                XonxyCallLog.fromJson(entry.cast<String, dynamic>(), _username),
          )
          .toList();
    } catch (error) {
      debugPrint('Gagal ambil riwayat panggilan: $error');
      return const [];
    }
  }

  /// Warna aksen mengikuti tema aktif.
  Color get accent => AppThemeController.current.primary;

  @override
  void dispose() {
    _ringPlayer.dispose();
    _ringbackPlayer.dispose();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}
