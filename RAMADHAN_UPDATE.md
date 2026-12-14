# X-ONXY · Ramadhan Motion Edition

- `assets/image/ramadhan.jpg` — banner 1280 × 720 (JPG).
- `assets/videos/ramadhan.mp4` — video 540 × 960, H.264, 24 fps, 6 detik, tanpa audio, looping.
- Kedua aset sudah terdaftar di pubspec.yaml. Ganti file di lokasi yang sama untuk memakai desain lain.
- Tema Ramadan tetap default instalasi baru. Pilihan tema yang sudah tersimpan tetap dihormati; gunakan menu TEMA untuk memilih/reset Ramadan.
- Background video menggunakan controller yang sama seperti tema Naruto, dengan key berbeda dan fallback ilustrasi jika gagal load. Video berhenti ketika aplikasi tidak aktif.
- Efek visual sentuhan, slide/fade MaterialPageRoute dan perpindahan tab dashboard. Tema lain tetap tersedia.
- Perubahan hanya pada presentasi; logika API, akun, dan fitur lain tidak diubah.

## Build
Jalankan `flutter pub get`, `flutter analyze`, lalu `flutter build apk --release` pada lingkungan Flutter Android yang sudah dikonfigurasi. Validasi ZIP, referensi aset, dan decoding MP4 dilakukan; build Flutter belum diuji karena SDK Flutter tidak tersedia di lingkungan pembuatan.
