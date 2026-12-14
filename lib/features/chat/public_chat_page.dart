// X-ONXY • Global Chat — refreshed UI, keeps the original publicChat API.
import '../../core/config/xonxy_role_labels.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

class PublicChatPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const PublicChatPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<PublicChatPage> createState() => _PublicChatPageState();
}

class _PublicChatPageState extends State<PublicChatPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _entryController;
  late final Animation<double> _entryOpacity;

  List<Map<String, dynamic>> _messages = [];
  Map<String, dynamic>? _replyTo;
  String? _lastMessageId;
  Timer? _pollingTimer;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isPolling = false;
  bool _loadFailed = false;

  AppThemePreset get _theme => AppThemeController.current;
  bool get _dark => _theme.brightness == Brightness.dark;
  Color get _ink => _theme.text;
  Color get _softInk => _theme.muted;
  Color get _accent => _theme.primary;
  Color get _surface => _theme.card;
  Color get _line => _theme.border.withOpacity(_dark ? .42 : .24);

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _entryOpacity = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _entryController.forward();
    _loadMessages();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollNewMessages(),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  Uri _chatUri({String? lastId}) {
    final params = <String, String>{'key': widget.sessionKey};
    if (lastId != null && lastId.isNotEmpty) params['lastId'] = lastId;
    final base = Uri.parse('$baseUrl/publicChat');
    return base.replace(queryParameters: {
      ...base.queryParameters,
      ...params,
    });
  }

  String _messageId(Map<String, dynamic> message) =>
      (message['id'] ?? '').toString();

  Future<void> _loadMessages() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final response = await http.get(_chatUri()).timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
      final data = jsonDecode(response.body);
      if (data is! Map || data['valid'] != true) {
        throw Exception('Chat tidak tersedia');
      }
      final raw = data['messages'];
      final fetched = raw is List
          ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _messages = fetched;
        _lastMessageId = fetched.isEmpty ? null : _messageId(fetched.last);
        _isLoading = false;
      });
      _scrollToBottom(jump: true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _pollNewMessages() async {
    if (!mounted || _isLoading || _isPolling || _isSending) return;
    _isPolling = true;
    try {
      final response = await http.get(_chatUri(lastId: _lastMessageId)).timeout(
        const Duration(seconds: 12),
      );
      if (response.statusCode != 200 || !mounted) return;
      final data = jsonDecode(response.body);
      if (data is! Map || data['valid'] != true) return;
      final raw = data['messages'];
      if (raw is! List || raw.isEmpty) return;
      // Polling tetap berjalan walaupun room awalnya belum punya pesan.
      if (data['hasNew'] != true && _messages.isNotEmpty) return;
      final incoming = raw.whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)).toList();
      final existingIds = _messages.map(_messageId).toSet();
      final fresh = incoming.where((m) => !existingIds.contains(_messageId(m)))
          .toList();
      if (fresh.isEmpty || !mounted) return;
      setState(() {
        _messages.addAll(fresh);
        _lastMessageId = _messageId(_messages.last);
        _loadFailed = false;
      });
      _scrollToBottom();
    } catch (_) {
      // Koneksi sementara terputus: coba lagi di polling selanjutnya.
    } finally {
      _isPolling = false;
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || text.length > 500) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);
    try {
      final body = <String, dynamic>{
        'key': widget.sessionKey,
        'message': text,
        if (_replyTo != null) 'replyTo': _replyTo!['id'],
      };
      final response = await http.post(
        Uri.parse('$baseUrl/publicChat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('Server error');
      final data = jsonDecode(response.body);
      if (data is! Map || data['valid'] != true) {
        throw Exception('Pesan tidak terkirim');
      }
      if (!mounted) return;
      final messageData = data['message'];
      _messageController.clear();
      setState(() {
        _replyTo = null;
        if (messageData is Map) {
          final sent = Map<String, dynamic>.from(messageData);
          if (!_messages.any((m) => _messageId(m) == _messageId(sent))) {
            _messages.add(sent);
          }
          _lastMessageId = _messageId(_messages.last);
        }
      });
      if (messageData is! Map) {
        await _loadMessages();
      } else {
        _scrollToBottom();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pesan gagal dikirim. Periksa koneksi dan coba lagi.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFB74056),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
      // Biarkan draft dan pilihan reply tersimpan untuk dicoba kembali.
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final end = _scrollController.position.maxScrollExtent;
      if (jump) {
        _scrollController.jumpTo(end);
      } else {
        _scrollController.animateTo(
          end,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  DateTime? _timeOf(Map<String, dynamic> msg) {
    final raw = msg['timestamp']?.toString();
    return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  }

  String _timeLabel(Map<String, dynamic> msg) {
    final date = _timeOf(msg);
    return date == null ? '' : DateFormat('HH:mm').format(date);
  }

  bool _isSameDay(DateTime? a, DateTime? b) =>
      a != null && b != null &&
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    if (_isSameDay(date, now)) return 'Hari ini';
    if (_isSameDay(date, now.subtract(const Duration(days: 1)))) return 'Kemarin';
    return DateFormat('dd MMM yyyy').format(date);
  }

  String _usernameOf(Map<String, dynamic> msg) =>
      (msg['username'] ?? 'Pengguna').toString();

  bool _isOwn(Map<String, dynamic> msg) =>
      _usernameOf(msg).trim().toLowerCase() ==
      widget.username.trim().toLowerCase();

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'owner':
      case 'developer':
        return const Color(0xFFE6A441);
      case 'vip':
      case 'premium':
        return const Color(0xFF9670F2);
      case 'reseller':
      case 'merchant':
        return const Color(0xFF16A58E);
      case 'admin':
      case 'moderator':
        return const Color(0xFF4C91DF);
      default:
        return _accent;
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length > 1 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _topBar() {
    final t = _theme;
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 10, 16, 13),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(bottom: BorderSide(color: _line)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(_dark ? .15 : .035),
              blurRadius: 18, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(children: [
        Material(
          color: t.primary.withOpacity(.09),
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () => Navigator.of(context).pop(),
            child: SizedBox(
              width: 44, height: 44,
              child: Icon(Icons.arrow_back_rounded, color: _accent, size: 23),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [t.primary, Color.lerp(t.primary, t.secondary, .58)!],
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.forum_rounded, color: Colors.white, size: 23),
        ),
        const SizedBox(width: 11),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Global Chat', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: _ink, fontSize: 18,
                fontWeight: FontWeight.w800, letterSpacing: -.4)),
            const SizedBox(height: 3),
            Row(children: [
              Container(width: 6, height: 6,
                decoration: const BoxDecoration(color: Color(0xFF31BF89), shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Flexible(child: Text('Ruang komunitas X-ONXY',
                overflow: TextOverflow.ellipsis, maxLines: 1,
                style: TextStyle(color: _softInk, fontSize: 11, fontWeight: FontWeight.w500))),
            ]),
          ],
        )),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: t.primary.withOpacity(.09),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 14, color: _accent),
            const SizedBox(width: 5),
            Text('${_messages.length}',
              style: TextStyle(color: _accent, fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
        ),
      ]),
    );
  }

  Widget _dateDivider(DateTime date) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Row(children: [
      Expanded(child: Divider(color: _line, thickness: 1)),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 13),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: _surface.withOpacity(.94),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: _line),
        ),
        child: Text(_dateLabel(date), style: TextStyle(
          color: _softInk, fontSize: 10, fontWeight: FontWeight.w700)),
      ),
      Expanded(child: Divider(color: _line, thickness: 1)),
    ]),
  );

  Widget _avatar(String name, Color accent) => Container(
    height: 35, width: 35,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: accent.withOpacity(_dark ? .2 : .12),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: accent.withOpacity(.23)),
    ),
    child: Text(_initials(name), style: TextStyle(
      color: accent, fontSize: 12, fontWeight: FontWeight.w800)),
  );

  Widget _messageBubble(Map<String, dynamic> msg) {
    final own = _isOwn(msg);
    final name = _usernameOf(msg);
    final role = (msg['role'] ?? 'member').toString();
    final roleColor = _roleColor(role);
    final replyId = msg['replyTo']?.toString();
    Map<String, dynamic>? original;
    if (replyId != null && replyId.isNotEmpty) {
      for (final previous in _messages) {
        if (_messageId(previous) == replyId) {
          original = previous;
          break;
        }
      }
    }
    return Padding(
      padding: EdgeInsets.only(
        top: 5, bottom: 6,
        left: own ? 44 : 0, right: own ? 0 : 28,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: own ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!own) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: _avatar(name, roleColor),
            ),
            const SizedBox(width: 9),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () => setState(() => _replyTo = msg),
              child: Container(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 9),
                decoration: BoxDecoration(
                  gradient: own ? LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [_accent, Color.lerp(_accent, _theme.secondary, .40)!],
                  ) : null,
                  color: own ? null : _surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(19),
                    topRight: const Radius.circular(19),
                    bottomLeft: Radius.circular(own ? 19 : 5),
                    bottomRight: Radius.circular(own ? 5 : 19),
                  ),
                  border: own ? null : Border.all(color: _line),
                  boxShadow: [BoxShadow(
                    color: own ? _accent.withOpacity(.16) : Colors.black.withOpacity(_dark ? .15 : .045),
                    blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(child: Text(own ? 'Anda' : name,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12,
                          color: own ? Colors.white : _ink))),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: own ? Colors.white.withOpacity(.18) : roleColor.withOpacity(.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(xonxyRoleDisplay(role).toUpperCase(),
                          style: TextStyle(fontWeight: FontWeight.w800,
                            fontSize: 8, letterSpacing: .4,
                            color: own ? Colors.white : roleColor)),
                      ),
                    ]),
                    if (replyId != null && replyId.isNotEmpty) ...[
                      const SizedBox(height: 9),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                        decoration: BoxDecoration(
                          color: own ? Colors.white.withOpacity(.17) : _accent.withOpacity(.07),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: own ? Colors.white24 : _accent.withOpacity(.22)),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(original == null ? 'Balasan pesan' : _usernameOf(original),
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                              color: own ? Colors.white : _accent)),
                          const SizedBox(height: 2),
                          Text(original == null ? 'Pesan sebelumnya' :
                              (original['message'] ?? '').toString(),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11,
                              color: own ? Colors.white.withOpacity(.86) : _softInk)),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text((msg['message'] ?? '').toString(),
                      style: TextStyle(fontSize: 14, height: 1.42,
                        fontWeight: FontWeight.w500,
                        color: own ? Colors.white : _ink)),
                    const SizedBox(height: 5),
                    Row(mainAxisAlignment: MainAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min, children: [
                        Text(_timeLabel(msg), style: TextStyle(
                          color: own ? Colors.white.withOpacity(.78) : _softInk,
                          fontSize: 10, fontWeight: FontWeight.w600)),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyView() {
    return Center(child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          height: 78, width: 78,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              _accent.withOpacity(.13), _theme.secondary.withOpacity(.13)]),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Icon(_loadFailed ? Icons.wifi_off_rounded : Icons.mark_chat_unread_outlined,
            color: _accent, size: 35),
        ),
        const SizedBox(height: 17),
        Text(_loadFailed ? 'Chat belum terhubung' : 'Mulai percakapan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 7),
        Text(_loadFailed ? 'Tidak dapat memuat pesan saat ini.' :
            'Belum ada pesan. Jadilah yang pertama menyapa!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: _softInk, height: 1.5)),
        if (_loadFailed) ...[
          const SizedBox(height: 15),
          TextButton.icon(onPressed: _loadMessages,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba lagi')),
        ],
      ]),
    ));
  }

  Widget _replyBar() {
    final reply = _replyTo;
    if (reply == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      padding: const EdgeInsets.fromLTRB(12, 9, 7, 9),
      decoration: BoxDecoration(
        color: _accent.withOpacity(.075),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
        border: Border.all(color: _accent.withOpacity(.25)),
      ),
      child: Row(children: [
        Icon(Icons.reply_rounded, color: _accent, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Membalas ${_usernameOf(reply)}',
            style: TextStyle(color: _accent, fontSize: 11, fontWeight: FontWeight.w800)),
          Text((reply['message'] ?? '').toString(),
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: _softInk, fontSize: 11)),
        ])),
        IconButton(onPressed: () => setState(() => _replyTo = null),
          tooltip: 'Batalkan balasan',
          icon: Icon(Icons.close_rounded, color: _softInk, size: 19)),
      ]),
    );
  }

  Widget _composer() {
    // Only the composer rebuilds while typing; long chat lists stay untouched.
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _messageController,
      builder: (context, draft, _) {
        final hasDraft = draft.text.trim().isNotEmpty;
        return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
      decoration: BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _line)),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(_dark ? .14 : .035),
          blurRadius: 18, offset: const Offset(0, -5)),
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        _replyBar(),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.fromLTRB(15, 0, 12, 0),
            decoration: BoxDecoration(
              color: _dark ? _theme.surface : _theme.background.withOpacity(.77),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: _line),
            ),
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              style: TextStyle(color: _ink, fontSize: 14, height: 1.42),
              decoration: InputDecoration(
                counterText: '',
                hintText: _replyTo == null ? 'Tulis pesan...' : 'Tulis balasan...',
                hintStyle: TextStyle(color: _softInk.withOpacity(.85), fontSize: 14),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          )),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 52, height: 52,
            decoration: BoxDecoration(
              gradient: hasDraft ? LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [_accent, Color.lerp(_accent, _theme.secondary, .45)!],
              ) : null,
              color: hasDraft ? null : _line.withOpacity(.7),
              borderRadius: BorderRadius.circular(18),
              boxShadow: hasDraft ? [BoxShadow(
                color: _accent.withOpacity(.25), blurRadius: 12,
                offset: const Offset(0, 5))] : null,
            ),
            child: IconButton(
              tooltip: 'Kirim pesan',
              onPressed: hasDraft && !_isSending ? _sendMessage : null,
              icon: _isSending
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Icon(Icons.arrow_upward_rounded,
                      size: 24, color: hasDraft ? Colors.white : _softInk),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Row(children: [
            Icon(Icons.touch_app_outlined, size: 12, color: _softInk),
            const SizedBox(width: 4),
            Expanded(child: Text('Tekan lama pesan untuk membalas',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: _softInk, fontSize: 10))),
            Text('${draft.text.length}/500',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                color: _softInk)),
          ]),
        ),
      ]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _theme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: NebulaPageBody(child: SafeArea(child: Column(children: [
        _topBar(),
        Expanded(child: Stack(children: [
          Positioned.fill(child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [
                t.background,
                Color.lerp(t.background, t.primary, _dark ? .085 : .055)!,
                t.background,
              ],
              stops: const [0, .58, 1],
            )),
          )),
          Positioned(top: -68, right: -70,
            child: IgnorePointer(child: Container(
              width: 200, height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: t.primary.withOpacity(_dark ? .06 : .045)),
            ))),
          Positioned(bottom: -96, left: -100,
            child: IgnorePointer(child: Container(
              width: 230, height: 230,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: t.secondary.withOpacity(_dark ? .045 : .06)),
            ))),
          if (_isLoading)
            Center(child: CircularProgressIndicator(color: _accent, strokeWidth: 2.5))
          else if (_messages.isEmpty)
            _emptyView()
          else
            FadeTransition(opacity: _entryOpacity,
              child: ListView.builder(
                controller: _scrollController,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final current = _messages[index];
                  final date = _timeOf(current);
                  final previous = index == 0 ? null : _timeOf(_messages[index - 1]);
                  return Column(children: [
                    if (date != null && !_isSameDay(date, previous)) _dateDivider(date),
                    _messageBubble(current),
                  ]);
                },
              ),
            ),
        ])),
        _composer(),
      ]))),
    );
  }
}
