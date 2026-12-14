import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../api_config.dart';
import '../../app_version.dart';

/// Update notice behaviour:
///  • isMandatory == true  → barrierDismissible: false, tombol "Lewati" DISEMBUNYIKAN.
///  • isBeta      == true  → label "[BETA]" muncul, tombol "Lewati" tetap ada.
///  • biasa                → tombol "Lewati" tetap ada (perilaku semula).
class XonxyAppUpdate {
  /// '1.0.0' is displayed as '1.0', while '1.0.1' remains '1.0.1'.
  static String formatVersion(String version) {
    final v = version.split('+').first;
    final p = v.split('.');
    return p.length == 3 && p.last == '0' ? '${p[0]}.${p[1]}' : v;
  }

  static String effectiveInstalledVersion(String libVersion, String apkVersion) {
    return newerThan(apkVersion, libVersion) ? apkVersion : libVersion;
  }

  static Future<String> currentVersion() async {
    try {
      final package = await PackageInfo.fromPlatform();
      final fromApk = package.version.trim();
      if (fromApk.isEmpty) return XonxyAppVersion.current;
      return effectiveInstalledVersion(XonxyAppVersion.current, fromApk);
    } catch (_) {
      return XonxyAppVersion.current;
    }
  }

  static List<int> _parts(String value) {
    final cleaned = value.split('+').first.replaceFirst(RegExp(r'^v', caseSensitive: false), '');
    final parts = cleaned.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    while (parts.length < 3) { parts.add(0); }
    return parts.take(3).toList();
  }

  static bool newerThan(String latest, String installed) {
    final a = _parts(latest);
    final b = _parts(installed);
    for (var i = 0; i < 3; i++) {
      if (a[i] > b[i]) return true;
      if (a[i] < b[i]) return false;
    }
    return false;
  }

  static Future<void> showIfNeeded(BuildContext context) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/app-update'),
          headers: const {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return;
      final json = jsonDecode(response.body);
      if (json is! Map || json['enabled'] != true) return;

      final installedVersion = await currentVersion();
      final latest = (json['latestVersion'] ?? '').toString().trim();
      final download = (json['downloadUrl'] ?? '').toString().trim();
      final url = Uri.tryParse(download);
      if (url == null || url.scheme != 'https' || url.host.isEmpty) return;
      if (!newerThan(latest, installedVersion) || !context.mounted) return;

      final notes       = (json['changelog'] ?? '').toString();
      final isMandatory = json['isMandatory'] == true;
      // isBeta is ignored when isMandatory is true (API already enforces this,
      // but guard on the client side too).
      final isBeta      = !isMandatory && json['isBeta'] == true;

      await showDialog<void>(
        context: context,
        // Mandatory: cannot dismiss by tapping outside the dialog.
        barrierDismissible: !isMandatory,
        builder: (dialogContext) => _UpdateNotice(
          currentVersion: installedVersion,
          targetVersion: latest,
          changelog: notes,
          downloadUrl: url,
          isMandatory: isMandatory,
          isBeta: isBeta,
        ),
      );
    } catch (e) {
      debugPrint('[X-ONXY UPDATE] Check skipped: $e');
    }
  }
}

class _UpdateNotice extends StatelessWidget {
  const _UpdateNotice({
    required this.currentVersion,
    required this.targetVersion,
    required this.changelog,
    required this.downloadUrl,
    required this.isMandatory,
    required this.isBeta,
  });
  final String currentVersion;
  final String targetVersion;
  final String changelog;
  final Uri downloadUrl;
  final bool isMandatory;
  final bool isBeta;

  @override
  Widget build(BuildContext context) {
    const bg    = Color(0xFF0C111C);
    const panel = Color(0xFF171F2D);
    const blue  = Color(0xFF368CEB);
    const muted = Color(0xFFAFBDD0);
    const border = Color(0xFF344258);

    // Mandatory → red accent; Beta → amber accent; default → blue
    final Color accentColor = isMandatory
        ? const Color(0xFFE05252)
        : isBeta
            ? const Color(0xFFF5A623)
            : blue;

    final width  = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    // ── Title & sub-label ────────────────────────────────────────────────────
    final String dialogTitle = isMandatory
        ? 'UPDATE WAJIB X-ONXY'
        : isBeta
            ? 'UPDATE BETA X-ONXY'
            : 'UPDATE X-ONXY TERSEDIA';

    final String dialogSubtitle = isMandatory
        ? 'Versi ini wajib diperbarui untuk melanjutkan. Tekan tombol di bawah untuk mengunduh.'
        : isBeta
            ? 'Versi beta tersedia. Kamu bisa mencoba versi ini atau melewatinya.'
            : 'Versi baru telah dirilis. Kamu bisa update sekarang atau lanjut memakai versi ini.';

    // ── Type badge ────────────────────────────────────────────────────────────
    Widget? typeBadge;
    if (isMandatory || isBeta) {
      typeBadge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: accentColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accentColor.withOpacity(0.55)),
        ),
        child: Text(
          isMandatory ? '⚠ WAJIB' : '🧪 BETA',
          style: TextStyle(
            color: accentColor,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
          ),
        ),
      );
    }

    return Dialog(
      backgroundColor: bg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: isMandatory ? accentColor.withOpacity(0.6) : border, width: 1.2),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 440, maxHeight: height * 0.90),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: width < 355 ? 15 : 22, vertical: 22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // ── Icon ──────────────────────────────────────────────────────────
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.17), shape: BoxShape.circle,
                border: Border.all(color: accentColor.withOpacity(0.6), width: 2),
              ),
              child: Icon(
                isMandatory ? Icons.system_update_rounded : Icons.system_update_alt_rounded,
                color: accentColor, size: 38,
              ),
            ),
            const SizedBox(height: 12),

            // ── Type badge (Mandatory / Beta) ─────────────────────────────────
            if (typeBadge != null) ...[typeBadge, const SizedBox(height: 10)],

            // ── Title ─────────────────────────────────────────────────────────
            Text(dialogTitle, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            Text(dialogSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 12.5, height: 1.55)),
            const SizedBox(height: 16),

            // ── Version badges ────────────────────────────────────────────────
            Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10, runSpacing: 8, children: [
                _versionBadge('v${XonxyAppUpdate.formatVersion(currentVersion)}', Colors.white70),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white70, size: 21),
                _versionBadge('v${XonxyAppUpdate.formatVersion(targetVersion)}', const Color(0xFF70C1FF)),
              ]),
            const SizedBox(height: 19),

            // ── Changelog ─────────────────────────────────────────────────────
            Flexible(child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const Row(children: [
                  Icon(Icons.new_releases_outlined, size: 17, color: Color(0xFF70C1FF)),
                  SizedBox(width: 8),
                  Text('CATATAN RILIS', style: TextStyle(color: muted, letterSpacing: 1.3,
                    fontSize: 11.5, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 12),
                Flexible(child: SingleChildScrollView(child: Text(
                  changelog.isEmpty ? 'Peningkatan dan perbaikan sistem X-ONXY.' : changelog,
                  style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.6),
                ))),
              ]),
            )),
            const SizedBox(height: 18),

            // ── Update button ─────────────────────────────────────────────────
            SizedBox(width: double.infinity, height: 49, child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              icon: const Icon(Icons.download_rounded),
              label: const Text('UPDATE SEKARANG', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              onPressed: () async {
                final opened = await launchUrl(downloadUrl, mode: LaunchMode.externalApplication);
                if (!opened && context.mounted) {
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
                    content: Text('Link unduhan tidak bisa dibuka. Silakan coba lagi.'),
                  ));
                }
              },
            )),

            // ── Skip button — hidden when isMandatory ─────────────────────────
            if (!isMandatory) ...[
              const SizedBox(height: 9),
              SizedBox(width: double.infinity, height: 45, child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white70,
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                label: const Text('LEWATI · LANJUTKAN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                onPressed: () => Navigator.of(context).pop(),
              )),
            ],

            const SizedBox(height: 9),
            Text(
              isMandatory
                  ? 'Update ini wajib. Aplikasi tidak dapat digunakan sebelum diperbarui.'
                  : 'Pemberitahuan muncul lagi pada login berikutnya sampai APK diperbarui.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isMandatory ? accentColor.withOpacity(0.85) : muted,
                fontSize: 10.2,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _versionBadge(String version, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
    decoration: BoxDecoration(color: const Color(0xFF202A39),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: const Color(0xFF46546B))),
    child: Text(version, style: TextStyle(color: color, fontWeight: FontWeight.w900)),
  );
}
