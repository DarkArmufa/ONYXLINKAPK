// lib/pages/iqc.dart
// iPhone Quote Chat Generator — 3 mode dinamis
import 'dart:io';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/theme/comic_theme.dart';
import '../../core/theme/app_theme.dart';

class IqcPage extends StatefulWidget {
  final String? role;  // ✅ TAMBAHAN
  const IqcPage({Key? key, this.role}) : super(key: key);

  @override
  State<IqcPage> createState() => _IqcPageState();
}

class _IqcPageState extends State<IqcPage> {
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _batteryController = TextEditingController();
  final TextEditingController _carrierController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  bool _isLoading = false;
  bool _imageGenerated = false;
  Uint8List? _generatedImage;
  bool _isSharing = false;

  final List<String> _carrierOptions = [
    "Telkomsel",
    "Indosat",
    "XL",
    "Tri",
    "Smartfren",
    "Axis",
    "By.U",
  ];

  String _selectedCarrier = "Telkomsel";

  // ══════════════════════════════════════════════════════════
  // TEMA DINAMIS
  // ══════════════════════════════════════════════════════════
  AppThemePreset get _preset => AppThemeController.current;
  bool get _isPlanets => _preset.brightness == Brightness.dark;
  bool get _isComic => _preset.mode == DisplayMode.comic3d;
  bool get _isOriginal => _preset.mode == DisplayMode.original;

  Color get _accent => _preset.primary;
Color get _accent2 => _preset.secondary;

  Color get _bgColor {
    if (_isComic) return const Color(0xFFF5EFE0);
    if (_isPlanets) return const Color(0xFF0A0A1F);
    return _preset.background;
  }

  Color get _bgColor2 {
    if (_isComic) return const Color(0xFFEADFC8);
    if (_isPlanets) return const Color(0xFF1A0B2E);
    return _preset.surface;
  }

  Color get _cardColor {
    if (_isComic) return const Color(0xFFFFF8E7);
    if (_isPlanets) return Colors.white.withOpacity(0.06);
    return _preset.card;
  }

  Color get _inputFill {
    if (_isComic) return Colors.white;
    if (_isPlanets) return Colors.white.withOpacity(0.05);
    return _preset.surface;
  }

  Color get _textColor {
    if (_isComic) return Colors.black;
    if (_isPlanets) return Colors.white;
    return _preset.text;
  }

  Color get _subTextColor {
    if (_isComic) return Colors.black87;
    if (_isPlanets) return Colors.white70;
    return _preset.muted;
  }

  Color get _borderColor {
    if (_isComic) return Colors.black;
    if (_isPlanets) return Colors.white.withOpacity(0.12);
    return _preset.border;
  }

  BorderRadius get _rOuter {
    if (_isComic) return BorderRadius.circular(6);
    if (_isPlanets) return BorderRadius.circular(20);
    return BorderRadius.circular(18);
  }

  BorderRadius get _rInner {
    if (_isComic) return BorderRadius.circular(4);
    if (_isPlanets) return BorderRadius.circular(14);
    return BorderRadius.circular(12);
  }

  Border? get _borderCard {
    if (_isComic) return Border.all(color: Colors.black, width: 2.5);
    if (_isPlanets) return Border.all(color: Colors.white.withOpacity(0.12));
    return Border.all(color: const Color(0xFFE9ECEF));
  }

  List<BoxShadow> get _shadowCard {
    if (_isComic) {
      return const [
        BoxShadow(color: Colors.black, offset: Offset(4, 4), blurRadius: 0),
      ];
    }
    if (_isPlanets) {
      return [
        BoxShadow(
          color: _accent.withOpacity(0.25),
          blurRadius: 22,
          spreadRadius: 1,
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.grey.withOpacity(0.08),
        blurRadius: 25,
        offset: const Offset(0, 8),
      ),
    ];
  }

  TextStyle _ts({
    double size = 14,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double spacing = 0,
  }) =>
      TextStyle(
        fontFamily: 'Astral',
        fontSize: size,
        fontWeight: weight,
        color: color ?? _textColor,
        letterSpacing: spacing,
      );

  @override
  void initState() {
    super.initState();
    _timeController.text = "18:00";
    _batteryController.text = "40";
    _selectedCarrier = "Telkomsel";
    _messageController.text = "Halo bang";
  }

  Future<void> _generateIqc() async {
    if (_timeController.text.isEmpty) {
      _showToast("Masukkan waktu");
      return;
    }
    if (_batteryController.text.isEmpty) {
      _showToast("Masukkan persentase baterai");
      return;
    }
    if (_messageController.text.isEmpty) {
      _showToast("Masukkan pesan");
      return;
    }

    setState(() {
      _isLoading = true;
      _imageGenerated = false;
    });

    try {
      final battery = int.tryParse(
            _batteryController.text.replaceAll(RegExp(r'[^\d]'), ''),
          ) ??
          0;

      if (battery < 0 || battery > 100) {
        _showToast("Baterai harus antara 0-100");
        setState(() => _isLoading = false);
        return;
      }

      final params = {
        'time': _timeController.text,
        'batteryPercentage': battery.toString(),
        'carrierName': _selectedCarrier,
        'messageText': _messageController.text,
        'emojiStyle': 'apple',
      };

      final queryString = Uri(queryParameters: params).query;
      final apiUrl = 'https://brat.siputzx.my.id/iphone-quoted?$queryString';

      final response = await http
          .get(Uri.parse(apiUrl))
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        if (!mounted) return;
        setState(() {
          _generatedImage = response.bodyBytes;
          _imageGenerated = true;
        });
        _showToast("IQC berhasil dibuat!");
      } else {
        throw Exception('Gagal membuat IQC. Status: ${response.statusCode}');
      }
    } catch (e) {
      _showToast("Error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Simpan gambar menggunakan MediaStore Android (tanpa plugin galeri tambahan).
  // Android 9 ke bawah memakai pemilih lokasi penyimpanan bawaan sistem.
  static const MethodChannel _galleryChannel = MethodChannel('xonxy/iqc_gallery');

  Future<void> _saveToGallery() async {
    final bytes = _generatedImage;
    if (bytes == null || bytes.isEmpty) {
      _showToast("Buat IQC terlebih dahulu!");
      return;
    }
    if (_isSharing) return;
    try {
      setState(() => _isSharing = true);
      if (!Platform.isAndroid) {
        // Bagikan gambar ke aplikasi Files/Photos pada platform lain.
        _showToast("Gunakan Bagikan untuk menyimpan gambar di perangkat ini.");
        return;
      }
      final saved = await _galleryChannel.invokeMethod<bool>('savePng', {
        'bytes': bytes,
        'fileName': 'XONXY_IQC_${DateTime.now().millisecondsSinceEpoch}.png',
      });
      if (!mounted) return;
      _showToast(saved == true
          ? "✅ IQC berhasil disimpan ke galeri!"
          : "Penyimpanan dibatalkan atau gagal.");
    } on PlatformException catch (e) {
      if (mounted) {
        _showToast("Gagal menyimpan gambar: ${e.message ?? e.code}");
      }
    } catch (e) {
      if (mounted) _showToast("Gagal menyimpan gambar: $e");
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _shareImage() async {
    if (_generatedImage == null) {
      _showToast("Buat IQC terlebih dahulu!");
      return;
    }
    try {
      setState(() => _isSharing = true);
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/iqc_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(_generatedImage!);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Lihat iPhone Quote Chat ini!',
        subject: 'iPhone Quote Chat',
      );
    } catch (e) {
      _showToast("Error membagikan gambar");
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ));
  }

  void _resetForm() {
    setState(() {
      _timeController.clear();
      _batteryController.clear();
      _messageController.clear();
      _selectedCarrier = "Telkomsel";
      _generatedImage = null;
      _imageGenerated = false;
    });
    _timeController.text = "18:00";
    _batteryController.text = "40";
    _messageController.text = "Halo bang";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isPlanets ? const Color(0xD9141A27) : Colors.transparent,
      appBar: AppBar(
        title: Text(
          "iPhone Quote Chat",
          style: _ts(
            size: 18,
            weight: FontWeight.w800,
            color: _isPlanets ? Colors.white : (_isComic ? Colors.black : Colors.white),
            spacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: _isPlanets ? const Color(0xFF14142B) : _accent,
        elevation: 0,
        iconTheme: IconThemeData(
          color: _isPlanets ? Colors.white : (_isComic ? Colors.black : Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 22),
            onPressed: _resetForm,
            tooltip: "Reset Form",
          ),
        ],
        shape: _isComic
            ? const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(6),
                ),
                side: BorderSide(color: Colors.black, width: 2.5),
              )
            : const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
      ),
      body: NebulaPageBody(child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgColor, _bgColor2],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ═════════════════════════════════════════
              // PREVIEW CARD
              // ═════════════════════════════════════════
              Container(
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: _rOuter,
                  border: _borderCard,
                  boxShadow: _shadowCard,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _accent.withOpacity(0.1),
                              borderRadius: _rInner,
                              border: _isComic
                                  ? Border.all(
                                      color: Colors.black, width: 1.5)
                                  : null,
                            ),
                            child: Text(
                              "Pratinjau iPhone Quote",
                              style: _ts(
                                size: 14,
                                weight: FontWeight.w800,
                                color: _isPlanets ? _accent : _accent,
                                spacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _generatedImage != null
                          ? Container(
                              decoration: BoxDecoration(
                                borderRadius: _rInner,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 20,
                                  ),
                                ],
                                border: Border.all(
                                  color: _isComic
                                      ? Colors.black
                                      : Colors.grey.shade200,
                                  width: _isComic ? 2 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: _rInner,
                                child: Image.memory(
                                  _generatedImage!,
                                  fit: BoxFit.contain,
                                  height: 300,
                                ),
                              ),
                            )
                          : Container(
                              height: 300,
                              decoration: BoxDecoration(
                                color: _inputFill,
                                borderRadius: _rInner,
                                border: Border.all(
                                  color: _isComic
                                      ? Colors.black
                                      : _borderColor,
                                  width: _isComic ? 2 : 2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _accent.withOpacity(0.05),
                                    ),
                                    child: Icon(
                                      Icons.phone_iphone_outlined,
                                      size: 60,
                                      color: _subTextColor,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    "iPhone Quote akan muncul di sini",
                                    style: _ts(
                                      size: 15,
                                      weight: FontWeight.w700,
                                      color: _subTextColor,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Isi form untuk membuat pratinjau",
                                    style: _ts(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: _subTextColor.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      if (_imageGenerated) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF27AE60).withOpacity(0.1),
                            borderRadius: _rInner,
                            border: Border.all(
                              color: const Color(0xFF27AE60),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF27AE60),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                "iPhone Quote Siap!",
                                style: _ts(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: const Color(0xFF229954),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // ═════════════════════════════════════════
              // FORM CARD
              // ═════════════════════════════════════════
              Container(
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: _rOuter,
                  border: _borderCard,
                  boxShadow: _shadowCard,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      // TIME + BATTERY
                      Row(
                        children: [
                          Expanded(
                            child: _buildField(
                              label: "Waktu",
                              icon: Icons.access_time,
                              controller: _timeController,
                              hint: "18:00",
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildField(
                              label: "Baterai (%)",
                              icon: Icons.battery_charging_full,
                              controller: _batteryController,
                              hint: "40",
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // CARRIER
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.network_cell,
                                  size: 18, color: _subTextColor),
                              const SizedBox(width: 8),
                              Text("Operator",
                                  style: _ts(
                                      size: 14,
                                      weight: FontWeight.w700,
                                      color: _textColor)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: _rInner,
                              border: Border.all(
                                color: _isComic ? Colors.black : _borderColor,
                                width: _isComic ? 2 : 1,
                              ),
                            ),
                            child: DropdownButtonFormField<String>(
                              value: _selectedCarrier,
                              dropdownColor: _cardColor,
                              style: _ts(
                                  size: 15,
                                  weight: FontWeight.w500,
                                  color: _textColor),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: _inputFill,
                                border: OutlineInputBorder(
                                  borderRadius: _rInner,
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: _rInner,
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: _rInner,
                                  borderSide: BorderSide(
                                    color: _accent,
                                    width: 2,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              icon: Icon(Icons.arrow_drop_down,
                                  color: _subTextColor),
                              items: _carrierOptions.map((String value) {
                                return DropdownMenuItem<String>(
                                  value: value,
                                  child: Text(value,
                                      style: _ts(
                                          size: 15,
                                          weight: FontWeight.w500,
                                          color: _textColor)),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                setState(() => _selectedCarrier = newValue!);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // MESSAGE
                      _buildField(
                        label: "Pesan",
                        icon: Icons.message_outlined,
                        controller: _messageController,
                        hint: "Tulis pesan di sini...",
                        maxLines: 3,
                        maxLength: 100,
                      ),
                      const SizedBox(height: 15),

                      // INFO
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _inputFill,
                          borderRadius: _rInner,
                          border: Border.all(
                            color: _isComic ? Colors.black : _borderColor,
                            width: _isComic ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded,
                                size: 18, color: _accent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Format: waktu (18:00), baterai (0-100), operator, dan pesan",
                                style: _ts(
                                    size: 12.5,
                                    weight: FontWeight.w500,
                                    color: _subTextColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),

                      // BUTTON GENERATE
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _generateIqc,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _accent,
                            foregroundColor: _isComic ? Colors.white : Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 18,
                              horizontal: 24,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: _rInner,
                              side: _isComic
                                  ? const BorderSide(
                                      color: Colors.black, width: 2.5)
                                  : BorderSide.none,
                            ),
                            elevation: _isComic ? 0 : 4,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.auto_awesome,
                                        size: 22, color: Colors.white),
                                    const SizedBox(width: 12),
                                    Text(
                                      "BUAT IPHONE QUOTE",
                                      style: _ts(
                                        size: 15,
                                        weight: FontWeight.w900,
                                        color: Colors.white,
                                        spacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      if (_imageGenerated) ...[
                        const SizedBox(height: 30),
                        Divider(
                            height: 1,
                            color: _isComic ? Colors.black : _borderColor),
                        const SizedBox(height: 20),
                        Text(
                          "Bagikan Hasil Anda",
                          textAlign: TextAlign.center,
                          style: _ts(
                            size: 16,
                            weight: FontWeight.w800,
                            color: _textColor,
                            spacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed:
                                    _isSharing ? null : _saveToGallery,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: _isComic
                                        ? Colors.black
                                        : _accent,
                                    width: _isComic ? 2 : 1.5,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: _rInner,
                                  ),
                                  backgroundColor: _inputFill,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _isSharing
                                          ? Icons.hourglass_bottom
                                          : Icons.save_alt_rounded,
                                      color: _accent,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _isSharing ? "Menyimpan..." : "SIMPAN",
                                      style: _ts(
                                          size: 14,
                                          weight: FontWeight.w800,
                                          color: _accent),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isSharing ? null : _shareImage,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _accent2,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: _rInner,
                                    side: _isComic
                                        ? const BorderSide(
                                            color: Colors.black, width: 2.5)
                                        : BorderSide.none,
                                  ),
                                  elevation: _isComic ? 0 : 4,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _isSharing
                                          ? Icons.hourglass_bottom
                                          : Icons.share_rounded,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _isSharing ? "Membagikan..." : "BAGIKAN",
                                      style: _ts(
                                          size: 14,
                                          weight: FontWeight.w800,
                                          color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // ═════════════════════════════════════════
              // GUIDE CARD
              // ═════════════════════════════════════════
              Container(
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: _rOuter,
                  border: _borderCard,
                  boxShadow: _shadowCard,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _accent.withOpacity(0.1),
                              border: _isComic
                                  ? Border.all(
                                      color: Colors.black, width: 1.5)
                                  : null,
                            ),
                            child: Icon(Icons.help_outline_rounded,
                                color: _accent, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "Panduan Penggunaan",
                            style: _ts(
                              size: 17,
                              weight: FontWeight.w800,
                              color: _textColor,
                              spacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildStep(1, "Masukkan waktu (contoh: 18:00)"),
                      _buildStep(2, "Masukkan persentase baterai (0-100)"),
                      _buildStep(3, "Pilih operator seluler"),
                      _buildStep(4, "Tulis pesan yang ingin ditampilkan"),
                      _buildStep(5, "Klik 'Buat iPhone Quote'"),
                      _buildStep(6, "Simpan atau bagikan hasilnya"),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _inputFill,
                          borderRadius: _rInner,
                          border: Border.all(
                            color: _isComic ? Colors.black : _borderColor,
                            width: _isComic ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.lightbulb_outline_rounded,
                                color: _accent, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Contoh: Waktu = 18:00, Baterai = 40%, Operator = Indosat, Pesan = Halo bang",
                                style: _ts(
                                    size: 12.5,
                                    weight: FontWeight.w500,
                                    color: _subTextColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      )),
    );
  }

  Widget _buildField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: _subTextColor),
            const SizedBox(width: 8),
            Text(label,
                style: _ts(
                    size: 14, weight: FontWeight.w700, color: _textColor)),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          style: _ts(size: 15, weight: FontWeight.w500, color: _textColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: _ts(
                size: 13,
                weight: FontWeight.w500,
                color: _subTextColor.withOpacity(0.7)),
            filled: true,
            fillColor: _inputFill,
            counterStyle: _ts(size: 11, color: _subTextColor),
            border: OutlineInputBorder(
              borderRadius: _rInner,
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: _rInner,
              borderSide: BorderSide(
                color: _isComic ? Colors.black : _borderColor,
                width: _isComic ? 2 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: _rInner,
              borderSide: BorderSide(
                color: _accent,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep(int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _accent,
              shape: BoxShape.circle,
              border: _isComic
                  ? Border.all(color: Colors.black, width: 2)
                  : null,
              boxShadow: _isComic
                  ? null
                  : [
                      BoxShadow(
                        color: _accent.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Center(
              child: Text(
                "$number",
                style: _ts(
                  size: 14,
                  weight: FontWeight.w800,
                  color: _isComic ? Colors.white : Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                text,
                style: _ts(
                    size: 14, weight: FontWeight.w500, color: _textColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timeController.dispose();
    _batteryController.dispose();
    _carrierController.dispose();
    _messageController.dispose();
    super.dispose();
  }
}