# ADR-0001: Sapaan dan bahasa UI

- Status: Diterima, diterapkan di aplikasi mobile
- Tanggal: 2026-12-04

## Konteks

Teks aplikasi mencampur "kamu" dan "Anda" dalam satu alur, menampilkan nilai
mentah backend berbahasa Inggris, dan memuat teks untuk developer. Audiens
sasaran (konten TikTok/Instagram soal journaling) memakai aku/kamu.

## Keputusan

| Hal | Aturan |
|---|---|
| Menyapa pengguna | `kamu`, akhiran `-mu` bila wajar (`akunmu`, `refleksimu`) |
| Suara pengguna (chip pembuka, kotak persetujuan) | `aku` |
| Companion menyebut dirinya | `aku` |
| Teks sistem dan legal | boleh `kami` |
| Nama modul | Insight, Companion, Memory tidak diterjemahkan |
| Nilai dari backend | selalu lewat pemetaan ke label Indonesia |
| Pesan galat server | tidak pernah ditampilkan mentah |

## Konsekuensi

Di luar kendali aplikasi dan **belum** berubah, menunggu pembekuan backend
dibuka:

- Sapaan pada teks buatan AI: prompt Companion, insight, dan analisis hanya
  menerima bahasa, belum ada aturan sapaan.
- Memory masih ditulis sebagai "Pengguna ..." oleh prompt ekstraksi. Memory yang
  sudah tersimpan tidak ikut berubah.
- Email verifikasi dan reset password masih berbahasa Inggris dan memakai kata
  "Token", sehingga layar aplikasi tetap menyebutnya "token".
