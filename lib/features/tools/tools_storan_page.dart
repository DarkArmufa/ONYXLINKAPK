import 'dart:convert';
import '../../core/widgets/theme_backdrop.dart';
import '../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../../core/theme/comic_theme.dart';
import '../../api_config.dart';

class StoransPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const StoransPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<StoransPage> createState() => _StoransPageState();
}

class _StoransPageState extends State<StoransPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  File? _proofImage;
  bool _loading = false;
  bool _qrisReady = false;
  bool _ptExempt = false;
  int _ptNominal = 1000;
  bool _qrisLoading = true;
  String? _qrisError;
  String? _lastTicketId;

  final _picker = ImagePicker();
  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.username;
    _amountCtrl.text = _ptNominal.toString();
    _loadLastTicket();
    _loadQrisStatus();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLastTicket() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _lastTicketId = prefs.getString('last_storan_ticket');
    });
  }

  // QRIS resmi yang sama-sama dikelola API X-ONXY. Khusus patungan PT-PT,
  // tidak membuat akun atau masuk ke proses ACC Setor Akun.
  Future<void> _loadQrisStatus() async {
    if (mounted) setState(() { _qrisLoading = true; _qrisError = null; });
    try {
      final r = await http.get(
        Uri.parse('$baseUrl/api/storan/info'),
        headers: {'x-xonxy-key': widget.sessionKey},
      ).timeout(const Duration(seconds: 15));
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _ptExempt = data['exempt'] == true;
        _ptNominal = (data['nominal'] as num?)?.toInt() ?? 1000;
        _qrisReady = data['valid'] == true && data['qrisReady'] == true && !_ptExempt;
        if (data['nominal'] != null) _amountCtrl.text = data['nominal'].toString();
        _qrisError = _ptExempt ? 'Role Mafia bebas PT-PT. Setoran bukti transaksi tetap dikirim lewat Create Akun.' : data['valid'] != true
            ? (data['message']?.toString() ?? 'API setoran belum siap')
            : !_qrisReady ? 'QRIS belum dipasang Owner. Ganti assets/images/qris.jpg di API.' : null;
        if (data['valid'] == true && data['groupsConfigured'] != true) {
          _qrisError = 'ID grup testimoni belum diatur di API.';
        }
        _qrisLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _qrisReady = false;
        _qrisLoading = false;
        _qrisError = 'Gagal memuat QRIS dari server. Periksa koneksi dan API.';
      });
    }
  }

  Widget _buildQrisCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: comicBox(
        bg: kComicCream,
        borderWidth: kBorderThick,
        shadowOffset: kShadowMd,
        radius: kRadiusXl,
      ),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.qr_code_2_rounded, color: kComicBlue),
            const SizedBox(width: 8),
            Text('QRIS PATUNGAN PT-PT • ${_currency.format(_ptNominal)}',
              style: TextStyle(color: Colors.white, fontFamily: 'Astral',
                fontWeight: FontWeight.w900, fontSize: 13)),
          ]),
          const SizedBox(height: 12),
          if (_qrisLoading)
            const Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())
          else if (_qrisReady)
            Image.network(
              '$baseUrl/api/storan/qris',
              headers: {'x-xonxy-key': widget.sessionKey},
              height: 280, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Text('QRIS gagal dimuat. Coba lagi.'),
            )
          else
            Icon(Icons.qr_code_2_rounded, size: 100, color: Colors.white.withOpacity(0.35)),
          if (_qrisError != null) ...[
            const SizedBox(height: 8),
            Text(_qrisError!, textAlign: TextAlign.center,
                style: TextStyle(color: kComicRed, fontWeight: FontWeight.bold)),
          ],
          const SizedBox(height: 8),
          const Text('Scan QRIS, lalu unggah foto bukti transfer di bawah. '
            'Bukti PT-PT otomatis diteruskan ke grup sebagai testimoni; '
            'berbeda dengan Setor Akun untuk membuat akun baru.',
            textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: _loading ? null : _loadQrisStatus,
            icon: const Icon(Icons.refresh), label: const Text('Muat Ulang QRIS'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1400,
      );
      if (picked == null) return;

      final file = File(picked.path);
      final sizeKb = (await file.length()) / 1024;

      if (sizeKb > 5120) {
        _toast('Foto terlalu besar! Maksimal 5 MB', isError: true);
        return;
      }

      setState(() => _proofImage = file);
    } catch (e) {
      _toast('Gagal ambil foto: $e', isError: true);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ptExempt) {
      _toast('Mafia bebas PT-PT. Kirim setoran bukti transaksi lewat Create Akun.', isError: true);
      return;
    }
    if (!_qrisReady || _qrisError != null) {
      _toast('QRIS atau grup testimoni belum siap. Hubungi Owner.', isError: true);
      return;
    }
    if (_proofImage == null) {
      _toast('Upload foto bukti transfer dulu!', isError: true);
      return;
    }

    setState(() => _loading = true);

    try {
      final uri = Uri.parse(
        '$baseUrl/api/storan/submit',
      );

      final request = http.MultipartRequest('POST', uri);
      request.headers['x-xonxy-key'] = widget.sessionKey;
      request.fields['username'] = widget.username;
      request.fields['name'] = _nameCtrl.text.trim();
      request.fields['amount'] = _amountCtrl.text.trim();
      request.fields['note'] = _noteCtrl.text.trim();
      request.fields['role'] = widget.role;

      request.files.add(
        await http.MultipartFile.fromPath('proof', _proofImage!.path),
      );

      final streamed = await request.send().timeout(
            const Duration(seconds: 60),
          );
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body) as Map<String, dynamic>;

      if (data['valid'] == true) {
        final ticketId = data['ticketId']?.toString() ?? '';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_storan_ticket', ticketId);

        setState(() {
          _lastTicketId = ticketId;
          _proofImage = null;
          _amountCtrl.text = _ptNominal.toString();
          _noteCtrl.clear();
        });

        _showSuccessDialog(ticketId);
      } else {
        _toast(data['message'] ?? 'Gagal mengirim setoran', isError: true);
      }
    } catch (e) {
      _toast('Koneksi gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSuccessDialog(String ticketId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: kComicCream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusXl),
          side: BorderSide(color: kComicBlack, width: kBorderHeavy),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: comicCircle(
                  bg: kComicGreen,
                  borderWidth: kBorderThick,
                  shadowOffset: kShadowMd,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 40),
              ),
              const SizedBox(height: 16),
              Text(
                'SETORAN TERKIRIM',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ticket ID:',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: comicBox(
                  bg: kComicCream2,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                  radius: kRadiusSm,
                ),
                child: Text(
                  ticketId,
                  style: TextStyle(
                    color: kComicBlue,
                    fontFamily: 'Astral',
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Bukti setoran PT-PT dan testimoni sudah dikirim ke grup.\nDana tetap perlu diverifikasi Owner.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.75),
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 12),
                  decoration: comicBox(
                    bg: kComicBlue,
                    borderWidth: kBorderMd,
                    shadowOffset: kShadowSm,
                    radius: kRadiusMd,
                  ),
                  child: Text(
                    'OKE',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Astral',
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.2,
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

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
          ),
        ),
        backgroundColor: isError ? kComicRed : kComicBlue,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusMd),
          side: BorderSide(color: kComicBlack, width: 2.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: kComicCream,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'SETORAN PT-PT',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontFamily: 'Astral',
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: kComicBlack, width: kBorderThick),
            ),
          ),
        ),
      ),
      body: Stack(children: [
        if (AppThemeHelper.isNebulaTheme)
          const Positioned.fill(child:ThemeBackdrop())
        else if (AppThemeHelper.isComicPopTheme)
          const Positioned.fill(child:ThemeBackdrop()),
        SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderCard(),
                const SizedBox(height: 18),
                _buildQrisCard(),
                const SizedBox(height: 18),
                _buildForm(),
                const SizedBox(height: 18),
                _buildSubmitButton(),
                const SizedBox(height: 18),
                _buildInfoCard(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        ),
      ]),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: comicBox(
        bg: kComicBlue,
        borderWidth: kBorderHeavy,
        shadowOffset: kShadowLg,
        radius: kRadiusXl,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: comicCircle(
              bg: Colors.white,
              borderWidth: kBorderMd,
              shadowOffset: kShadowSm,
            ),
            child: Icon(Icons.upload_file_rounded,
                color: kComicBlue, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KIRIM SETORAN PT-PT',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Astral',
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Patungan PT-PT: bukti diteruskan ke grup sebagai testimoni',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontFamily: 'Astral',
                    fontWeight: FontWeight.w900,
                    fontSize: 10.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: comicBox(
        bg: kComicCream,
        borderWidth: kBorderThick,
        shadowOffset: kShadowMd,
        radius: kRadiusXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DETAIL SETORAN',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Astral',
              fontWeight: FontWeight.w900,
              fontSize: 13,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 14),
          _buildField(
            label: 'Nama / Username',
            icon: Icons.person_rounded,
            controller: _nameCtrl,
            hint: 'contoh: xenon',
          ),
          const SizedBox(height: 12),
          _buildField(
            label: 'Nominal (Rp)',
            icon: Icons.attach_money_rounded,
            controller: _amountCtrl,
            hint: '5000',
            readOnly: true,
            keyboardType: TextInputType.number,
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Nominal wajib diisi';
              }
              final n = int.tryParse(v.replaceAll('.', ''));
              if (n == null || n != _ptNominal) return 'Setoran PT-PT harus ${_currency.format(_ptNominal)}';
              return null;
            },
          ),
          const SizedBox(height: 12),
          _buildField(
            label: 'Keterangan (opsional)',
            icon: Icons.notes_rounded,
            controller: _noteCtrl,
            hint: 'contoh: setoran mingguan',
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          Text(
            'BUKTI TRANSFER',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Astral',
              fontWeight: FontWeight.w900,
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          _buildProofPicker(),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: kComicBlue, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: comicBox(
            bg: kComicCream2,
            borderWidth: kBorderMd,
            shadowOffset: kShadowSm,
            radius: kRadiusMd,
          ),
          child: TextFormField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: keyboardType,
            maxLines: maxLines,
            validator: validator,
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Astral',
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.white.withOpacity(0.35),
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProofPicker() {
    return GestureDetector(
      onTap: () => _showImagePickerSheet(),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: comicBox(
          bg: kComicCream2,
          borderWidth: kBorderMd,
          shadowOffset: kShadowSm,
          radius: kRadiusLg,
        ),
        child: _proofImage == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: comicCircle(
                      bg: kComicBlue,
                      borderWidth: kBorderMd,
                      shadowOffset: kShadowSm,
                    ),
                    child: const Icon(Icons.add_photo_alternate_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tap untuk upload bukti',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Astral',
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'JPG / PNG • Maks 5 MB',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontFamily: 'Astral',
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        BorderRadius.circular(kRadiusLg - kBorderMd),
                    child: Image.file(
                      _proofImage!,
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => setState(() => _proofImage = null),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: comicCircle(
                          bg: kComicRed,
                          borderWidth: kBorderMd,
                          shadowOffset: kShadowSm,
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 14),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: comicSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(kRadiusXl),
          ),
          border: Border.all(color: kComicBlack, width: kBorderHeavy),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: kComicReadableInk,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'PILIH SUMBER',
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                fontSize: 13,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _pickerButton(
                    icon: Icons.camera_alt_rounded,
                    label: 'KAMERA',
                    color: kComicRed,
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _pickerButton(
                    icon: Icons.photo_library_rounded,
                    label: 'GALERI',
                    color: kComicBlue,
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _pickerButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: comicBox(
          bg: color,
          borderWidth: kBorderThick,
          shadowOffset: kShadowMd,
          radius: kRadiusLg,
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 30),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _loading ? null : _submit,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: comicBox(
          bg: kComicRed,
          borderWidth: kBorderHeavy,
          shadowOffset: kShadowLg,
          radius: kRadiusLg,
        ),
        child: Center(
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      'KIRIM SETORAN',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(14),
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
                decoration: comicCircle(
                  bg: kComicYellow,
                  borderWidth: kBorderMd,
                  shadowOffset: kShadowSm,
                ),
                child: Icon(Icons.info_outline_rounded,
                    color: Colors.white, size: 14),
              ),
              const SizedBox(width: 10),
              Text(
                'CARA KERJA',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Astral',
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _bullet('Upload foto bukti transfer dengan jelas'),
          _bullet('Isi nominal sesuai jumlah transfer'),
          _bullet('Tekan KIRIM SETORAN'),
          _bullet('Testimoni PT-PT dikirim bersama foto bukti ke ID grup'),
          _bullet('Dana tetap perlu diverifikasi Owner'),
          _bullet('Setor Akun punya alur terpisah lewat Create di halaman role'),
          if (_lastTicketId != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: comicBox(
                bg: kComicCream2,
                borderWidth: kBorderMd,
                shadowOffset: kShadowSm,
                radius: kRadiusMd,
              ),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_rounded,
                      color: kComicBlue, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ticket terakhir: $_lastTicketId',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Astral',
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Icon(Icons.circle, color: kComicRed, size: 6),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontFamily: 'Astral',
                fontWeight: FontWeight.w900,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}