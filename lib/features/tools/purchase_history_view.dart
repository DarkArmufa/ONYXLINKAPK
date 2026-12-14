import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/purchase_history.dart';
import '../../core/theme/app_theme.dart';

/// Daftar riwayat pembelian (Nokos / SMM) yang bertahan setelah aplikasi
/// ditutup. Setiap baris punya tombol salin untuk nomor dan kode OTP.
class PurchaseHistoryView extends StatelessWidget {
  final String kind; // 'nokos' | 'smm'
  final List<PurchaseEntry> entries;
  final VoidCallback? onClear;
  final ValueChanged<PurchaseEntry>? onDelete;
  final bool busy;

  const PurchaseHistoryView({
    super.key,
    required this.kind,
    required this.entries,
    this.onClear,
    this.onDelete,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppThemeController.current;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.history_rounded, color: t.primary, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Riwayat Pembelian',
                style: TextStyle(
                    color: t.text, fontSize: 17, fontWeight: FontWeight.bold)),
          ),
          if (entries.isNotEmpty && onClear != null)
            IconButton(
              tooltip: 'Hapus semua riwayat',
              onPressed: busy ? null : onClear,
              icon: Icon(Icons.delete_sweep_outlined,
                  color: t.accentRed, size: 22),
            ),
        ]),
        const SizedBox(height: 4),
        Text('Nomor & kode OTP tetap tersimpan walau aplikasi ditutup.',
            style: TextStyle(color: t.muted, fontSize: 12)),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('Belum ada riwayat.',
                style: TextStyle(color: t.muted, fontSize: 13)),
          )
        else
          for (final e in entries) _item(context, t, e),
      ]),
    );
  }

  Widget _item(BuildContext context, dynamic t, PurchaseEntry e) {
    final otpLabel = e.otpReady ? e.otp : (e.otp.isNotEmpty ? e.otp : '-');
    final isSmm = e.kind == 'smm';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              e.title.isNotEmpty
                  ? e.title
                  : (isSmm ? 'Order SMM' : 'Order Nokos'),
              style: TextStyle(
                  color: t.text, fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          _badge(t, e.status),
          if (onDelete != null)
            InkWell(
              onTap: busy ? null : () => onDelete!(e),
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.close_rounded, color: t.muted, size: 18),
              ),
            ),
        ]),
        if (e.note.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(e.note, style: TextStyle(color: t.muted, fontSize: 11)),
        ],
        const SizedBox(height: 8),
        if (e.number.isNotEmpty)
          _copyRow(context, t, 'Nomor', e.number, mono: true, strong: true),
        if (isSmm && e.target.isNotEmpty)
          _copyRow(context, t, 'Target', e.target, mono: true),
        if (isSmm && e.quantity.isNotEmpty)
          Text('Quantity: ${e.quantity}',
              style: TextStyle(color: t.muted, fontSize: 12)),
        if (!isSmm)
          _copyRow(context, t, 'Kode', otpLabel,
              mono: true, strong: e.otpReady),
        const SizedBox(height: 6),
        Row(children: [
          if (e.price.isNotEmpty)
            Text('Rp${_formatPrice(e.price)}',
                style: TextStyle(color: t.muted, fontSize: 12)),
          const Spacer(),
          Text(_formatDate(e.createdAt),
              style: TextStyle(color: t.muted, fontSize: 11)),
        ]),
      ]),
    );
  }

  Widget _copyRow(BuildContext context, dynamic t, String label, String value,
      {bool mono = false, bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        SizedBox(
            width: 58,
            child: Text(label, style: TextStyle(color: t.muted, fontSize: 12))),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: strong ? t.primary : t.text,
              fontSize: strong ? 16 : 13,
              fontWeight: strong ? FontWeight.bold : FontWeight.normal,
              fontFamily: mono ? 'monospace' : null,
            ),
          ),
        ),
        _copyButton(context, t, value),
      ]),
    );
  }

  Widget _copyButton(BuildContext context, dynamic t, String value) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: value.isEmpty
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('Disalin: $value')));
              }
            },
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(Icons.copy_rounded, color: t.primary, size: 17),
      ),
    );
  }

  Widget _badge(dynamic t, String status) {
    final s = status.toLowerCase();
    Color c = t.muted;
    if (s == 'success' || s == 'completed') {
      c = const Color(0xFF27AE60);
    } else if (s == 'pending' || s == 'processing') {
      c = const Color(0xFFF39C12);
    } else if (s == 'canceled' || s == 'failed') {
      c = t.accentRed;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: c.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
      child: Text(status.isEmpty ? 'pending' : status.toUpperCase(),
          style:
              TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  String _formatPrice(String raw) {
    final n = int.tryParse(raw) ?? 0;
    return n
        .toString()
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  }

  String _formatDate(int ms) {
    if (ms <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}
