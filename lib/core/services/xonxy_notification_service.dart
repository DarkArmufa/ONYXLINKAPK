import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api_config.dart';

/// Local Android/iOS notification bridge. Uses the existing X-ONXY API while
/// the application is in the foreground. Background/killed delivery requires
/// an authenticated FCM/APNs server implementation; polling cannot do that.
class XonxyNotificationService with WidgetsBindingObserver {
  XonxyNotificationService._();
  static final XonxyNotificationService instance = XonxyNotificationService._();

  static const String _channelUpdates = 'xonxy_updates_v1';
  static const String _channelAnnouncements = 'xonxy_announcements_v1';
  static const String _channelPrivate = 'xonxy_private_chat_v1';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<int> changes = ValueNotifier<int>(0);
  final ValueNotifier<String?> tappedPayload = ValueNotifier<String?>(null);

  bool _initialized = false;
  bool _pluginReady = false;
  bool enabled = false;
  bool updates = true;
  bool announcements = true;
  bool privateChat = true;
  bool permissionGranted = false;
  String _username = '';
  String _key = '';
  String? openPrivateChat;
  Timer? _timer;
  bool _polling = false;
  bool _active = true;
  bool _baselineNotifications = false;
  DateTime _usersRefreshed = DateTime.fromMillisecondsSinceEpoch(0);
  List<String> _users = [];
  int _userOffset = 0;
  final Set<String> _seen = <String>{};
  final Map<String, String> _latestChatMessage = <String, String>{};
  int _localId = 5000;

  void _notify() => changes.value++;
  String get _settingsId => 'xonxy_notify_${_username.toLowerCase()}';
  String get _seenId => 'xonxy_seen_${_username.toLowerCase()}';
  bool get running =>
      enabled && permissionGranted && _key.isNotEmpty && _active;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    try {
      _pluginReady = await _plugin.initialize(
            const InitializationSettings(
              android: AndroidInitializationSettings('@mipmap/ic_launcher'),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
            onDidReceiveNotificationResponse: (response) {
              tappedPayload.value = response.payload;
            },
          ) ??
          false;
    } catch (e) {
      debugPrint('X-ONXY notification plugin unavailable: $e');
      _pluginReady = false;
    }
    await _checkPermission();
  }

  Future<void> _checkPermission() async {
    try {
      permissionGranted = (await Permission.notification.status).isGranted;
    } catch (_) {
      permissionGranted = false;
    }
    _notify();
  }

  Future<void> attachSession(
      {required String username, required String sessionKey}) async {
    if (username.trim().isEmpty || sessionKey.trim().isEmpty) return;
    await initialize();
    final changed = _username != username || _key != sessionKey;
    var hasSavedSettings = false;
    if (changed) {
      _timer?.cancel();
      _timer = null;
      _username = username.trim();
      _key = sessionKey.trim();
      _seen.clear();
      _users.clear();
      _latestChatMessage.clear();
      _usersRefreshed = DateTime.fromMillisecondsSinceEpoch(0);
      _userOffset = 0;
      _baselineNotifications = false;
      final prefs = await SharedPreferences.getInstance();
      final state = prefs.getString(_settingsId);
      hasSavedSettings = state != null;
      if (state != null) {
        try {
          final map = jsonDecode(state) as Map<String, dynamic>;
          enabled = map['enabled'] == true;
          updates = map['updates'] != false;
          announcements = map['announcements'] != false;
          privateChat = map['privateChat'] != false;
        } catch (_) {
          enabled = false;
        }
      } else {
        // Default aman: kategori Chat Private tersedia, tetapi pengiriman
        // baru aktif setelah izin notifikasi Android diberikan.
        enabled = false;
        privateChat = true;
      }
      _seen.addAll(prefs.getStringList(_seenId) ?? <String>[]);
    }
    await _checkPermission();
    // Pengguna baru langsung diminta mengaktifkan izin notifikasi. Ini
    // diperlukan agar notifikasi umum dan Chat Private tidak diam-diam mati.
    // Preferensi pengguna yang sudah tersimpan tetap dihormati.
    if (changed && (!hasSavedSettings || (enabled && !permissionGranted))) {
      await setEnabled(true);
    }
    _schedule();
    _notify();
  }

  Future<bool> setEnabled(bool value) async {
    if (value) {
      await initialize();
      try {
        permissionGranted = (await Permission.notification.request()).isGranted;
      } catch (_) {
        permissionGranted = false;
      }
      if (!permissionGranted || !_pluginReady) {
        enabled = false;
        _notify();
        return false;
      }
    }
    enabled = value;
    await _saveSettings();
    _schedule();
    _notify();
    return true;
  }

  Future<void> updateCategories(
      {bool? update, bool? announcement, bool? chat}) async {
    if (update != null) updates = update;
    if (announcement != null) announcements = announcement;
    if (chat != null) privateChat = chat;
    await _saveSettings();
    _notify();
  }

  Future<void> _saveSettings() async {
    if (_username.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _settingsId,
        jsonEncode({
          'enabled': enabled,
          'updates': updates,
          'announcements': announcements,
          'privateChat': privateChat,
        }));
  }

  Future<void> detachSession() async {
    _timer?.cancel();
    _timer = null;
    _username = '';
    _key = '';
    openPrivateChat = null;
    _users.clear();
    _seen.clear();
    _latestChatMessage.clear();
    enabled = false;
    _notify();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) {
      _schedule();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (!running || !_pluginReady) return;
    unawaited(_poll());
    _timer =
        Timer.periodic(const Duration(seconds: 25), (_) => unawaited(_poll()));
  }

  Future<void> _poll() async {
    if (_polling || !running || !_pluginReady) return;
    _polling = true;
    try {
      await _pollAnnouncements();
      if (privateChat && running) await _pollPrivateChats();
    } finally {
      _polling = false;
    }
  }

  Future<void> _pollAnnouncements() async {
    try {
      final uri = Uri.parse('$baseUrl/api/notifications/list')
          .replace(queryParameters: {'key': _key});
      final res = await http.get(uri).timeout(const Duration(seconds: 9));
      if (res.statusCode != 200 || !running) return;
      final body = jsonDecode(res.body);
      if (body is! Map ||
          body['valid'] != true ||
          body['notifications'] is! List) return;
      final items = (body['notifications'] as List).whereType<Map>().toList();
      if (!_baselineNotifications && !_seen.any((v) => v.startsWith('n:'))) {
        for (final item in items) {
          _seen.add('n:${item['id']}');
        }
        _baselineNotifications = true;
        await _saveSeen();
        return;
      }
      _baselineNotifications = true;
      var delivered = 0;
      for (final item in items.reversed) {
        if (!running || delivered >= 5) break;
        final id = (item['id'] ?? '').toString();
        if (id.isEmpty) continue;
        final marker = 'n:$id';
        if (_seen.contains(marker)) continue;
        _seen.add(marker);
        final category = (item['category'] ?? 'info').toString().toLowerCase();
        final isUpdate =
            category.contains('update') || category.contains('versi');
        if ((isUpdate && !updates) || (!isUpdate && !announcements)) continue;
        if (item['isRead'] == true) continue;
        final title = (item['title'] ?? 'Pengumuman X-ONXY').toString();
        final message = (item['message'] ?? '').toString();
        await _show(
          isUpdate ? _channelUpdates : _channelAnnouncements,
          title,
          message,
          payload: isUpdate ? 'update' : 'announcement',
        );
        delivered++;
      }
      await _saveSeen();
    } catch (e) {
      debugPrint('X-ONXY notification poll: $e');
    }
  }

  Future<void> _pollPrivateChats() async {
    try {
      if (_usersRefreshed.millisecondsSinceEpoch == 0 ||
          DateTime.now().difference(_usersRefreshed).inMinutes >= 3) {
        final uri = Uri.parse('$baseUrl/api/chat/users')
            .replace(queryParameters: {'key': _key});
        final res = await http.get(uri).timeout(const Duration(seconds: 9));
        if (res.statusCode != 200 || !running) return;
        final data = jsonDecode(res.body);
        if (data is! Map || data['valid'] != true || data['users'] is! List)
          return;
        final name = _username.toLowerCase();
        _users = (data['users'] as List)
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty && e.toLowerCase() != name)
            .toSet()
            .take(30)
            .toList();
        _usersRefreshed = DateTime.now();
        _userOffset = 0;
      }
      if (_users.isEmpty) return;
      final count = _users.length < 4 ? _users.length : 4;
      for (var i = 0; i < count; i++) {
        if (!running) break;
        final peer = _users[_userOffset % _users.length];
        _userOffset++;
        await _pollConversation(peer);
      }
    } catch (e) {
      debugPrint('X-ONXY private chat notification poll: $e');
    }
  }

  Future<void> _pollConversation(String peer) async {
    try {
      final uri =
          Uri.parse('$baseUrl/api/chat/private').replace(queryParameters: {
        'key': _key,
        'username': _username,
        'target': peer,
        'markRead': 'false',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 7));
      if (res.statusCode != 200 || !running) return;
      final data = jsonDecode(res.body);
      if (data is! Map || data['valid'] != true || data['messages'] is! List)
        return;
      final messages = (data['messages'] as List)
          .whereType<Map>()
          .where((m) =>
              (m['from'] ?? '').toString().toLowerCase() == peer.toLowerCase())
          .toList();
      final prefix = 'c:${peer.toLowerCase()}:';
      if (messages.isEmpty) return;
      final ids = messages.map((m) {
        final id = (m['id'] ?? '').toString();
        if (id.isNotEmpty) return '$prefix$id';
        // Fallback for servers without stable IDs.
        return '$prefix${m['timestamp']}|${m['message']}|${m['image']}';
      }).toList();
      if (!_latestChatMessage.containsKey(peer)) {
        _latestChatMessage[peer] = ids.last;
        // A first-time contact creates a baseline so old history is not
        // delivered as a flood. Previously monitored contacts are kept in
        // shared preferences and can still alert after app relaunch.
        if (!_seen.any((v) => v.startsWith(prefix))) {
          for (final id in ids) _seen.add(id);
          await _saveSeen();
          return;
        }
      }
      var shown = false;
      for (var i = 0; i < ids.length; i++) {
        if (!running) break;
        final id = ids[i];
        if (_seen.contains(id)) continue;
        _seen.add(id);
        if (shown || openPrivateChat?.toLowerCase() == peer.toLowerCase())
          continue;
        final msg = messages[i];
        final content = (msg['message'] ?? '').toString().trim();
        final isImage =
            (msg['type'] ?? '').toString().toLowerCase() == 'image' ||
                ((msg['image'] ?? '').toString().isNotEmpty && content.isEmpty);
        await _show(
            _channelPrivate,
            'Pesan dari $peer',
            isImage
                ? 'Mengirim sebuah gambar'
                : (content.isEmpty ? 'Pesan baru' : content),
            payload: 'chat:$peer');
        shown = true; // one alert per conversation per cycle
      }
      _latestChatMessage[peer] = ids.last;
      await _saveSeen();
    } catch (e) {
      debugPrint('X-ONXY private chat poll ($peer): $e');
    }
  }

  Future<void> _saveSeen() async {
    if (_username.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final values = _seen.toList();
      if (values.length > 700) {
        _seen.removeAll(values.take(values.length - 700));
      }
      await prefs.setStringList(_seenId, _seen.toList());
    } catch (_) {}
  }

  Future<void> _show(String channel, String title, String message,
      {String? payload}) async {
    if (!running || !_pluginReady) return;
    final channelName = channel == _channelPrivate
        ? 'Chat Pribadi'
        : (channel == _channelUpdates ? 'Update X-ONXY' : 'Pengumuman X-ONXY');
    try {
      _localId++;
      await _plugin.show(
        _localId,
        title,
        message,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel,
            channelName,
            channelDescription: 'Notifikasi $channelName',
            importance: Importance.high,
            priority: Priority.high,
            visibility: channel == _channelPrivate
                ? NotificationVisibility.private
                : NotificationVisibility.public,
          ),
          iOS: const DarwinNotificationDetails(
              presentAlert: true, presentSound: true),
        ),
        payload: payload,
      );
    } catch (e) {
      debugPrint('X-ONXY local notification failed: $e');
    }
  }

  Future<void> test() => _show(_channelAnnouncements, 'X-ONXY Notifikasi Aktif',
      'Notifikasi berhasil diaktifkan. Update, pengumuman, dan chat akan muncul saat aplikasi aktif.');
}
