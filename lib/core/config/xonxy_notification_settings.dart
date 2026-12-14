import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';
import '../services/xonxy_notification_service.dart';

/// Open from the existing in-app notification page.
void showXonxyNotificationSettings(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppThemeController.current.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => const _NotificationSettingsSheet(),
  );
}

class _NotificationSettingsSheet extends StatelessWidget {
  const _NotificationSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final notifier = XonxyNotificationService.instance;
    return ValueListenableBuilder<int>(
      valueListenable: notifier.changes,
      builder: (context, _, __) {
        final theme = AppThemeController.current;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [theme.primary, theme.secondary]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.notifications_active_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Notifikasi X-ONXY', style: TextStyle(
                              color: theme.text, fontSize: 18,
                              fontWeight: FontWeight.w900, fontFamily: 'Astral',
                            )),
                            const SizedBox(height: 4),
                            Text('Atur pemberitahuan aplikasi', style: TextStyle(
                              color: theme.muted, fontSize: 12,
                              fontFamily: 'Astral',
                            )),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _settingCard(
                    theme: theme,
                    icon: Icons.notifications_rounded,
                    label: 'Aktifkan notifikasi',
                    subtitle: notifier.permissionGranted
                        ? 'Izin perangkat diberikan'
                        : 'Ketuk untuk meminta izin perangkat',
                    value: notifier.enabled,
                    onChanged: (value) async {
                      final ok = await notifier.setEnabled(value);
                      if (!context.mounted) return;
                      if (!ok) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Izin notifikasi belum diberikan. Aktifkan melalui Pengaturan Android.'),
                        ));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _settingCard(
                    theme: theme,
                    icon: Icons.system_update_rounded,
                    label: 'Update aplikasi',
                    subtitle: 'Informasi versi dan pembaruan',
                    value: notifier.updates,
                    enabled: notifier.enabled,
                    onChanged: (value) => notifier.updateCategories(update: value),
                  ),
                  const SizedBox(height: 10),
                  _settingCard(
                    theme: theme,
                    icon: Icons.campaign_rounded,
                    label: 'Pengumuman',
                    subtitle: 'Informasi dari developer dan admin',
                    value: notifier.announcements,
                    enabled: notifier.enabled,
                    onChanged: (value) => notifier.updateCategories(announcement: value),
                  ),
                  const SizedBox(height: 10),
                  _settingCard(
                    theme: theme,
                    icon: Icons.mark_chat_unread_rounded,
                    label: 'Chat private',
                    subtitle: 'Pesan baru saat aplikasi sedang aktif',
                    value: notifier.privateChat,
                    enabled: notifier.enabled,
                    onChanged: (value) => notifier.updateCategories(chat: value),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.primary,
                            side: BorderSide(color: theme.border),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () async {
                            if (!notifier.enabled) return;
                            await notifier.test();
                          },
                          icon: const Icon(Icons.notifications_none_rounded),
                          label: const Text('Tes Notifikasi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.text,
                            side: BorderSide(color: theme.border),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => openAppSettings(),
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Izin Android'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Notifikasi saat ini diperiksa ketika aplikasi terbuka. '
                    'Agar pesan tetap masuk ketika APK ditutup, backend perlu '
                    'mengirim push notification (Firebase/APNs).',
                    style: TextStyle(color: theme.muted, fontSize: 11, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _settingCard({
    required AppThemePreset theme,
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: enabled ? theme.primary : theme.muted, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(
                  color: theme.text, fontSize: 13,
                  fontWeight: FontWeight.w800, fontFamily: 'Astral',
                )),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(
                  color: theme.muted, fontSize: 10.5, fontFamily: 'Astral',
                )),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeColor: theme.primary,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}
