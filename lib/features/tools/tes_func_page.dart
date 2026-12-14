import 'dart:convert';
import '../../core/widgets/theme_backdrop.dart';
import '../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import '../../main.dart';
import 'dart:async';
import '../../api_config.dart';
import '../../core/theme/comic_theme.dart';
import '../sender/bug_sender.dart';

class TesFuncPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const TesFuncPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<TesFuncPage> createState() => _TesFuncPageState();
}

class _TesFuncPageState extends State<TesFuncPage> {
  final TextEditingController _funcController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();
  final TextEditingController _delayController = TextEditingController(text: "1000");
  final TextEditingController _loopsController = TextEditingController(text: "1");

  bool _isSending = false;
  bool _isLoadingFile = false;
  String? _selectedFileName;
  String? _fileContent;
  List<Map<String, dynamic>> _history = [];

  // ─── SENDER PRIVATE ONLY ─────────────────────────────────────────────
  // Tes Func hanya menggunakan sender PRIVATE milik user sendiri.
  final String _senderType = 'private';
  int _privateSenderOnline = 0;
  int _privateSenderTotal = 0;
  bool _loadingSender = false;

  // ─── COMIC THEME COLORS ──────────────────────────────────────────────
  final Color _primaryColor = kComicRed;
  final Color _accentColor = kComicBlue;
  final Color _backgroundColor = kComicCream2;
  final Color _cardColor = kComicCream;
  final Color _textColor = kComicBlack;
  final Color _textMuted = const Color(0xFF3A3A3A);
  final Color _textDim = AppThemeController.current.muted;
  final Color _warningColor = kComicOrange;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _fetchPrivateSender();
  }

  Future<void> _fetchPrivateSender() async {
    if (!mounted || _loadingSender) return;
    setState(() => _loadingSender = true);
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/mySender?key=${Uri.encodeQueryComponent(widget.sessionKey)}'),
        headers: const {'Accept': 'application/json', 'Cache-Control': 'no-cache'},
      ).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['valid'] == true) {
          final dynamic connections = data['connections'];
          dynamic privateData;
          if (connections is Map) {
            privateData = connections['private'];
          } else if (connections is List) {
            privateData = connections;
          } else {
            privateData = data['senderList'] ?? data['data'];
          }
          final List<Map<String, dynamic>> senders = privateData is List
              ? privateData.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : <Map<String, dynamic>>[];
          final online = senders.where((s) {
            final status = (s['status'] ?? s['connectionStatus'] ?? '').toString().toLowerCase();
            return status == 'online' || status == 'connected' || s['isActive'] == true;
          }).length;
          if (mounted) setState(() { _privateSenderOnline = online; _privateSenderTotal = senders.length; });
        }
      }
    } catch (_) {}
    finally { if (mounted) setState(() => _loadingSender = false); }
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getString('tes_func_history');
    if (historyJson != null) {
      final List<dynamic> historyList = jsonDecode(historyJson);
      setState(() {
        _history = historyList.cast<Map<String, dynamic>>();
      });
    }
  }

  Future<void> _saveToHistory(Map<String, dynamic> data) async {
    _history.insert(0, {
      ...data,
      'timestamp': DateTime.now().toIso8601String(),
    });

    if (_history.length > 10) {
      _history = _history.sublist(0, 10);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tes_func_history', jsonEncode(_history));
  }

  Future<void> _pickJsFile() async {
    try {
      setState(() {
        _isLoadingFile = true;
      });

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['js'],
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final path = file.path;

        if (path != null) {
          final fileData = File(path);
          final content = await fileData.readAsString();

          setState(() {
            _selectedFileName = file.name;
            _fileContent = content;
            _funcController.text = content;
          });

          _showSuccessDialog('File Loaded', 'Berhasil memuat file: ${file.name}');
        }
      }
    } on PlatformException catch (e) {
      _showErrorDialog('Error', 'Gagal memuat file: ${e.message}');
    } catch (e) {
      _showErrorDialog('Error', 'Terjadi kesalahan: $e');
    } finally {
      setState(() {
        _isLoadingFile = false;
      });
    }
  }

  String? _formatPhoneNumber(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');

    if (cleaned.startsWith('08')) {
      return '62${cleaned.substring(1)}';
    } else if (cleaned.startsWith('0')) {
      return '62${cleaned.substring(1)}';
    } else if (cleaned.startsWith('62')) {
      return cleaned;
    } else if (cleaned.startsWith('+62')) {
      return cleaned.substring(1);
    }

    return cleaned.isNotEmpty ? cleaned : null;
  }

  Future<bool> _hasSender() async {
    // Tes Func: HANYA sender private milik user sendiri.
    // API /mySender returns: { valid, connections: {private:[...], global:[]}, senderList:[...], total }
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/mySender?key=${widget.sessionKey}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          if (data['total'] != null && (data['total'] as int) > 0) return true;
          if (data['senderList'] != null && (data['senderList'] as List).isNotEmpty) return true;
          final conns = data['connections'];
          if (conns is Map && conns['private'] != null && (conns['private'] as List).isNotEmpty) return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> _sendFunction() async {
    final target = _formatPhoneNumber(_targetController.text.trim());
    final func = _funcController.text.trim();
    final delay = int.tryParse(_delayController.text.trim()) ?? 1000;
    final loops = int.tryParse(_loopsController.text.trim()) ?? 1;

    if (target == null || target.isEmpty) {
      _showErrorDialog('Target Required', 'Masukkan nomor target yang valid');
      return;
    }

    if (func.isEmpty) {
      _showErrorDialog('Function Required', 'Masukkan function atau pilih file .js');
      return;
    }

    final hasSender = await _hasSender();
    if (!hasSender) {
      _showProfessionalDialog(
        "Sender Required",
        _senderType == 'private'
            ? "Kamu belum punya sender private aktif. Tambahkan sender terlebih dahulu."
            : "Sender global tidak tersedia atau role kamu tidak mendukung sender global.",
        Icons.wifi_find_rounded,
        kComicOrange,
        buttonLabel: _senderType == 'private' ? 'TAMBAH SENDER' : 'OK',
        onPressed: _senderType == 'private'
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BugSenderPage(
                      sessionKey: widget.sessionKey,
                      username: widget.username,
                      role: widget.role,
                    ),
                  ),
                );
              }
            : null,
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      await _saveToHistory({
        'target': target,
        'function': func.substring(0, min(100, func.length)) +
            (func.length > 100 ? '...' : ''),
        'delay': delay,
        'loops': loops,
        'fileName': _selectedFileName,
      });

      print('=' * 50);
      print('Sending function to: $target');
      print('Function length: ${func.length} chars');
      print('First 200 chars: ${func.substring(0, min(200, func.length))}');
      print('Delay: $delay, Loops: $loops');
      print('Session key: ${widget.sessionKey}');
      print('Username: ${widget.username}');
      print('Role: ${widget.role}');
      print('=' * 50);

      final response = await http
          .post(
            Uri.parse('$baseUrl/test-function'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${widget.sessionKey}',
            },
            body: jsonEncode({
              'key': widget.sessionKey,
              'username': widget.username,
              'target': target,
              'function': func,
              'delay': delay,
              'loops': loops,
              'role': widget.role,
              'senderType': _senderType,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            }),
          )
          .timeout(const Duration(seconds: 30));

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          _showSuccessDialog(
            'Success',
            'Function berhasil dikirim!\n'
            'Role: ${data['role']}\n'
            'Targets: ${data['targets'] ?? target}\n'
            'Loops: ${data['loops'] ?? loops}\n'
            'Delay: ${data['delay'] ?? delay}ms'
          );
          _targetController.clear();
        } else {
          String errorMsg = data['message'] ?? 'Gagal mengirim function';
          if (data['cooldown'] == true) {
            errorMsg += '\nCooldown: ${data['wait']} detik';
          }
          _showErrorDialog('Failed', errorMsg);
        }
      } else {
        _showErrorDialog('Server Error', 'Status code: ${response.statusCode}\nBody: ${response.body}');
      }
    } on http.ClientException catch (e) {
      _showErrorDialog('Connection Error', 'Tidak dapat terhubung ke server: $e');
    } on TimeoutException catch (_) {
      _showErrorDialog('Timeout', 'Koneksi timeout setelah 30 detik');
    } catch (e) {
      _showErrorDialog('Error', 'Terjadi kesalahan: $e');
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  void _showProfessionalDialog(
    String title,
    String message,
    IconData icon,
    Color color, {
    String buttonLabel = 'OK',
    VoidCallback? onPressed,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: kComicCream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusXl),
            side: BorderSide(color: kComicBlack, width: kBorderThick),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: comicCircle(bg: color, borderWidth: kBorderThin, shadowOffset: 2),
                child: Icon(icon, color: AppThemeController.current.card, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Astral',
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
            ),
          ),
          actions: [
            Container(
              decoration: comicBox(bg: color, borderWidth: 2.5, shadowOffset: 3, radius: kRadiusMd),
              child: TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  if (onPressed != null) onPressed();
                },
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontFamily: 'Astral',
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => _buildDialog(
        title,
        message,
        Icons.check_circle,
        kComicGreen,
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => _buildDialog(
        title,
        message,
        Icons.error,
        kComicRed,
      ),
    );
  }

  Widget _buildDialog(String title, String message, IconData icon, Color color) {
    return Dialog(
      backgroundColor: kComicCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusXl),
        side: BorderSide(color: kComicBlack, width: kBorderHeavy),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: comicCircle(
                bg: color,
                borderWidth: kBorderThick,
                shadowOffset: kShadowMd,
              ),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                height: 1.5,
                fontFamily: 'Astral',
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: comicBox(
                  bg: color,
                  borderWidth: kBorderHeavy,
                  shadowOffset: kShadowMd,
                  radius: kRadiusLg,
                ),
                child: const Center(
                  child: Text(
                    'OK',
                    style: TextStyle(
                      fontFamily: 'Astral',
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _clearFields() {
    _funcController.clear();
    _targetController.clear();
    _delayController.text = "1000";
    _loopsController.text = "1";
    setState(() {
      _selectedFileName = null;
      _fileContent = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: kComicCream,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'TES FUNC',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 22,
            fontFamily: 'Astral',
            shadows: [
              Shadow(color: kComicRed, blurRadius: 0, offset: Offset(2, 2)),
            ],
          ),
        ),
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: comicBox(
              bg: kComicRed,
              borderWidth: kBorderMd,
              shadowOffset: kShadowSm,
              radius: kRadiusMd,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
          ),
        ),
        actions: [
          GestureDetector(
            onTap: _showHistoryDialog,
            child: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(8),
              decoration: comicBox(
                bg: kComicBlue,
                borderWidth: kBorderMd,
                shadowOffset: kShadowSm,
                radius: kRadiusMd,
              ),
              child: const Icon(Icons.history, color: Colors.white, size: 20),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3, color: kComicBlack),
        ),
      ),
      body: Stack(children: [
        if (AppThemeHelper.isNebulaTheme)
          const Positioned.fill(child:ThemeBackdrop())
        else if (AppThemeHelper.isComicPopTheme)
          const Positioned.fill(child:ThemeBackdrop()),
        SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ─────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: comicBox(
                bg: kComicRed,
                borderWidth: kBorderThick,
                shadowOffset: kShadowLg,
                radius: kRadiusLg,
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: comicCircle(
                      bg: Colors.white,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                    ),
                    child: Icon(Icons.code, color: kComicRed, size: 28),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Test Function',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Kirim function custom dengan delay & loops',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Astral',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            _buildInputField(
              label: 'Nomor Target',
              hint: '62xxx (contoh: 6281234567890)',
              controller: _targetController,
              icon: Icons.phone,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
              ],
            ),

            const SizedBox(height: 20),

            // ─── Function Input ─────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Function / Message',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                      ),
                    ),
                    const Spacer(),
                    if (_selectedFileName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: comicBox(
                          bg: kComicBlue,
                          borderWidth: kBorderThin,
                          shadowOffset: 2,
                          radius: kRadiusSm,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.insert_drive_file, size: 14, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(
                              _selectedFileName!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: comicBox(
                    bg: kComicCream,
                    borderWidth: kBorderThick,
                    shadowOffset: kShadowMd,
                    radius: kRadiusMd,
                  ),
                  child: TextField(
                    controller: _funcController,
                    maxLines: 8,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Astral',
                    ),
                    decoration: InputDecoration(
                      hintText: 'Paste function atau message di sini...',
                      hintStyle: TextStyle(
                        color: AppThemeController.current.muted,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _isLoadingFile ? null : _pickJsFile,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: comicBox(
                            bg: kComicBlue,
                            borderWidth: kBorderMd,
                            shadowOffset: kShadowSm,
                            radius: kRadiusMd,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _isLoadingFile
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.upload_file, size: 18, color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                _isLoadingFile ? 'Loading...' : 'Pilih File .js',
                                style: const TextStyle(
                                  fontFamily: 'Astral',
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        _funcController.clear();
                        setState(() {
                          _selectedFileName = null;
                          _fileContent = null;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                        decoration: comicBox(
                          bg: kComicRed,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                          radius: kRadiusMd,
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.clear, size: 18, color: Colors.white),
                            SizedBox(width: 6),
                            Text(
                              'Clear',
                              style: TextStyle(
                                fontFamily: 'Astral',
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ─── Sender Type Selector ───────────────────
            _buildSenderTypeSelector(),

            const SizedBox(height: 20),

            // ─── Delay & Loops ──────────────────────────
            Row(
              children: [
                Expanded(
                  child: _buildNumberInput(
                    label: 'Delay (ms)',
                    hint: '1000',
                    controller: _delayController,
                    icon: Icons.timer,
                    color: kComicOrange,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildNumberInput(
                    label: 'Jumlah Loops',
                    hint: '1',
                    controller: _loopsController,
                    icon: Icons.repeat,
                    color: kComicPurple,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 40),

            // ─── Action Buttons ─────────────────────────
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _isSending ? null : _sendFunction,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: comicBox(
                        bg: _isSending ? kComicCream2 : kComicRed,
                        borderWidth: kBorderHeavy,
                        shadowOffset: _isSending ? 0 : kShadowLg,
                        radius: kRadiusLg,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _isSending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 20, color: Colors.white),
                          const SizedBox(width: 10),
                          Text(
                            _isSending ? 'SENDING...' : 'KIRIM FUNCTION',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              letterSpacing: 0.5,
                              fontFamily: 'Astral',
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: _clearFields,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: comicBox(
                      bg: kComicYellow,
                      borderWidth: kBorderHeavy,
                      shadowOffset: kShadowMd,
                      radius: kRadiusMd,
                    ),
                    child: const Icon(Icons.refresh, size: 26, color: Colors.white),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // ─── Info Panel ─────────────────────────────
            Container(
              padding: const EdgeInsets.all(18),
              decoration: comicBox(
                bg: kComicCream,
                borderWidth: kBorderThick,
                shadowOffset: kShadowMd,
                radius: kRadiusLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: comicCircle(bg: kComicBlue, borderWidth: 2, shadowOffset: 2),
                        child: const Icon(Icons.info_outline, color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Informasi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '• Gunakan format nomor internasional (62xxx)\n'
                    '• File .js akan dibaca sebagai plain text\n'
                    '• Delay dalam milidetik (ms)\n'
                    '• Loops menentukan jumlah pengiriman\n'
                    '• Function akan dikirim sebagai payload',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      height: 1.6,
                      fontFamily: 'Astral',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 50),
          ],
        ),
      ),
      ]),
    );
  }

  // ─── Sender Private Info Card ────────────────────
  Widget _buildSenderTypeSelector() {
    final isOnline = _privateSenderOnline > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sender',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 13,
            fontFamily: 'Astral',
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: comicBox(
            bg: isOnline ? kComicBlue : kComicCream2,
            borderWidth: kBorderHeavy,
            shadowOffset: isOnline ? kShadowMd : kShadowSm,
            radius: kRadiusMd,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: comicCircle(
                  bg: Colors.white.withOpacity(0.18),
                  borderWidth: 1.5,
                  shadowOffset: 0,
                ),
                child: Icon(
                  Icons.lock_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PRIVATE SENDER',
                      style: TextStyle(
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _loadingSender
                          ? 'Mengecek sender...'
                          : _privateSenderTotal == 0
                              ? 'Belum ada sender terdaftar'
                              : '$_privateSenderOnline online · $_privateSenderTotal terdaftar',
                      style: TextStyle(
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.80),
                      ),
                    ),
                  ],
                ),
              ),
              // Status dot + refresh
              GestureDetector(
                onTap: _fetchPrivateSender,
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _loadingSender
                            ? Colors.orange
                            : isOnline
                                ? kComicGreen
                                : Colors.red,
                        boxShadow: isOnline
                            ? [BoxShadow(color: kComicGreen.withOpacity(.5), blurRadius: 6)]
                            : [],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.refresh_rounded, color: Colors.white70, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '• Tes Func hanya menggunakan sender private milik kamu',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            fontFamily: 'Astral',
          ),
        ),
      ],
    );
  }

  // ─── Input Field ─────────────────────────────────
  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontFamily: 'Astral',
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: comicBox(
            bg: kComicCream,
            borderWidth: kBorderThick,
            shadowOffset: kShadowMd,
            radius: kRadiusMd,
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType ?? TextInputType.text,
            inputFormatters: inputFormatters,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: AppThemeController.current.muted,
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
              prefixIcon: Icon(icon, color: kComicRed),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Number Input ────────────────────────────────
  Widget _buildNumberInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontFamily: 'Astral',
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: comicBox(
            bg: color,
            borderWidth: kBorderThick,
            shadowOffset: kShadowMd,
            radius: kRadiusMd,
          ),
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'Astral',
            ),
            cursorColor: Colors.white,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w900,
                fontFamily: 'Astral',
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
              prefixIcon: Icon(icon, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  // ─── History Dialog ──────────────────────────────
  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: kComicCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusXl),
          side: BorderSide(color: kComicBlack, width: kBorderHeavy),
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: comicCircle(bg: kComicBlue, borderWidth: kBorderMd, shadowOffset: kShadowSm),
                      child: const Icon(Icons.history, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Riwayat Tes Func',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Astral',
                      ),
                    ),
                  ],
                ),
              ),
              if (_history.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: comicCircle(bg: kComicCream2, borderWidth: kBorderThick, shadowOffset: kShadowMd),
                        child: const Icon(Icons.history_toggle_off, color: Colors.white, size: 48),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Belum ada riwayat',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Astral',
                        ),
                      ),
                    ],
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _history.length,
                    itemBuilder: (context, index) {
                      final item = _history[index];
                      final timestamp = DateTime.parse(item['timestamp']);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: comicBox(
                          bg: kComicCream2,
                          borderWidth: kBorderThick,
                          shadowOffset: kShadowSm,
                          radius: kRadiusMd,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['target'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      fontFamily: 'Astral',
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: comicBox(bg: kComicOrange, borderWidth: kBorderThin, shadowOffset: 2, radius: kRadiusSm),
                                  child: Text(
                                    '${item['delay']}ms',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'Astral',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: comicBox(bg: kComicPurple, borderWidth: kBorderThin, shadowOffset: 2, radius: kRadiusSm),
                                  child: Text(
                                    '${item['loops']}x',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'Astral',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item['function'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Astral',
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (item['fileName'] != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: comicBox(bg: kComicBlue, borderWidth: kBorderThin, shadowOffset: 2, radius: kRadiusSm),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.insert_drive_file, size: 12, color: Colors.white),
                                        const SizedBox(width: 4),
                                        Text(
                                          item['fileName'],
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            fontFamily: 'Astral',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const Spacer(),
                                Text(
                                  '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}',
                                  style: TextStyle(
                                    color: AppThemeController.current.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Astral',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: comicBox(
                      bg: kComicRed,
                      borderWidth: kBorderHeavy,
                      shadowOffset: kShadowMd,
                      radius: kRadiusLg,
                    ),
                    child: const Center(
                      child: Text(
                        'TUTUP',
                        style: TextStyle(
                          fontFamily: 'Astral',
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}