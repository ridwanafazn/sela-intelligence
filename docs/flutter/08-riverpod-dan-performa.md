# Riverpod dan performa: definisi selesai, status, angka

Dimulai 2026-12-09. Rilis berikutnya (1.6.4 atau lebih) **menunggu semua baris
Riverpod di bawah berstatus selesai**. Tidak ada kenaikan versi, rilis, atau
deploy sebelum itu. Syarat itu terpenuhi dan 1.6.4 terbit 2026-12-09.

**Status 2026-12-09: semua 20 baris selesai dan dirilis sebagai 1.6.4** (atas
"ya" pemilik, kode `0377709`).

## Definisi "Riverpod tuntas"

Bukan jumlah `setState`. Memindahkan `TextEditingController`, fokus, scroll,
animasi, atau flag `_loading` satu tombol ke provider justru salah. Tuntas
berarti:

1. Tidak ada layar yang memanggil repositori langsung. Data dari server atau
   penyimpanan lokal dan logika bisnisnya hidup di `Notifier` atau
   `AsyncNotifier`.
2. Provider yang menyimpan data per akun memakai `autoDispose` (atau
   di-invalidate saat keluar atau ganti akun), dan yang per id memakai
   `family`. Akun B tidak pernah melihat data akun A (aturan F29 dan komentar di
   `journalListProvider`).
3. `setState` hanya untuk keadaan UI lokal: controller teks, fokus, scroll,
   animasi, pilihan sementara, flag satu tombol.
4. Tiap layar yang dimigrasi punya tes unit untuk controller-nya (pola
   `journal_list_controller_test`), dan tes widget lama tetap hijau tanpa diubah.
5. Satu tes pergantian akun (A lalu B) membuktikan data A tidak bocor ke B.

## Aturan kerja

- Satu commit per layar, perilaku dan tampilan tidak berubah.
- Urutan: layar kecil dan berisiko rendah dulu, Companion sesudahnya, editor
  jurnal terakhir (autosave adalah jalur kehilangan data: teks draf tetap di
  widget, `router_and_autosave_test` tetap hijau).
- Companion wajib mempertahankan: kunci idempotensi saat kirim ulang,
  `expireSession` pada 401, dialog `CONSENT_REQUIRED`, gulir ke awal balasan
  baru (F13).
- Tanpa kenaikan versi, rilis, atau deploy. Tanpa memasang build tak terbit di
  HP pemilik tanpa izin.

## Status per layar

| # | Layar atau berkas | Memanggil repositori langsung sekarang | Status |
|---|---|---|---|
| 1 | Insight: daftar dan buat (`insights_screen`) | tidak lagi (`insights_controller`, 11 tes) | selesai |
| 2 | Insight: detail (`insight_detail_screen`) | tidak lagi (`insight_detail_controller`, 8 tes) | selesai |
| 3 | Insight: jadwal (`insight_schedule_screen`) | tidak lagi (`insight_schedule_controller`, 8 tes) | selesai |
| 4 | Pencarian (`search_screen`) | tidak lagi (`search_screen_controller`, 10 tes + 1 tes layar) | selesai |
| 5 | Privasi (`privacy_screen`) | tidak lagi (`privacy_controller`, 6 tes) | selesai |
| 6 | Memory: detail (`memory_detail_screen`) | tidak lagi (`memory_detail_controller`, 7 tes) | selesai |
| 7 | Memory: graf (`memory_graph_screen`) | tidak lagi (`memory_graph_controller`, 3 tes) | selesai |
| 8 | Tema: detail (`theme_detail_screen`) | tidak lagi (`theme_detail_controller`, 11 tes) | selesai |
| 9 | Sesi dan perangkat (`sessions_screen`) | tidak lagi (`sessions_controller`, 5 tes) | selesai |
| 10 | Lupa password (`forgot_password_screen`) | tidak lagi (lewat `AuthController`; flag tombol tetap lokal) | selesai |
| 11 | Profil (`profile_screen`, `profile_edit_screen`) | tidak lagi (`entitlementProvider`, `exportDataProvider`, 3 tes) | selesai |
| 12 | Jurnal: detail (`journal_detail_screen`) | tidak lagi (`journal_detail_controller`, 9 tes) | selesai |
| 13 | Jurnal: analisis (`journal_analysis_screen`) | tidak lagi (`journal_analysis_controller`, 8 tes) | selesai |
| 14 | Jurnal: kalender dan tempel (`journal_calendar_screen`, `journal_paste_screen`) | tidak lagi (`journalMonthProvider`, `savePastedEntryProvider`, 5 tes) | selesai |
| 15 | Jurnal: beranda (`journal_list_screen`) | tidak lagi (`journalListProvider`, `homeThemesProvider`, 9 tes) | selesai |
| 16 | Companion (`companion_screen`) | tidak lagi (`companion_controller`, 16 tes; kunci idempotensi, scroll ke balasan baru dan dialog persetujuan tetap) | selesai |
| 17 | Jurnal: editor (`journal_editor_screen`) | tidak lagi (`journal_editor_controller`, 7 tes; teks, timer autosimpan dan status simpan tetap di widget) | selesai |
| 18 | Daftar dan masuk (`register_screen`, `login_screen`) | tidak lagi (lewat `AuthController` dan `saveConsentProvider`) | selesai |
| 19 | Pelacak (controller sudah ada) | tidak | selesai |
| 20 | Daftar memory (controller sudah ada) | tidak | selesai |

## Performa dan efisiensi

| # | Pekerjaan | Status |
|---|---|---|
| P1 | Ukur dasar di A35 (start dingin, memori) sebelum mengubah apa pun | selesai: start dingin 351 sampai 883 ms (5 kali, rata-rata sekitar 630 ms), PSS 129 MB. Jank belum diukur karena butuh aplikasi terbuka (PIN) |
| P2 | APK: buang `x86_64`, bangun dengan `--target-platform android-arm,android-arm64` | selesai: 78,9 MB menjadi 50,6 MB (turun 36%; APK 1.6.4 yang terbit: 78.918.127 menjadi 50.563.918 byte). Catatan awal menulis 48,2 MB dan 39% karena membandingkan MB desimal dengan MiB milik Flutter. `abiFilters` saja tidak berfungsi (ditimpa plugin Flutter); yang bekerja adalah flag build ditambah `packaging.jniLibs.excludes` di `build.gradle.kts` |
| P3 | `.select` di setiap watcher yang hanya membaca satu field | selesai: daftar jurnal di beranda hanya dibangun ulang saat ringkasan tema atau jendelanya berubah. Watcher lain memakai hampir seluruh field-nya, jadi `.select` tidak menghemat apa pun di sana |
| P4 | `const` dan lint terkait, `RepaintBoundary` dan `shouldRepaint` pada kanvas graf | selesai: `flutter analyze` bersih dengan lint `prefer_const`; kanvas graf dibungkus `RepaintBoundary`, `shouldRepaint` sudah membandingkan sisi. Layout graf tidak di-memo: ia hanya dihitung saat state berubah, bukan saat digeser |
| P5 | Ukur ulang dan bandingkan | selesai (A35, `install -r`, kunci sama): start dingin 1211 (pertama setelah pasang), 635, 432, 410, 548 ms, median 548 dibanding 643 sebelumnya, selisihnya masih dalam derau. PSS 149 MB dibanding 129 MB: tidak sebanding, keadaan aplikasi saat ukur tidak sama (belum dibuka dengan PIN). Migrasi Riverpod tidak dimaksudkan mempercepat; yang nyata hanya APK 50,6 MB (48,2 MiB) |
| P6 | Server: tinjau query dan indeks pada endpoint panas | nanti (di luar tahap ini) |

Di luar cakupan: memperbarui 23 paket yang punya versi lebih baru (perubahan
terpisah yang berisiko).
