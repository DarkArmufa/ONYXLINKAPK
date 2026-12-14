import 'dart:async';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../api_config.dart';
import '../../core/theme/app_theme.dart';

/// AI Gelombang: mode bubble/floating chat dengan ikon gelombang.
/// Backend X-ONXY memegang API key 9Router.
class AiGelombangPage extends StatefulWidget {
  final String sessionKey;
  final bool popupOnly;
  final bool fullChatOnly;
  const AiGelombangPage({super.key, required this.sessionKey,
    this.popupOnly = false, this.fullChatOnly = false});

  @override
  State<AiGelombangPage> createState() => _AiGelombangPageState();
}

class _WaveTab {
  _WaveTab(this.id, this.name, this.model);
  final int id;
  String name;
  String model;
  bool loading = false;
  final List<Map<String, String>> messages = [];
}

enum _BubblePosition { leftBottom, rightBottom, leftCenter, rightCenter }
enum _PopupSize { small, medium, large }

class _AiGelombangPageState extends State<AiGelombangPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave;
  final TextEditingController _text = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_WaveTab> _tabs = [_WaveTab(1, 'Chat 1', '')];
  List<Map<String, String>> _models = [];
  int _selected = 0;
  int _nextTab = 2;
  bool _loadingModels = true;
  String? _modelsError;
  bool _chatOpen = true;
  _BubblePosition _bubblePosition = _BubblePosition.rightBottom;
  _PopupSize _popupSize = _PopupSize.large;
  double _bubbleSize = 72;

  _WaveTab get _tab => _tabs[_selected];
  Color get _gold => AppThemeController.current.secondary;
  Color get _ink => const Color(0xFF1C1713);

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();
    _loadModels();
  }

  @override
  void dispose() {
    _wave.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadModels() async {
    if (mounted) {
      setState(() {
        _loadingModels = true;
        _modelsError = null;
      });
    }
    try {
      final r = await http
          .get(
            Uri.parse(
              '$baseUrl/api/ai/models?key=${Uri.encodeQueryComponent(widget.sessionKey)}',
            ),
          )
          .timeout(const Duration(seconds: 15));
      final json = jsonDecode(r.body);
      if (r.statusCode != 200 || json['valid'] != true) {
        throw Exception(json['error'] ?? 'Gagal memuat model AI');
      }
      final models = (json['models'] as List? ?? [])
          .whereType<Map>()
          .map(
            (m) => {
              'id': (m['id'] ?? '').toString(),
              'name': (m['name'] ?? m['id'] ?? '').toString(),
            },
          )
          .where((m) => (m['id'] ?? '').isNotEmpty)
          .toList();
      final defaultModel = (json['defaultModel'] ?? '').toString();
      if (!mounted) return;
      setState(() {
        _models = models;
        _loadingModels = false;
        for (final tab in _tabs) {
          if (tab.model.isEmpty) {
            tab.model = models.any((m) => m['id'] == defaultModel)
                ? defaultModel
                : (models.isNotEmpty ? models.first['id']! : defaultModel);
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingModels = false;
        _modelsError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _newTab() {
    final model = _tabs.isNotEmpty
        ? _tab.model
        : (_models.isNotEmpty ? _models.first['id']! : '');
    setState(() {
      _tabs.add(_WaveTab(_nextTab, 'Chat $_nextTab', model));
      _selected = _tabs.length - 1;
      _nextTab++;
      _chatOpen = true;
    });
    _text.clear();
  }

  void _closeTab(int index) {
    setState(() {
      if (_tabs.length == 1) {
        _tabs[0].messages.clear();
        _tabs[0].name = 'Chat 1';
      } else {
        _tabs.removeAt(index);
        if (_selected >= _tabs.length) {
          _selected = _tabs.length - 1;
        } else if (index < _selected) {
          _selected--;
        }
      }
    });
    _text.clear();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final input = _text.text.trim();
    final tab = _tab;
    if (input.isEmpty || tab.loading) return;
    if (tab.model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Model 9Router belum tersedia. Periksa config.js dan muat ulang model.',
          ),
        ),
      );
      return;
    }
    setState(() {
      tab.messages.add({'role': 'user', 'content': input});
      if (tab.messages.where((m) => m['role'] == 'user').length == 1) {
        tab.name = input.length > 15 ? '${input.substring(0, 15)}…' : input;
      }
      tab.loading = true;
      _chatOpen = true;
    });
    _text.clear();
    _toBottom();
    try {
      final body = {
        'key': widget.sessionKey,
        'model': tab.model,
        'messages': tab.messages
            .where((m) => m['role'] == 'user' || m['role'] == 'assistant')
            .toList()
            .reversed
            .take(20)
            .toList()
            .reversed
            .toList(),
      };
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/ai/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 68));
      final json = jsonDecode(response.body);
      if (response.statusCode != 200 || json['valid'] != true) {
        throw Exception(json['error'] ?? 'Gagal mendapat jawaban AI');
      }
      if (!mounted || !_tabs.contains(tab)) return;
      setState(() {
        tab.messages
            .add({'role': 'assistant', 'content': (json['reply'] ?? '').toString()});
      });
      _toBottom();
    } catch (e) {
      if (!mounted || !_tabs.contains(tab)) return;
      setState(() {
        tab.messages
            .add({'role': 'notice', 'content': e.toString().replaceFirst('Exception: ', '')});
      });
      _toBottom();
    } finally {
      if (mounted && _tabs.contains(tab)) {
        setState(() => tab.loading = false);
      }
    }
  }

  /// Generate image directly from XONXY AI (bubble popup or full chat).
  /// The API key is never sent to the device; the X-ONXY backend proxies 9Router.
  Future<void> _openImageGenerator() async {
    final tab = _tab;
    List<Map<String, String>> models;
    String preferred = '';
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/ai/image-models?key=${Uri.encodeQueryComponent(widget.sessionKey)}'),
      ).timeout(const Duration(seconds: 19));
      final data = jsonDecode(response.body);
      if (response.statusCode != 200 || data['valid'] != true) {
        throw Exception(data['error'] ?? 'Gagal memuat model gambar');
      }
      models = (data['models'] as List? ?? []).whereType<Map>().map((item) => {
        'id': (item['id'] ?? '').toString(),
        'name': (item['name'] ?? item['id'] ?? '').toString(),
      }).where((item) => (item['id'] ?? '').isNotEmpty).toList();
      preferred = (data['defaultModel'] ?? '').toString();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
      ));
      return;
    }
    if (!mounted) return;
    if (models.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Belum ada model gambar aktif di 9Router.'),
      ));
      return;
    }

    String selectedModel = models.any((m) => m['id'] == preferred)
        ? preferred : models.first['id']!;
    String selectedSize = '1024x1024';
    bool processing = false;
    String? errorText;
    final promptController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF25201A),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, updateSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18, 18, 18, 16 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Icon(Icons.auto_awesome_rounded, color: AppThemeController.current.secondary),
                  SizedBox(width: 10),
                  Expanded(child: Text('GENERATE GAMBAR • XONXY AI',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
                ]),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: selectedModel,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF342B21),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Model Gambar 9Router',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeController.current.secondary)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeController.current.secondary, width: 2)),
                  ),
                  items: models.map((m) => DropdownMenuItem(
                    value: m['id'],
                    child: Text(m['name']!, maxLines: 1, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: processing ? null : (v) {
                    if (v != null) updateSheet(() => selectedModel = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedSize,
                  dropdownColor: const Color(0xFF342B21),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Ukuran Gambar',
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeController.current.secondary)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeController.current.secondary, width: 2)),
                  ),
                  items: const ['512x512', '1024x1024', '1024x1536', '1536x1024']
                    .map((size) => DropdownMenuItem(value: size, child: Text(size))).toList(),
                  onChanged: processing ? null : (v) {
                    if (v != null) updateSheet(() => selectedSize = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: promptController,
                  enabled: !processing,
                  maxLines: 4,
                  maxLength: 4000,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Jelaskan gambar yang ingin dibuat…',
                    hintStyle: TextStyle(color: Colors.white60),
                    enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeController.current.secondary)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeController.current.secondary, width: 2)),
                  ),
                ),
                if (errorText != null)
                  Padding(padding: const EdgeInsets.only(bottom: 8),
                    child: Text(errorText!, style: const TextStyle(color: Color(0xFFFFA6A6)))),
                const SizedBox(height: 8),
                FilledButton.icon(
                  icon: processing
                    ? const SizedBox(height: 18, width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.image_rounded),
                  label: Text(processing ? 'Sedang membuat gambar…' : 'GENERATE GAMBAR'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.black,
                    backgroundColor: AppThemeController.current.secondary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: processing ? null : () async {
                    final prompt = promptController.text.trim();
                    if (prompt.isEmpty) {
                      updateSheet(() => errorText = 'Isi prompt gambar terlebih dahulu.');
                      return;
                    }
                    updateSheet(() { processing = true; errorText = null; });
                    try {
                      final response = await http.post(
                        Uri.parse('$baseUrl/api/ai/images'),
                        headers: {'Content-Type': 'application/json'},
                        body: jsonEncode({
                          'key': widget.sessionKey,
                          'model': selectedModel,
                          'prompt': prompt,
                          'size': selectedSize,
                        }),
                      ).timeout(const Duration(seconds: 130));
                      final data = jsonDecode(response.body);
                      if (response.statusCode != 200 || data['valid'] != true) {
                        throw Exception(data['error'] ?? 'Gagal membuat gambar.');
                      }
                      final results = (data['images'] as List? ?? []).whereType<Map>().toList();
                      if (results.isEmpty) throw Exception('Gambar tidak dikembalikan model.');
                      if (mounted && _tabs.contains(tab)) {
                        setState(() {
                          tab.messages.add({'role': 'image_prompt', 'content': '🎨 $prompt'});
                          for (final image in results) {
                            final url = (image['url'] ?? '').toString();
                            final b64 = (image['b64_json'] ?? '').toString();
                            if (url.isNotEmpty) {
                              tab.messages.add({'role': 'image_url', 'content': url});
                            } else if (b64.isNotEmpty) {
                              tab.messages.add({'role': 'image_b64', 'content': b64});
                            }
                          }
                        });
                        _toBottom();
                      }
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    } catch (error) {
                      if (sheetContext.mounted) updateSheet(() =>
                        errorText = error.toString().replaceFirst('Exception: ', ''));
                    } finally {
                      if (sheetContext.mounted) updateSheet(() => processing = false);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    promptController.dispose();
  }

  Future<void> _selectModel() async {
    if (_models.isEmpty) {
      await _loadModels();
      if (_models.isEmpty) return;
    }
    final tab = _tab;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _ink,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: math.min(MediaQuery.of(ctx).size.height * 0.72, 520.0),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(17),
                child: Row(
                  children: [
                    Icon(Icons.graphic_eq_rounded, color: _gold),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'PILIH MODEL 9ROUTER',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _models.length,
                  itemBuilder: (_, i) {
                    final m = _models[i];
                    return ListTile(
                      leading: Icon(Icons.smart_toy_rounded, color: _gold),
                      title: Text(
                        m['name']!,
                        style: const TextStyle(color: Colors.white),
                        maxLines: 2,
                      ),
                      subtitle: Text(
                        m['id']!,
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      trailing: m['id'] == tab.model
                          ? Icon(Icons.check_circle, color: _gold)
                          : null,
                      onTap: () => Navigator.pop(ctx, m['id']),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted && _tabs.contains(tab)) {
      setState(() => tab.model = chosen);
    }
  }

  Alignment _bubbleAlignment() {
    switch (_bubblePosition) {
      case _BubblePosition.leftBottom:
        return Alignment.bottomLeft;
      case _BubblePosition.rightBottom:
        return Alignment.bottomRight;
      case _BubblePosition.leftCenter:
        return Alignment.centerLeft;
      case _BubblePosition.rightCenter:
        return Alignment.centerRight;
    }
  }

  String _positionLabel(_BubblePosition p) {
    switch (p) {
      case _BubblePosition.leftBottom:
        return 'Kiri bawah';
      case _BubblePosition.rightBottom:
        return 'Kanan bawah';
      case _BubblePosition.leftCenter:
        return 'Kiri tengah';
      case _BubblePosition.rightCenter:
        return 'Kanan tengah';
    }
  }

  String _popupSizeLabel(_PopupSize s) {
    switch (s) {
      case _PopupSize.small:
        return 'Kecil';
      case _PopupSize.medium:
        return 'Sedang';
      case _PopupSize.large:
        return 'Besar';
    }
  }

  double _popupHeight() {
    switch (_popupSize) {
      case _PopupSize.small:
        return 330;
      case _PopupSize.medium:
        return 420;
      case _PopupSize.large:
        return 510;
    }
  }

  double _popupWidth(double screenWidth) {
    final max = screenWidth - 28;
    switch (_popupSize) {
      case _PopupSize.small:
        return math.min(max, 295);
      case _PopupSize.medium:
        return math.min(max, 340);
      case _PopupSize.large:
        return math.min(max, 385);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemePreset>(
      valueListenable: AppThemeController.instance,
      builder: (context, theme, _) {
        final royal = theme.mode == DisplayMode.kerajaan;
        final accent = royal ? _gold : theme.primary;
        // Warna mengikuti tema aktif agar teks selalu kontras (semua tema gelap).
        final surface = theme.surface;
        final panel = theme.card;
        final textDark = theme.text;
        final bg = theme.background;
        // Teks/ikon yang diletakkan di atas warna accent.
        final onAccent = theme.brightness == Brightness.dark ? _ink : Colors.white;
        final popupWidth = _popupWidth(MediaQuery.of(context).size.width);
        final popupHeight = _popupHeight();

        // Chat layar penuh khusus menu XONXY AI, bukan halaman konfigurasi
        // icon gelembung atau dialog pop-up.
        if (widget.fullChatOnly) {
          return Scaffold(
            resizeToAvoidBottomInset: true,
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: surface,
              foregroundColor: Colors.white,
              title: const Text('XONXY AI',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              actions: [
                IconButton(
                  tooltip: 'Perbarui model',
                  icon: Icon(Icons.refresh_rounded, color: accent),
                  onPressed: _loadModels,
                ),
              ],
            ),
            body: NebulaPageBody(child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => _buildPopupChat(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  accent: accent,
                  surface: surface,
                  panel: panel,
                  textDark: textDark,
                ),
              ),
            )),
          );
        }
        if (widget.popupOnly) {
          final size = MediaQuery.of(context).size;
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
            backgroundColor: Colors.transparent,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 520, maxHeight: size.height * .82),
              child: _buildPopupChat(
                width: size.width - 32,
                height: size.height * .78,
                accent: accent,
                surface: surface,
                panel: panel,
                textDark: textDark,
              ),
            ),
          );
        }
        return Scaffold(
          backgroundColor: const Color(0xD9141A27),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: surface,
            foregroundColor: Colors.white,
            titleSpacing: 14,
            title: Row(
              children: [
                Icon(Icons.graphic_eq_rounded, color: accent),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'AI GELOMBANG',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: _loadModels,
                icon: Icon(Icons.refresh_rounded, color: accent),
              ),
            ],
          ),
          body: NebulaPageBody(child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                decoration: BoxDecoration(
                  color: surface,
                  border: Border(bottom: BorderSide(color: accent, width: 1.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode AI seperti bubble/popup mengambang.',
                      style: TextStyle(color: Colors.white.withOpacity(.9), fontSize: 12.6),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _wave,
                        builder: (context, _) => CustomPaint(
                          painter: _WavePainter(
                            phase: _wave.value * math.pi * 2,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                  children: [
                    _buildSettingCard(
                      title: 'PENGATURAN ICON GELOMBANG',
                      icon: Icons.tune_rounded,
                      accent: accent,
                      textDark: textDark,
                      panel: panel,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<_BubblePosition>(
                            value: _bubblePosition,
                            decoration: _fieldDecoration('Posisi Gelombang'),
                            items: _BubblePosition.values
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p,
                                    child: Text(_positionLabel(p)),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _bubblePosition = v);
                            },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<_PopupSize>(
                            value: _popupSize,
                            decoration: _fieldDecoration('Ukuran Popup Chat'),
                            items: _PopupSize.values
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(_popupSizeLabel(s)),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _popupSize = v);
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Ukuran Gelombang: ${_bubbleSize.round()}px',
                            style: TextStyle(
                              color: textDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Slider(
                            value: _bubbleSize,
                            min: 48,
                            max: 110,
                            divisions: 62,
                            activeColor: accent,
                            inactiveColor: accent.withOpacity(.22),
                            label: '${_bubbleSize.round()}px',
                            onChanged: (v) => setState(() => _bubbleSize = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildSettingCard(
                      title: 'PREVIEW AI GELOMBANG',
                      icon: Icons.preview_rounded,
                      accent: accent,
                      textDark: textDark,
                      panel: panel,
                      child: AspectRatio(
                        aspectRatio: .73,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: royal ? const Color(0xFF24180F) : const Color(0xFF15212F),
                            border: Border.all(color: accent.withOpacity(.55), width: 1.5),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                left: 14,
                                right: 14,
                                top: 16,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _topChip('9Router', accent, textDark),
                                    _topChip(_loadingModels ? 'Memuat model...' : (_tab.model.isEmpty ? 'Pilih model' : _tab.model), accent, textDark),
                                    _topChip('${_tabs.length} tab', accent, textDark),
                                  ],
                                ),
                              ),
                              if (_chatOpen)
                                Align(
                                  alignment: _bubbleAlignment(),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(14, 72, 14, 20),
                                    child: _buildPopupChat(
                                      width: popupWidth,
                                      height: popupHeight,
                                      accent: accent,
                                      surface: surface,
                                      panel: panel,
                                      textDark: textDark,
                                    ),
                                  ),
                                ),
                              Align(
                                alignment: _bubbleAlignment(),
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: GestureDetector(
                                    onTap: () => setState(() => _chatOpen = !_chatOpen),
                                    child: SizedBox(
                                      width: _bubbleSize,
                                      height: _bubbleSize,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: LinearGradient(
                                                colors: [accent, accent.withOpacity(.62)],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: accent.withOpacity(.35),
                                                  blurRadius: 18,
                                                  spreadRadius: 1,
                                                ),
                                              ],
                                              border: Border.all(color: Colors.white.withOpacity(.45), width: 2),
                                            ),
                                          ),
                                          AnimatedBuilder(
                                            animation: _wave,
                                            builder: (context, _) => CustomPaint(
                                              size: Size(_bubbleSize * .66, _bubbleSize * .40),
                                              painter: _MiniWavePainter(
                                                phase: _wave.value * math.pi * 2,
                                                color: royal ? const Color(0xFF24180F) : Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_modelsError != null)
                      Text(
                        _modelsError!,
                        style: const TextStyle(color: Color(0xFFFF8B8B), fontSize: 11.5),
                      ),
                  ],
                ),
              ),
            ],
          )),
        );
      },
    );
  }

  Widget _buildSettingCard({
    required String title,
    required IconData icon,
    required Color accent,
    required Color textDark,
    required Color panel,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withOpacity(.82), width: 1.4),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withOpacity(.16),
                ),
                child: Icon(icon, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Theme(
            data: Theme.of(context).copyWith(
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: AppThemeController.current.surface.withOpacity(.82),
              ),
            ),
            child: child,
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        isDense: true,
      );

  Widget _topChip(String text, Color accent, Color textDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: AppThemeController.current.surface.withOpacity(.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withOpacity(.6)),
      ),
      child: Text(
        text,
        style: TextStyle(color: textDark, fontWeight: FontWeight.w700, fontSize: 11.5),
      ),
    );
  }

  Widget _buildPopupChat({
    required double width,
    required double height,
    required Color accent,
    required Color surface,
    required Color panel,
    required Color textDark,
  }) {
    final onAccent = AppThemeController.current.brightness == Brightness.dark ? _ink : Colors.white;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withOpacity(.90), width: 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.26), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
            ),
            child: Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/images/ai_bubble_avatar.jpg',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(.24),
                      ),
                      child: const Icon(Icons.support_agent_rounded, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'XONXY AI',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Online • 9Router',
                        style: TextStyle(
                          color: Colors.white.withOpacity(.85),
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (widget.popupOnly || widget.fullChatOnly) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() => _chatOpen = false);
                    }
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: AppThemeController.current.surface.withOpacity(.95),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _tabs.length,
                    itemBuilder: (ctx, i) {
                      final selected = i == _selected;
                      return InkWell(
                        onTap: () {
                          setState(() => _selected = i);
                          _text.clear();
                          _toBottom();
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: selected ? accent.withOpacity(.22) : surface,
                            border: Border.all(
                              color: selected ? accent : Colors.white.withOpacity(.14),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 14,
                                color: selected ? textDark : textDark.withOpacity(.8),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _tabs[i].name,
                                style: TextStyle(
                                  color: selected ? Colors.white : textDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(width: 5),
                              GestureDetector(
                                onTap: () => _closeTab(i),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: selected ? Colors.white70 : textDark.withOpacity(.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                IconButton(
                  onPressed: _newTab,
                  icon: Icon(Icons.add_box_rounded, color: accent),
                  tooltip: 'Tab baru',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: OutlinedButton.icon(
              onPressed: _selectModel,
              icon: Icon(Icons.memory_rounded, size: 18, color: accent),
              label: Expanded(
                child: Text(
                  _loadingModels
                      ? 'Memuat model...'
                      : _tab.model.isEmpty
                          ? 'Pilih model AI'
                          : _tab.model,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                foregroundColor: textDark,
                backgroundColor: AppThemeController.current.surface,
                side: BorderSide(color: accent.withOpacity(.72)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: OutlinedButton.icon(
              onPressed: _tab.loading ? null : _openImageGenerator,
              icon: Icon(Icons.image_outlined, color: accent),
              label: Text('Generate Gambar AI', style: TextStyle(color: textDark, fontWeight: FontWeight.w800)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
                side: BorderSide(color: accent.withOpacity(.8)),
                backgroundColor: AppThemeController.current.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Expanded(
            child: _tab.messages.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppThemeController.current.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withOpacity(.12)),
                      ),
                      child: Text(
                        'Halo! 👋 Ada yang bisa saya bantu?\nPilih model lalu mulai percakapan.',
                        style: TextStyle(
                          color: textDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    itemCount: _tab.messages.length + (_tab.loading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= _tab.messages.length) {
                        return Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'AI sedang menjawab...',
                                style: TextStyle(color: Colors.white.withOpacity(.76)),
                              ),
                            ],
                          ),
                        );
                      }
                      final m = _tab.messages[i];
                      final user = m['role'] == 'user' || m['role'] == 'image_prompt';
                      final notice = m['role'] == 'notice';
                      return Align(
                        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: width * .82),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: notice
                                ? const Color(0xFFFFE1DF)
                                : (user ? accent : surface),
                            border: Border.all(
                              color: notice
                                  ? const Color(0xFFE97070)
                                  : (user ? accent.withOpacity(.8) : Colors.white.withOpacity(.14)),
                            ),
                          ),
                          child: m['role'] == 'image_url'
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  m['content'] ?? '',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Text('Gagal memuat hasil gambar.'),
                                ),
                              )
                            : m['role'] == 'image_b64'
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    base64Decode(m['content'] ?? ''),
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Text('Gagal menampilkan data gambar.'),
                                  ),
                                )
                              : SelectableText(
                                  m['content'] ?? '',
                                  style: TextStyle(
                                    // user bubble pakai accent bg → teks gelap; assistant pakai warna putih/bg gelap → teks putih; notice → merah tua
                                    color: notice ? const Color(0xFF8B1A1A) : (user ? onAccent : textDark),
                                    fontSize: 13.5,
                                    height: 1.42,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    enabled: !_tab.loading,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: 8000,
                    buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                    style: TextStyle(color: textDark, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Tulis pesan...',
                      hintStyle: TextStyle(color: textDark.withOpacity(.55)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      filled: true,
                      fillColor: AppThemeController.current.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: Colors.white.withOpacity(.16)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: accent, width: 1.8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _tab.loading ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: onAccent,
                    minimumSize: const Size(52, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double phase;
  final Color color;
  _WavePainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    for (var layer = 0; layer < 3; layer++) {
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 2) {
        final center = size.width / 2;
        final falloff = math.exp(-math.pow((x - center) / (center * .78), 2));
        final y = size.height / 2 +
            math.sin(x / 15 + phase + layer * 1.3) * (5 + layer * 3) * falloff;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withOpacity(.75 - layer * .22)
          ..strokeWidth = (3 - layer * .5)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.phase != phase || old.color != color;
}

class _MiniWavePainter extends CustomPainter {
  final double phase;
  final Color color;
  _MiniWavePainter({required this.phase, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 2; i++) {
      final path = Path();
      for (double x = 0; x <= size.width; x += 2) {
        final y = size.height / 2 + math.sin((x / 10) + phase + (i * 1.6)) * (4 - i);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint..color = color.withOpacity(1 - (i * .35)));
    }
  }

  @override
  bool shouldRepaint(covariant _MiniWavePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.color != color;
}
