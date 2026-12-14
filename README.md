<<<<<<< HEAD

<div align="center">

# 𒑡 ONXY PROJECT

**Innovation • Technology • Development**

![Project](https://img.shields.io/badge/PROJECT-ONXY-black?style=for-the-badge)
![Developer](https://img.shields.io/badge/DEVELOPER-ARMUFA-purple?style=for-the-badge)
![Status](https://img.shields.io/badge/STATUS-ACTIVE-green?style=for-the-badge)

</div>

---

## About ONXY

ONXY is an independent software development project focused on modern applications, artificial intelligence, automation, and digital innovation.

## Download

Download the latest available version through the Releases section of this repository.

## Developer

- Name: Armufa
- Project: ONXY
- Platform: GitHub

---

<div align="center">

**POWERED BY ONXY PROJECT**

© 2026 ONXY

</div>
=======
# X-ONXY — Flutter Source

Paket source-code lengkap aplikasi X-ONXY (Flutter).

## Pembaruan Story
- Satu akun memiliki satu lingkaran Story, tidak terpisah meskipun upload beberapa kali.
- Story dalam satu grup dibuka berurutan (lama → terbaru) dengan swipe kiri/kanan atau ketuk sisi layar.
- Setiap slide mempertahankan like, komentar, jumlah penonton, dan hapus Story sendiri.
- Urutan grup mengikuti Story terbaru milik setiap pengguna.
- Story tetap berasal dari API server yang telah ada (`/api/stories`). Backend perlu mengembalikan semua Story aktif per user agar seluruhnya bisa tampil.

## Build
Gunakan Flutter dengan dependensi sesuai `pubspec.yaml`:
```
flutter pub get
flutter analyze
flutter build apk --release
```

Aplikasi ini menggunakan API eksternal yang belum disertakan dalam ZIP. Story membutuhkan endpoint yang sudah dipakai versi sebelumnya.

Catatan: SDK Flutter tidak tersedia di lingkungan pengemasan sehingga build APK dan `flutter test` perlu dijalankan pada PC/panel Flutter.

## Font UI
Berkas font bawaan tidak disertakan dalam arsip distribusi. Tampilan akan menggunakan font fallback perangkat. Jika memiliki hak untuk menggunakan font dari proyek asli, cukup jalankan `python restore_fonts_from_original.py "BASE X-ONXY V2.zip"` di folder proyek (sesuaikan path ZIP asli). Script menyalin font dari ZIP milik Anda dan memulihkan deklarasi `fonts:` pada `pubspec.yaml`.
>>>>>>> d5a9e1e (auto: publish ONYXLINKAPK @ 2026-12-14 19:39:10)
