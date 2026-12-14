import 'package:flutter/material.dart';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/am_prem_api.dart';

/// AM PREM — halaman akun Alight Motion dan alur login aman.
/// Tautan login hanya digunakan secara lokal untuk membuka browser resmi.
/// Tautan tidak disimpan, tidak dicatat di log, dan tidak dikirim ke API pihak ketiga.
class AmPremPage extends StatefulWidget {
  const AmPremPage({super.key});

  @override
  State<AmPremPage> createState() => _AmPremPageState();
}

class _AmPremPalette {
  final String name;
  final Color primary;
  final Color bg;
  final Color card;
  final Color ink;
  final Color field;
  final Color soft;
  final Color accent;
  final Color badge;

  _AmPremPalette({
    required this.name,
    required this.primary,
    required this.bg,
    required this.card,
    required this.ink,
    required this.field,
    required this.soft,
    required this.accent,
    required this.badge,
  });
}

class _AmPremPageState extends State<AmPremPage> {
  static final _palette = _AmPremPalette(
    name: 'Comic Pop', primary: AppThemeController.current.accentRed,
    bg: Color(0xFFF5F4EE), card: AppThemeController.current.card,
    ink: Color(0xFF191919), field: Color(0xFFFFFEF8),
    soft: Color(0xFFF5EDCB), accent: AppThemeController.current.accentOrange,
    badge: AppThemeController.current.accentOrange,
  );

  static const _loginHelp =
      'https://support.alightmotion.com/hc/id/articles/12852290280593-Bagaimana-cara-masuk-log-in-ke-akun-Alight-Motion';
  static const _membershipHelp =
      'https://support.alightmotion.com/hc/id/articles/10537458954385-Bagaimana-cara-memeriksa-status-keanggotaan-saya';
  static const _gmailInbox = 'https://mail.google.com/mail/u/0/#inbox';

  final _emailController = TextEditingController();
  final _verificationLinkController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  int _step = 0;
  bool _fetchingStats = false;
  bool _sendingLink = false;
  bool _ownsEmail = false;
  bool _openingVerificationLink = false;
  bool _verificationLinkVisible = false;
  String? _verificationLinkMessage;
  String? _sendLinkMessage;
  bool _sendLinkSucceeded = false;
  DateTime? _lastSentAt;
  AmPremPublicStats? _stats;
  String? _statsError;

  _AmPremPalette get p => _palette;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _verificationLinkController.dispose();
    super.dispose();
  }

  Future<void> _refreshStats() async {
    if (_fetchingStats) return;
    setState(() {
      _fetchingStats = true;
      _statsError = null;
    });
    try {
      final data = await AmPremPublicApi.getStats();
      if (!mounted) return;
      setState(() { _stats = data; _fetchingStats = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statsError = 'Statistik API tidak tersedia';
        _fetchingStats = false;
      });
    }
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Masukkan alamat Gmail terlebih dahulu.';
    if (!RegExp(r'^[A-Za-z0-9._%+\-]+@(gmail\.com|googlemail\.com)$',
            caseSensitive: false).hasMatch(email)) {
      return 'Gunakan alamat Gmail yang valid.';
    }
    return null;
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _step = 1);
  }

Future<void> _sendLinkViaApi() async {
  if (_sendingLink || !_formKey.currentState!.validate()) return;
  if (!_ownsEmail) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Konfirmasi dulu bahwa ini email milik Anda.')));
    return;
  }
  final now = DateTime.now();
  if (_lastSentAt != null && now.difference(_lastSentAt!) <
      const Duration(seconds: 45)) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Jangan kirim berulang-ulang. Coba lagi setelah 45 detik.')));
    return;
  }
  FocusScope.of(context).unfocus();
  setState(() {
    _sendingLink = true;
    _sendLinkMessage = null;
    _sendLinkSucceeded = false;
  });
  try {
    // API publik yang didokumentasikan: POST /api/send-link
    // Kirim hanya alamat email setelah persetujuan eksplisit.
    final result = await AmPremPublicApi.sendLoginLink(
      _emailController.text.trim());
    if (!mounted) return;
    setState(() {
      _step = 1;
      _lastSentAt = DateTime.now();
      _sendLinkSucceeded = true;
      _sendLinkMessage = result.message;
    });
  } on AmPremApiException catch (e) {
    if (!mounted) return;
    setState(() => _sendLinkMessage =
        'Gagal (HTTP ${e.statusCode}): ${e.message}');
  } catch (_) {
    if (!mounted) return;
    setState(() => _sendLinkMessage =
        'Tidak dapat menghubungi API. Cek koneksi, lalu coba lagi.');
  } finally {
    if (mounted) setState(() => _sendingLink = false);
  }
}

  // Tautan login adalah token autentikasi sekali pakai. Jangan kirim
  // ke POST /api/verify-link atau layanan pihak ketiga mana pun.
  Uri? _officialSignInUri(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https' ||
        uri.userInfo.isNotEmpty || !uri.hasAuthority ||
        (uri.port != 443)) return null;
    final host = uri.host.toLowerCase();
    final approved = host == 'alight-creative.firebaseapp.com' ||
        host == 'alightcreative.com' ||
        host.endsWith('.alightcreative.com');
    if (!approved) return null;
    return uri;
  }

  Future<void> _pasteVerificationLink() async {
    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final value = clipboard?.text?.trim() ?? '';
    if (value.isEmpty) {
      setState(() => _verificationLinkMessage =
          'Clipboard kosong. Salin link dari email Alight Motion terlebih dahulu.');
      return;
    }
    if (_officialSignInUri(value) == null) {
      setState(() => _verificationLinkMessage =
          'Link bukan alamat verifikasi Alight Motion yang dikenali.');
      return;
    }
    _verificationLinkController.text = value;
    setState(() => _verificationLinkMessage =
        'Link verifikasi sudah ditempel dan siap dibuka dengan aman.');
  }

  Future<void> _openOfficialVerificationLink() async {
    if (_openingVerificationLink) return;
    final uri = _officialSignInUri(_verificationLinkController.text);
    if (uri == null) {
      setState(() => _verificationLinkMessage =
          'Tempel link HTTPS yang benar dari email Alight Motion.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _openingVerificationLink = true);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!opened) throw const FormatException('Browser tidak tersedia');
      // Hapus token sensitif dari memori UI setelah diserahkan ke browser.
      _verificationLinkController.clear();
      setState(() => _verificationLinkMessage =
          'Link berhasil dibuka di browser. Selesaikan login '
          'di Alight Motion, lalu tekan SAYA SUDAH VERIFIKASI.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _verificationLinkMessage =
          'Link belum bisa dibuka. Periksa browser dan coba kembali.');
    } finally {
      if (mounted) setState(() => _openingVerificationLink = false);
    }
  }

  Future<void> _openSafe(String url) async {
    try {
      final success = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!success) throw const FormatException('Tidak bisa membuka tautan');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka browser. Periksa koneksi atau aplikasi browser.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = ThemeData.estimateBrightnessForColor(p.card) == Brightness.dark;
    return Theme(
      data: Theme.of(context).copyWith(
        brightness: dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: p.bg,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: p.primary,
          elevation: 0,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          title: Row(
            children: [
              _pill('AM', p.accent, Colors.black, fontSize: 13),
              const SizedBox(width: 9),
              const Flexible(
                child: Text('AM PREM', overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19, letterSpacing: 1.1)),
              ),
            ],
          ),
          actions: const [],
        ),
        body: NebulaPageBody(child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 38),
            children: [
              _introCard(),
              const SizedBox(height: 18),
              _stepsCard(),
              const SizedBox(height: 18),
              _emailCard(),
              const SizedBox(height: 18),
              _statusCard(),
              const SizedBox(height: 23),
              _benefitCards(),
              const SizedBox(height: 18),
              _privacyNotice(),
            ],
          ),
        )),
      ),
    );
  }

  Widget _comicCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.ink, width: 2.7),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: p.ink.withOpacity(0.65),
          offset: const Offset(5, 7), blurRadius: 0)],
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(19),
        child: child,
      ),
    );
  }

  Widget _pill(String label, Color bg, Color fg, {double fontSize = 11, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: bg, borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFF242424), width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFF242424), offset: Offset(2, 3))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, color: fg, size: 14), const SizedBox(width: 5)],
        Text(label, style: TextStyle(color: fg, fontSize: fontSize, fontWeight: FontWeight.w900)),
      ]),
    );
  }

  Widget _introCard() {
    return _comicCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 65, height: 65,
            decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.ink, width: 3)),
            child: const Icon(Icons.layers_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ALIGHT MOTION', style: TextStyle(color: p.ink,
              fontSize: 21, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            _pill('PANDUAN AKUN & PREMIUM', p.primary, Colors.white),
          ])),
        ]),
        const SizedBox(height: 17),
        Divider(color: p.ink.withOpacity(0.18)),
        const SizedBox(height: 8),
        Text('Cukup tiga langkah: masukkan Gmail, kirim dan buka link '
          'verifikasi dari inbox, lalu selesaikan login di Alight Motion. '
          'Status paket dapat diperiksa di aplikasi resmi Alight Motion.',
          style: TextStyle(color: p.ink.withOpacity(0.86), fontSize: 14, height: 1.55)),
        const SizedBox(height: 17),
        Wrap(spacing: 9, runSpacing: 10, children: [
          _pill('4K 60FPS*', p.accent, const Color(0xFF222222), icon: Icons.high_quality_rounded),
          _pill('NO WATERMARK*', p.badge, const Color(0xFF222222), icon: Icons.water_drop_outlined),
          _pill('XML PRESET', const Color(0xFF9EDFFF), const Color(0xFF222222), icon: Icons.code_rounded),
          _pill('FULL EFFECT*', const Color(0xFFFF86B5), const Color(0xFF222222), icon: Icons.auto_awesome_rounded),
        ]),
        const SizedBox(height: 12),
        Text('*Tergantung fitur dan paket resmi yang aktif.',
          style: TextStyle(color: p.ink.withOpacity(0.66), fontSize: 10.5)),
      ]),
    );
  }

  Widget _stepsCard() {
    const labels = ['Gmail', 'Verifikasi', 'Selesai'];
    const subtitles = ['Masukkan email', 'Buka magic link', 'Login selesai'];
    return _comicCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 23),
              child: Container(height: 3, color: p.ink),
            ),
          ),
          Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              width: 55, height: 55,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i <= _step ? p.primary : p.soft,
                shape: BoxShape.circle,
                border: Border.all(color: p.ink, width: 2.5),
                boxShadow: i == _step
                    ? [BoxShadow(color: p.primary.withOpacity(0.37), blurRadius: 14)] : [],
              ),
              child: Text('${i + 1}', style: TextStyle(
                color: i <= _step ? Colors.white : p.ink,
                fontWeight: FontWeight.w900, fontSize: 22,
              )),
            ),
            const SizedBox(height: 8),
            Text(labels[i], style: TextStyle(
              color: p.ink, fontSize: 11.5, fontWeight: FontWeight.w900)),
            Text(subtitles[i], style: TextStyle(
              color: p.ink.withOpacity(0.7), fontSize: 10.3)),
          ]),
        ],
      ]),
    );
  }

  Widget _emailCard() {
    return _comicCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
          decoration: BoxDecoration(
            color: p.primary,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            border: Border(bottom: BorderSide(color: p.ink, width: 2.7)),
          ),
          child: Row(children: const [
            Icon(Icons.alternate_email_rounded, color: Colors.white, size: 22),
            SizedBox(width: 9),
            Expanded(child: Text('LANGKAH 1: MASUKKAN EMAIL', style: TextStyle(
              fontSize: 14, color: Colors.white, fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 5, height: 22, color: p.primary),
                const SizedBox(width: 9),
                Expanded(child: Text('EMAIL AKUN ALIGHT MOTION', style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w900, color: p.ink))),
              ]),
              const SizedBox(height: 13),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'contoh: editor@gmail.com',
                  hintStyle: TextStyle(color: p.ink.withOpacity(0.5), fontSize: 13),
                  prefixIcon: Icon(Icons.alternate_email_rounded, color: p.ink),
                  filled: true,
                  fillColor: p.field,
                  errorMaxLines: 2,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  border: _fieldBorder(),
                  enabledBorder: _fieldBorder(),
                  focusedBorder: _fieldBorder(color: p.primary),
                  errorBorder: _fieldBorder(color: p.primary),
                  focusedErrorBorder: _fieldBorder(color: p.primary),
                ),
                validator: _validateEmail,
                onChanged: (_) { setState(() { _step = 0; _ownsEmail = false;
                  _sendLinkMessage = null; _sendLinkSucceeded = false;
                  _verificationLinkMessage = null;
                  _verificationLinkController.clear(); }); },
                onFieldSubmitted: (_) => _continue(),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: p.primary,
                checkColor: Colors.white,
                value: _ownsEmail,
                onChanged: (value) => setState(() => _ownsEmail = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text('Saya pemilik email ini dan setuju mengirim alamat '
                  'email ke AM Prem Toolkit (layanan pihak ketiga).',
                  style: TextStyle(fontSize: 11, color: p.ink, height: 1.35)),
              ),
              const SizedBox(height: 10),
              _actionButton(_sendingLink ? 'MENGIRIM PERMINTAAN...' :
                'KIRIM LINK VERIFIKASI VIA API', Icons.send_rounded,
                _sendingLink ? null : _sendLinkViaApi),
              if (_sendingLink) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
              if (_sendLinkMessage != null) ...[
                const SizedBox(height: 12),
                Text(_sendLinkMessage!, style: TextStyle(
                  color: _sendLinkSucceeded ? p.ink : p.primary,
                  fontSize: 12, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 15),
              _outlineButton('LOGIN RESMI TANPA MENGIRIM EMAIL KE API',
                Icons.open_in_new_rounded, () => _openSafe(_loginHelp)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _continue,
                child: Text('Saya sudah meminta link dari aplikasi resmi',
                  style: TextStyle(color: p.ink, fontSize: 12)),
              ),
              if (_step >= 1) ...[
                const SizedBox(height: 18),
                Divider(color: p.ink.withOpacity(0.18)),
                const SizedBox(height: 9),
                Text('LANGKAH 2: VERIFIKASI LINK GMAIL',
                  style: TextStyle(color: p.ink, fontSize: 13,
                    fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _noticeCard(
                  Icons.info_outline_rounded, const Color(0xFFFFD86C),
                  'Buka Gmail atau folder spam. Temukan email Sign in to '
                  'Alight Creative, lalu salin tautan Sign in to Alight Creative.'),
                const SizedBox(height: 10),
                _noticeCard(
                  Icons.shield_outlined, const Color(0xFF8DDBF3),
                  'Magic link adalah akses masuk rahasia. AM PREM hanya '
                  'membukanya langsung di browser resmi, tanpa mengirim '
                  'link ke API pihak ketiga.'),
                const SizedBox(height: 10),
                _outlineButton('BUKA GMAIL', Icons.mark_email_read_outlined,
                  () => _openSafe(_gmailInbox)),
                const SizedBox(height: 17),
                Text('LINK VERIFIKASI DARI EMAIL',
                  style: TextStyle(color: p.ink, fontSize: 12.5,
                    fontWeight: FontWeight.w900)),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _verificationLinkController,
                  obscureText: !_verificationLinkVisible,
                  enableSuggestions: false,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  style: TextStyle(color: p.ink, fontSize: 12),
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.link_rounded, color: p.ink),
                    hintText: 'Tempel tautan dari email di sini',
                    hintStyle: TextStyle(color: p.ink.withOpacity(0.55),
                      fontSize: 11.5),
                    filled: true, fillColor: p.field,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 15, horizontal: 12),
                    border: _fieldBorder(), enabledBorder: _fieldBorder(),
                    focusedBorder: _fieldBorder(color: p.primary),
                    suffixIcon: IconButton(
                      icon: Icon(_verificationLinkVisible ?
                        Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: p.ink),
                      tooltip: _verificationLinkVisible ?
                        'Sembunyikan tautan' : 'Tampilkan tautan',
                      onPressed: () => setState(() =>
                        _verificationLinkVisible = !_verificationLinkVisible),
                    ),
                  ),
                  onChanged: (_) => setState(() =>
                      _verificationLinkMessage = null),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _outlineButton('TEMPEL LINK',
                    Icons.content_paste_rounded, _pasteVerificationLink)),
                  const SizedBox(width: 10),
                  Expanded(child: _outlineButton('HAPUS LINK',
                    Icons.delete_outline_rounded, () {
                      _verificationLinkController.clear();
                      setState(() => _verificationLinkMessage = null);
                    })),
                ]),
                const SizedBox(height: 12),
                _actionButton(
                  _openingVerificationLink ? 'MEMBUKA LINK...' :
                    'BUKA LINK VERIFIKASI RESMI',
                  Icons.open_in_browser_rounded,
                  _openingVerificationLink ? null :
                    _openOfficialVerificationLink),
                if (_verificationLinkMessage != null) ...[
                  const SizedBox(height: 11),
                  Text(_verificationLinkMessage!,
                    style: TextStyle(color: p.ink, fontSize: 11.5,
                      fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 14),
                _outlineButton('PANDUAN LOGIN RESMI',
                  Icons.help_outline_rounded, () => _openSafe(_loginHelp)),
                const SizedBox(height: 12),
                _actionButton('SAYA SUDAH VERIFIKASI',
                  Icons.check_circle_outline_rounded,
                  () => setState(() => _step = 2)),
              ],
              if (_step == 2) ...[
                const SizedBox(height: 18),
                Divider(color: p.ink.withOpacity(0.18)),
                const SizedBox(height: 8),
                Text('LANGKAH 3: SELESAI',
                  style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text('Anda telah menandai proses login selesai. '
                  'Periksa login dan keanggotaan di aplikasi Alight Motion. '
                  'Halaman ini tidak mengaktifkan lisensi premium.',
                  style: TextStyle(color: p.ink.withOpacity(0.85), fontSize: 12.5, height: 1.5)),
                const SizedBox(height: 12),
                _outlineButton('CEK STATUS AKUN (OPSIONAL)', Icons.verified_user_outlined,
                  () => _openSafe(_membershipHelp)),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _noticeCard(IconData icon, Color background, String content) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFF222222), width: 1.7),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(content,
          style: const TextStyle(color: Colors.white, fontSize: 11.5,
            height: 1.5, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  OutlineInputBorder _fieldBorder({Color? color}) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color ?? p.ink, width: 2.4),
  );

  Widget _actionButton(String title, IconData icon, VoidCallback? onTap) {
    return Container(
      decoration: BoxDecoration(
        color: p.primary, borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.ink, width: 2.7),
        boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 17),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: Colors.white, size: 21),
              const SizedBox(width: 9),
              Flexible(child: Text(title, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _outlineButton(String text, IconData icon, VoidCallback action) {
    return OutlinedButton.icon(
      onPressed: action,
      icon: Icon(icon, color: p.ink, size: 17),
      label: Text(text, style: TextStyle(color: p.ink, fontWeight: FontWeight.w900, fontSize: 11)),
      style: OutlinedButton.styleFrom(
        backgroundColor: p.soft,
        side: BorderSide(color: p.ink, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      ),
    );
  }

  Widget _statusCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: p.soft, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.badge, width: 1.7),
      ),
      child: Row(children: [
        Container(
          width: 33, height: 33,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: p.badge.withOpacity(0.25), shape: BoxShape.circle),
          child: Icon(_stats == null ? Icons.info_outline_rounded : Icons.circle,
            color: _stats == null ? p.ink : const Color(0xFF00BD6E), size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('STATUS API PUBLIK', style: TextStyle(
            color: p.ink, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 3),
          Text(_fetchingStats ? 'Memeriksa...' : (_statsError ??
            (_stats == null ? 'Belum ada data' :
              'Statistik: ${_stats!.today} hari ini · ${_stats!.total} total')),
            style: TextStyle(color: p.ink, fontSize: 12)),
          const SizedBox(height: 2),
          Text('Bukan status premium akun',
            style: TextStyle(color: p.ink.withOpacity(0.65), fontSize: 10)),
        ])),
        IconButton(onPressed: _fetchingStats ? null : _refreshStats,
          tooltip: 'Segarkan statistik',
          icon: Icon(Icons.refresh_rounded, color: p.ink)),
      ]),
    );
  }

  Widget _benefitCards() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          Container(height: 22, width: 5,
            decoration: BoxDecoration(color: p.primary, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 9),
          Expanded(child: Text('FITUR ALIGHT MOTION',
            style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic))),
        ]),
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: _feature(Icons.high_quality_rounded, 'EXPORT VIDEO',
          'Kualitas ekspor tersedia sesuai versi dan paket Anda.', p.accent)),
        const SizedBox(width: 12),
        Expanded(child: _feature(Icons.water_drop_outlined, 'WATERMARK',
          'Penghapusan watermark bergantung langganan resmi.', p.badge)),
      ]),
    ]);
  }

  Widget _feature(IconData icon, String title, String desc, Color color) {
    return _comicCard(
      padding: const EdgeInsets.all(13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 27),
        const SizedBox(height: 12),
        Text(title, style: TextStyle(color: p.ink, fontSize: 12,
          fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(desc, style: TextStyle(color: p.ink.withOpacity(0.75),
          height: 1.4, fontSize: 10.5)),
      ]),
    );
  }

  Widget _privacyNotice() {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.lock_outline_rounded, color: p.ink.withOpacity(0.8), size: 18),
      const SizedBox(width: 8),
      Expanded(child: Text(
        'Privasi: bila menekan Kirim Link via API, alamat email Anda '
        'dikirim ke layanan pihak ketiga am.noxxyrorr.biz.id. '
        'Jika menempel magic link, tautan hanya dibuka melalui browser dan tidak dikirim ke server toolkit. '
        'Verifikasi dilakukan sendiri dalam aplikasi Alight Motion. '
        'Layanan ini bukan jaminan aktivasi premium.',
        style: TextStyle(fontSize: 11, color: p.ink.withOpacity(0.78), height: 1.5))),
    ]);
  }
}
