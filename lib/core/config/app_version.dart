/// Versi aplikasi X-ONXY yang dibundel ke APK.
/// Samakan nilai current dengan "version" pada pubspec.yaml.
/// Naikkan buildNumber setiap APK baru supaya Android mengizinkan upgrade.
/// Notifikasi update hanya muncul ketika versi API > versi aplikasi.
class XonxyAppVersion {
  XonxyAppVersion._();

  static const String current = '3.1.6';
  static const int buildNumber = 15;
}
