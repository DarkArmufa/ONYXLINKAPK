import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import '../../api_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/xonxy_notification_service.dart';
import '../../core/services/xonxy_call_service.dart';
import '../call/call_center_page.dart';
import '../call/call_page.dart';

// Keep the chosen theme's panels and accent, but compute readable text for
// each individual surface rather than using a global black/white constant.
class _ChatPalette {
  final AppThemePreset theme;
  _ChatPalette(this.theme);
  Color solid(Color c) => c.withAlpha(255);
  Color get bg => solid(theme.background);
  Color get surface => solid(theme.surface);
  Color get card => solid(theme.card);
  Color get accent => solid(theme.primary);
  Color ink(Color bg) {
    final l = bg.computeLuminance();
    return (l + .05) / .05 >= 1.05 / (l + .05) ? Colors.black : Colors.white;
  }
  Color get line => Color.lerp(ink(surface), surface, .65)!;
}

Uri _endpoint(String path, [Map<String, String>? query]) =>
    Uri.parse('$baseUrl/api/chat/$path').replace(queryParameters: query);
Map<String, String> _headers(String key) => {'x-xonxy-key': key};
Map<String, dynamic> _decode(http.Response response) {
  dynamic data;
  try { data = jsonDecode(response.body); } catch (_) { throw Exception('Respons server tidak valid (HTTP ${response.statusCode}).'); }
  if (data is! Map || response.statusCode != 200 || data['valid'] != true) {
    throw Exception(data is Map ? (data['message'] ?? 'Permintaan gagal.').toString() : 'Permintaan gagal.');
  }
  return Map<String, dynamic>.from(data);
}
String _error(Object e) => e.toString().replaceFirst('Exception: ', '');

class PrivateChatUsersPage extends StatefulWidget {
  final String username, sessionKey, role;
  const PrivateChatUsersPage({super.key, required this.username, required this.sessionKey, required this.role});
  @override
  State<PrivateChatUsersPage> createState() => _PrivateChatUsersPageState();
}
class _PrivateChatUsersPageState extends State<PrivateChatUsersPage> {
  List<String> _users = [];
  Map<String, dynamic> _unread = {};
  String _query = '';
  String? _failure;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    // Sambungkan signaling panggilan supaya dering masuk langsung tampil.
    XonxyCallService.instance.attach(
      sessionKey: widget.sessionKey,
      username: widget.username,
      role: widget.role,
    );
    _load();
  }
  Future<void> _load() async {
    if (_loading || !mounted) return;
    setState(() { _loading = true; _failure = null; });
    try {
      final data = _decode(await http.get(_endpoint('users'), headers: _headers(widget.sessionKey)).timeout(const Duration(seconds: 12)));
      final users = (data['users'] as List).whereType<String>().where((u) => u.trim().isNotEmpty && u.toLowerCase() != widget.username.toLowerCase()).toSet().toList();
      Map<String,dynamic> unread = {};
      try {
        final counts = _decode(await http.get(_endpoint('unread'), headers: _headers(widget.sessionKey)).timeout(const Duration(seconds: 8)));
        if (counts['unreadByUser'] is Map) unread = Map<String,dynamic>.from(counts['unreadByUser']);
      } catch (_) { /* user list remains usable */ }
      if (!mounted) return;
      setState(() { _users = users; _unread = unread; });
    } catch (e) { if (mounted) setState(() => _failure = _error(e)); }
    finally { if (mounted) setState(() => _loading = false); }
  }
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppThemePreset>(
    valueListenable: AppThemeController.instance,
    builder: (context, theme, _) {
      final p = _ChatPalette(theme);
      final list = _users.where((u) => u.toLowerCase().contains(_query)).toList();
      return Scaffold(backgroundColor: p.bg,
        appBar: AppBar(backgroundColor: p.surface, foregroundColor: p.ink(p.surface), titleTextStyle: TextStyle(color: p.ink(p.surface), fontSize: 20, fontWeight: FontWeight.bold), title: const Text('Chat Private'), actions: [
          IconButton(
            tooltip: 'Panggilan',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const XonxyCallCenterPage())),
            icon: Icon(Icons.call_rounded, color: p.ink(p.surface)),
          ),
          IconButton(tooltip: 'Muat ulang', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ]),
        body: SafeArea(top: false, child: Column(children: [
          Padding(padding: const EdgeInsets.all(14), child: TextField(
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            style: TextStyle(color: p.ink(p.surface)), cursorColor: p.ink(p.surface),
            decoration: InputDecoration(filled: true, fillColor: p.surface, hintText: 'Cari username...', hintStyle: TextStyle(color: p.ink(p.surface)), prefixIcon: Icon(Icons.search, color: p.ink(p.surface)), border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: p.line))),
          )),
          if (_loading) LinearProgressIndicator(color: p.accent),
          if (_failure != null) Padding(padding: const EdgeInsets.all(12), child: Text(_failure!, style: TextStyle(color: p.ink(p.bg)))),
          Expanded(child: list.isEmpty ? Center(child: Text(_loading ? 'Memuat user...' : _failure != null ? 'Ketuk muat ulang untuk mencoba lagi.' : 'Tidak ada user ditemukan.', style: TextStyle(color: p.ink(p.bg)))) : RefreshIndicator(onRefresh: _load, child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), itemCount: list.length,
            itemBuilder: (context, i) {
              final user = list[i]; final count = _unread[user] ?? 0;
              return Card(color: p.card, margin: const EdgeInsets.only(bottom: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: p.line)), child: ListTile(
                leading: CircleAvatar(backgroundColor: p.accent, foregroundColor: p.ink(p.accent), child: Text(user[0].toUpperCase())),
                title: Text(user, style: TextStyle(color: p.ink(p.card), fontWeight: FontWeight.bold)),
                subtitle: Text('Buka percakapan pribadi', style: TextStyle(color: p.ink(p.card))),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Telepon $user', onPressed: () async {
                    final ok = await XonxyCallService.instance.startCall(user);
                    if (!ok && mounted) {
                      final message = XonxyCallService.instance.lastError;
                      if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                    }
                  }, icon: Icon(Icons.call_rounded, color: p.accent)),
                  if (count != 0) CircleAvatar(radius: 14, backgroundColor: p.accent, foregroundColor: p.ink(p.accent), child: Text('$count', style: const TextStyle(fontSize: 10))) else Icon(Icons.chevron_right, color: p.ink(p.card)),
                ]),
                onTap: () async { await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatUserPage(username: widget.username, sessionKey: widget.sessionKey, role: widget.role, targetUser: user))); if (mounted) _load(); },
              ));
            },
          ))),
          Padding(padding: const EdgeInsets.all(10), child: Text('${list.length} user tersedia', style: TextStyle(color: p.ink(p.bg)))),
        ])),
      );
    },
  );
}

class ChatUserPage extends StatefulWidget {
  final String username, sessionKey, role, targetUser;
  const ChatUserPage({super.key, required this.username, required this.sessionKey, required this.role, required this.targetUser});
  @override
  State<ChatUserPage> createState() => _ChatUserPageState();
}
class _ChatUserPageState extends State<ChatUserPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  List<Map<String,dynamic>> _messages = [];
  Timer? _timer;
  bool _loading = true, _polling = false, _sending = false;
  int _revision = 0;
  String? _failure;
  @override
  void initState() {
    super.initState();
    XonxyNotificationService.instance.openPrivateChat = widget.targetUser;
    XonxyCallService.instance.attach(
      sessionKey: widget.sessionKey,
      username: widget.username,
      role: widget.role,
    );
    _load();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }
  @override
  void dispose() {
    _timer?.cancel(); _controller.dispose(); _scroll.dispose();
    if (XonxyNotificationService.instance.openPrivateChat == widget.targetUser) XonxyNotificationService.instance.openPrivateChat = null;
    super.dispose();
  }
  Future<void> _load() async {
    if (!mounted || _polling || _sending) return;
    _polling = true; final revision = _revision;
    try {
      final data = _decode(await http.get(_endpoint('private', {'username':widget.username,'target':widget.targetUser}), headers: _headers(widget.sessionKey)).timeout(const Duration(seconds: 12)));
      final fetched = (data['messages'] as List).whereType<Map>().map((m) => Map<String,dynamic>.from(m)).toList();
      if (!mounted || revision != _revision) return;
      final follow = !_scroll.hasClients || _scroll.position.extentAfter < 120;
      final changed = _messages.length != fetched.length || (_messages.isNotEmpty && fetched.isNotEmpty && _messages.last['id'] != fetched.last['id']);
      setState(() { _messages = fetched; _failure = null; _loading = false; });
      if (changed && follow) _bottom();
    } catch(e) { if(mounted && revision == _revision) setState(() { _failure = _error(e); _loading = false; }); }
    finally { _polling = false; }
  }
  void _bottom() => WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && _scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut); });
  void _toast(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }
  Future<void> _call() async {
    // Izin mikrofon lalu notifikasi diminta di dalam startCall.
    final ok = await XonxyCallService.instance.startCall(widget.targetUser);
    if (!ok && mounted) {
      final message = XonxyCallService.instance.lastError;
      if (message != null) _toast(message);
    }
  }
  Future<void> _send({XFile? photo}) async {
    if (!mounted || _sending) return;
    final text = _controller.text.trim();
    if (text.isEmpty && photo == null) return;
    setState(() { _sending = true; _revision++; });
    try {
      String image = '';
      if (photo != null) {
        final mime = lookupMimeType(photo.path) ?? 'image/jpeg';
        final request = http.MultipartRequest('POST', _endpoint('upload-image'));
        request.headers.addAll(_headers(widget.sessionKey));
        request.files.add(await http.MultipartFile.fromPath('image', photo.path, contentType: MediaType.parse(mime)));
        final streamed = await request.send().timeout(const Duration(seconds: 30));
        image = _decode(await http.Response.fromStream(streamed).timeout(const Duration(seconds: 15)))['url'].toString();
      }
      final result = _decode(await http.post(_endpoint('private'), headers: {..._headers(widget.sessionKey),'Content-Type':'application/json'}, body: jsonEncode({'username':widget.username,'target':widget.targetUser,'message':text,'image':image})).timeout(const Duration(seconds: 18)));
      if (!mounted) return;
      final msg = Map<String,dynamic>.from(result['message'] as Map);
      setState(() { if (!_messages.any((m) => m['id'] == msg['id'])) _messages.add(msg); if (_controller.text.trim() == text) _controller.clear(); _failure = null; });
      _bottom();
    } catch (e) { _toast('Gagal mengirim: ${_error(e)}'); }
    finally { if(mounted) { setState(() => _sending = false); _load(); } }
  }
  Future<void> _photo() async {
    try { final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 75, maxWidth: 1800); if (file != null && mounted) await _send(photo: file); } catch (e) { _toast('Gagal memilih foto: ${_error(e)}'); }
  }
  Widget _image(String raw, Color fg) {
    // Never send credentials to a legacy/external image host.
    if (!raw.startsWith('/api/chat/media/')) return Text('Foto lama tidak tersedia', style: TextStyle(color: fg));
    return ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(Uri.parse(baseUrl).resolve(raw).toString(), headers: _headers(widget.sessionKey), width: 220, fit: BoxFit.contain, errorBuilder: (_, __, ___) => Text('Foto gagal dimuat', style: TextStyle(color: fg))));
  }
  Widget _bubble(Map<String,dynamic> m, _ChatPalette p) {
    final mine = m['from'] == widget.username;
    final bg = mine ? p.accent : p.card;
    final fg = p.ink(bg);
    final text = (m['message'] ?? '').toString(), image = (m['image'] ?? '').toString();
    final time = DateTime.tryParse((m['timestamp'] ?? m['time'] ?? '').toString())?.toLocal();
    final stamp = time == null ? '' : '${time.hour.toString().padLeft(2,'0')}:${time.minute.toString().padLeft(2,'0')}';
    return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78), margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(17), border: Border.all(color: p.line)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if(image.isNotEmpty) _image(image,fg),
        if(text.isNotEmpty) SelectableText(text, style: TextStyle(color: fg, fontSize: 15)),
        const SizedBox(height: 5), Row(mainAxisSize: MainAxisSize.min, children: [Text(stamp, style: TextStyle(color: fg, fontSize: 11)), if(mine) ...[const SizedBox(width: 5), Icon(m['read']==true ? Icons.done_all : Icons.done, size: 15, color: fg)]])
      ]),
    ));
  }
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppThemePreset>(valueListenable: AppThemeController.instance, builder: (context,theme,_) {
    final p = _ChatPalette(theme);
    return Scaffold(backgroundColor: p.bg, appBar: AppBar(backgroundColor: p.surface, foregroundColor: p.ink(p.surface), titleTextStyle: TextStyle(color: p.ink(p.surface), fontSize: 20, fontWeight: FontWeight.bold), title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.targetUser, maxLines: 1, overflow: TextOverflow.ellipsis), Text('Chat pribadi', style: TextStyle(fontSize: 12, color: p.ink(p.surface)))]), actions: [
        IconButton(
          tooltip: 'Telepon ${widget.targetUser}',
          onPressed: _call,
          icon: Icon(Icons.call_rounded, color: p.ink(p.surface)),
        ),
        IconButton(tooltip:'Muat ulang', onPressed: _sending ? null : _load, icon: const Icon(Icons.refresh)),
      ]),
      body: SafeArea(top: false, child: Column(children: [
        if (_failure != null) Container(color: p.surface, padding: const EdgeInsets.all(12), width: double.infinity, child: Text(_failure!, style: TextStyle(color: p.ink(p.surface)))),
        Expanded(child: _loading ? Center(child: CircularProgressIndicator(color: p.accent)) : _messages.isEmpty ? Center(child: Text(_failure == null ? 'Belum ada pesan. Mulai percakapan!' : 'Tidak dapat memuat percakapan.', style: TextStyle(color: p.ink(p.bg)))) : ListView.builder(controller: _scroll, padding: const EdgeInsets.all(14), itemCount: _messages.length, itemBuilder: (_,i) => _bubble(_messages[i],p))),
        Material(color: p.surface, child: Padding(padding: const EdgeInsets.all(10), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton(tooltip:'Kirim foto', onPressed: _sending ? null : _photo, icon: Icon(Icons.image_outlined, color: p.ink(p.surface))),
          Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 5, maxLength: 4000, style: TextStyle(color: p.ink(p.card)), cursorColor: p.ink(p.card), decoration: InputDecoration(counterText:'', hintText:'Tulis pesan...', hintStyle: TextStyle(color:p.ink(p.card)), filled:true, fillColor:p.card, border:OutlineInputBorder(borderRadius:BorderRadius.circular(18), borderSide:BorderSide(color:p.line))))),
          const SizedBox(width: 8), Material(color:p.accent, shape:const CircleBorder(), child: IconButton(tooltip:'Kirim pesan', onPressed: _sending ? null : () => _send(), icon: _sending ? SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2,color:p.ink(p.accent))) : Icon(Icons.send_rounded,color:p.ink(p.accent))))
        ])))
      ])),
    );
  });
}
