# Checklist sebelum SELA dibuka untuk publik

Dibuat 2026-12-09. File ini untuk Anda review dan perbarui. Isi kolom **Status**
dengan: `belum`, `berjalan`, `selesai`, `ditolak`, atau `dilewati`. Isi
**Tanggal** dan **Oleh** saat mengubah status.

Rilis saat ini: v1.6.4 (beta tertutup, terbit 2026-12-09; berisi F13, F4, migrasi Riverpod 20 dari 20 layar, APK 50,6 MB, dan insight yang membaca pelacak). Server di VPS: image dari `8fc4494`, pintu persetujuan menyala dan `insight/v4` aktif (di-deploy 2026-12-09).

## A. Tinjauan sumber krisis (tugas 3)

File: `C:\Users\Ridwan\Git-v2\sela-server\internal\platform\safety\resources.json`

Flag `reviewed` hanya memunculkan peringatan di log saat server menyala dan tidak
mengubah perilaku lain. Jadi yang dinilai adalah kebenaran isinya. Claude tidak
menyatakan nomor di bawah benar; peninjau yang mengonfirmasi dari sumber resmi.

| # | Yang dicek | Nilai di file | Sumber untuk konfirmasi | Status | Tanggal | Oleh | Catatan |
|---|---|---|---|---|---|---|---|
| A1 | Nomor darurat Indonesia | `112 atau 119` | Kemkominfo atau layanan darurat setempat | selesai | 2026-12-09 | Anda | Dicek dari sumber, `true` |
| A2 | SEJIWA, layanan konseling | `119 ekstensi 8` | Situs Kementerian Kesehatan atau pengumuman layanan 119 | selesai | 2026-12-09 | Anda | Dicek dari sumber, `true` |
| A3 | Into The Light Indonesia | `https://www.intothelightid.org` | Buka tautan, cek deskripsi masih sesuai | selesai | 2026-12-09 | Anda | Dicek dari sumber, `true` |
| A4 | Entri `en-US` (988) | `call or text 988` | Direktori 988 Lifeline resmi. Hanya bila ada pengguna AS | selesai | 2026-12-09 | Anda | Dicek dari sumber, `true` |
| A5 | Entri `en` dan `default` | `findahelpline.com` | Buka tautan. Hanya bila ada pengguna di luar Indonesia | dilewati | 2026-12-09 | Anda | Anda memutuskan melewatinya. Hanya perlu bila ada pengguna di luar Indonesia; log awal server masih memperingatkan `en` dan `default` |
| A6 | Set `reviewed: true`, tulis peninjau dan tanggal di `notes` tiap locale yang ditinjau | | | selesai | 2026-12-09 | Claude | `id-ID` dan `en-US`, commit `a6dbc9e` |
| A7 | Deploy ulang server | | Ikut deploy B5 | selesai | 2026-12-09 | Claude | Log awal kini hanya memperingatkan `en` dan `default` |

## B. F24: persetujuan usia dan syarat (tugas 4)

Kodenya selesai 2026-12-09 (server `6becee9`, aplikasi `67ef879`), diuji di
browser dengan server lokal, dirilis di 1.6.3, dan sudah di-deploy.

| # | Keputusan atau pekerjaan | Pilihan | Status | Tanggal | Oleh | Keputusan |
|---|---|---|---|---|---|---|
| B1 | Usia minimum | 18 (sesuai kotak "dewasa" sekarang), atau lain | selesai | 2026-12-09 | Anda | 17 tahun |
| B2 | Teks syarat dan privasi final | Versi sekarang `2026-11-21`. Perlu teks final dan idealnya ditinjau pihak hukum | selesai | 2026-12-09 | Anda | Teks sementara dari Claude sudah Anda cek dan setujui. Sejak 1.6.4 dialog tidak lagi bertuliskan "belum ditinjau pihak hukum" (rekomendasi Claude, Anda setuju 2026-12-09); baris terakhirnya kini "Ini ringkasan sementara. Kalau isinya berubah, kamu akan diminta setuju lagi." Tinjauan pihak hukum tetap tercatat di G1 |
| B3 | Blokir fitur AI di server tanpa persetujuan | Ya (disarankan), atau hanya di aplikasi | selesai | 2026-12-09 | Anda | Ya, di server |
| B4 | Kode: tanya saat daftar, blokir di server | Dikerjakan Claude | selesai | 2026-12-09 | Claude | Daftar, kartu di beranda, dialog saat Companion ditolak. Insight dan analisis jurnal juga membuka dialog |
| B5 | Nyalakan pintu di server (`REQUIRE_CONSENT_FOR_AI=true`) | 1.6.3 sudah terbit. Tinggal: pasang di HP Anda, lalu minta Claude deploy server (butuh izin Anda) | selesai | 2026-12-09 | Claude | Di-deploy atas izin Anda. Sehat, tanpa galat. Cabut: `REQUIRE_CONSENT_FOR_AI=false` |

## C. F29: kehilangan tulisan offline (temuan tambahan, prioritas Tinggi)

Layar yang mendapat galat "tidak terautentikasi" memanggil `logout()` dan
menghapus penyimpanan lokal. Tulisan offline yang melewati masa refresh token
bisa hilang saat sinkron pertama. Belum ada di rekap sebelumnya.

| # | Pekerjaan | Status | Tanggal | Oleh | Catatan |
|---|---|---|---|---|---|
| C1 | Setujui Claude memperbaikinya (jangan hapus data yang belum terkirim) | selesai | 2026-12-09 | Claude | Commit `b3bdbec`, dengan tes. Sisa: masuk ke akun lain membuang tulisan belum terkirim akun sebelumnya |

## D. Rapikan lingkungan (tugas 5)

| # | Pekerjaan | Perintah | Status | Tanggal | Oleh |
|---|---|---|---|---|---|
| D1 | Matikan Postgres lokal | `cd C:\Users\Ridwan\Git-v2\sela-server; docker compose down` | selesai | 2026-12-09 | Claude |
| D2 | Lihat cabang yang sudah tergabung | `git branch --merged main` | selesai | 2026-12-09 | Claude |
| D3 | Hapus cabang lama | `git branch -d feat/tracker fix/f18-memory-409 test/live-habit-eval` | selesai | 2026-12-09 | Claude, hanya yang sudah tergabung. Dibiarkan: server `prompts/past-writing`, `safety/classifier`, `themes/v1`; app `feat/addiction-tracker`, `feat/riverpod-perf`, `redesign/v3`, `release/1.4.4` |
| D4 | Cek checkout git di VPS sebelum menarik | `ssh -i $HOME\.ssh\sela_vps_ed25519 root@191.222.34.92 "cd /opt/sela-server && git status --short && git log --oneline -1"` | selesai | 2026-12-09 | Claude. Hasil: tidak bersih, `Caddyfile` dan `openapi.yaml` diubah tangan, ada `Caddyfile.bak-...` |
| D5 | Tarik `main` di VPS (hanya bila D4 bersih) | `ssh -i $HOME\.ssh\sela_vps_ed25519 root@191.222.34.92 "cd /opt/sela-server && git pull --ff-only origin main"` | selesai | 2026-12-09 | Claude | `openapi.yaml` manual dicadangkan ke `deploy/vps/openapi.yaml.bak-20261209` lalu dikembalikan ke versi repo, `git pull --ff-only` ke `6becee9`. `Caddyfile` (situs `zledger` lain di VPS) sengaja tidak disentuh |

## E. Uji HP yang belum bisa dikerjakan Claude

PIN aplikasi dan HP Anda menghalangi sebagian uji. E1 sampai E4 dikerjakan di A35 dengan 1.6.3 dan sudah selesai. Claude belum memasang 1.6.4 di HP Anda: pasang lewat Profil > Pembaruan aplikasi (E5).

| # | Uji | Cara | Status | Tanggal | Hasil |
|---|---|---|---|---|---|
| E1 | Teks besar | Pengaturan HP > Tampilan > Ukuran font 1,3. Buka Jurnal, Memory, Pelacak, Profil | selesai | 2026-12-09 | Lulus di A35 (Claude via adb): tidak ada teks terpotong. Font dikembalikan ke 1,0 |
| E2 | Pembaruan aplikasi | Profil > Pembaruan aplikasi. Harus menawarkan 1.6.3, lalu setelah dipasang menyatakan sudah versi terbaru | selesai | 2026-12-09 | Lulus: "Kamu sudah memakai versi terbaru", catatan 1.6.3 tampil |
| E3 | Reboot | Nyalakan ulang HP, buka SELA. Harus minta PIN dan sesi tetap masuk | selesai | 2026-12-09 | Sesi tetap masuk dan data muncul; mulai dari nol meminta PIN. Peluncuran pertama setelah reboot langsung ke beranda (kemungkinan Anda sudah memasukkan PIN), tidak terulang. Anda mengonfirmasi 2026-12-09: PIN memang sudah Anda masukkan dengan cepat, jadi aman. Ditutup |
| E4 | Satu pertanyaan Companion dengan "Pelacak dibaca AI" menyala | Di akun Anda, dengan tracker Anda sendiri | selesai | 2026-12-09 | Anda menyalakan saklar, Claude mengirim satu pertanyaan di percakapan baru (server 200). Jawaban memakai "kamu" dan tanpa "saya" atau "Anda", memperlakukan angka pelacak sebagai fakta biasa ("terasa seperti vonis tanpa penjelasan"), tanpa rasa malu, rekor, atau skor, dan menutup dengan satu pertanyaan |
| E5 | Pasang 1.6.4 lewat Profil > Pembaruan aplikasi | Harus menawarkan 1.6.4 dengan catatan barunya. Cek kartu "Pelacak dibaca AI" di Privasi (teks baru, menyebut Companion dan insight) dan, untuk akun yang belum setuju, baris terakhir dialog persetujuan | belum | | |

## F. Dikerjakan nanti

| # | Hal | Status | Catatan |
|---|---|---|---|
| F1 | F13: gulir ke balasan baru yang punya sumber | selesai 2026-12-09 | Balasan baru dibaca dari baris pertamanya. Dengan tes (perilaku lama gagal, baris pertama 3.317 piksel di atas layar). Dirilis di 1.6.4 |
| F2 | Keputusan: apakah insight boleh membaca data pelacak | diputuskan dan selesai 2026-12-09: boleh | Lewat saklar yang sama ("Pelacak dibaca AI", mati secara bawaan). **Mencakup insight terjadwal**: Anda tidak mengecualikannya, jadi itu yang dibangun, berbeda dari rekomendasi awal Claude (tidak untuk insight terjadwal). Membatasinya ke insight sesuai permintaan adalah perubahan kecil di server bila Anda mau. Server `8fc4494`, prompt `insight/v4`: pelacak hanya latar, tidak pernah bukti, dan tidak masuk ke `observation` dan `summary`. Di-deploy 2026-12-09; teks kartu di aplikasi diubah di 1.6.4 |
| F3 | Migrasi layar lain ke Riverpod (companion, search, insights, privacy, editor) | selesai 2026-12-09 | Anda meminta migrasi penuh: 20 dari 20 layar, 267 tes, `flutter analyze` bersih. APK turun dari 78,9 MB ke 50,6 MB (36%). Start dingin tidak berubah berarti (selisihnya dalam derau), memori tidak bisa dibandingkan, jank belum diukur. Dirilis di 1.6.4. Rincian: `docs/flutter/08-riverpod-dan-performa.md` |
| F4 | Peluncuran saat offline atau server sedang turun tidak lagi mengeluarkan akun | selesai 2026-12-09 | Token hanya dihapus bila server menjawab 401. Dengan tes. Dirilis di 1.6.4 |

## G. Sebelum dibuka untuk publik

| # | Hal | Status | Catatan |
|---|---|---|---|
| G1 | Tinjauan pihak hukum atas teks syarat dan privasi | belum | Versi `2026-11-21` masih ringkasan sementara. Dialog sudah tidak menyebutnya sejak 1.6.4, jadi pengingatnya hanya di sini. Saat teks final siap, naikkan `termsVersion` dan `privacyVersion` di aplikasi (`lib/features/privacy/consent.dart`) bersama `TERMS_VERSION` dan `PRIVACY_VERSION` di server: semua orang akan diminta setuju lagi |
| G2 | Sumber krisis `en` dan `default` (A5) | dilewati | Perlu bila ada pengguna di luar Indonesia |
| G3 | Ukur jank di A35 | belum | Butuh aplikasi terbuka melewati PIN. Lihat P1 di `docs/flutter/08-riverpod-dan-performa.md` |
| G4 | Server: tinjau query dan indeks endpoint panas (P6) | nanti | Di luar tahap performa ini |
