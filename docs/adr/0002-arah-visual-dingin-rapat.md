# ADR-0002: Arah visual "terang, datar, kobalt"

- Status: Digantikan oleh `0003-beranda-pola-kembali.md` (2026-12-05). Pemilik
  produk menilai tampilannya lebih buruk daripada versi yang dirilis.
- Tanggal: 2026-12-04

## Konteks

Pemilik produk tidak menyukai tampilan yang dirilis (Night Periwinkle). Pain
utama yang akan dijual: "sudah banyak menulis, polanya tidak kelihatan".

Arahan pemilik produk, terkumpul pada 2026-12-04:

1. Dingin, bukan hangat.
2. Ukuran ramping, tidak terasa di-zoom atau gemuk.
3. Splash beranimasi: logo bergerak sampai terbentuk.
4. Lebih suka mode terang.
5. Huruf Figtree dari `github.com/erikdkennedy/figtree`.
6. Tanpa gradien, tanpa kilap, tidak terasa buatan AI generik.
7. Mengikuti prinsip Laws of UX.
8. Aturan di `.md` yang bertentangan boleh direvisi.

## Opsi yang sudah dicoba

| Opsi | Isi | Hasil |
|---|---|---|
| A | Night Periwinkle yang dirilis | Ditolak |
| B | Kertas hangat, huruf serif, benang merah | Ditolak: hangat |
| C | Putih dingin, satu aksen kobalt tipis | Ditolak: membosankan |
| **D** | Terang dan datar, bidang kobalt, warna yang punya tugas | **Diterapkan** |

## Keputusan

Opsi D. Energinya datang dari bidang warna datar dan warna yang berarti, bukan
dari efek:

- header kobalt di tab utama;
- empat warna templat tulisan yang muncul lagi di editor, detail, dan daftar;
- garis dengan titik singgah (pekan, langkah awal, sumber insight);
- logo yang terbentuk di splash.

Token, ukuran, dan aturan rinci ada di `DESIGN.md`.

Mode gelap ditunda. Bahasa antarmuka diputuskan di ADR-0001.

## Konsekuensi

- `DESIGN.md` ditulis ulang; Night Periwinkle, gradien, bayangan, orb, panel
  navy, dan navigasi pil mengambang tidak berlaku lagi.
- Templat hanya mengetik baris pembuka; tidak ada perubahan backend.
- Kutipan frasa berulang pada insight butuh perubahan backend: bukti insight
  hanya menyimpan sumber, tanggal, dan catatan.
- Mood, kategori, dan foto belum didukung backend dan tidak digambar.
- Ikon peluncur menjadi logo putih di bidang kobalt.
- Belum diuji ke pengguna mana pun.

## Prototipe lama

`lib/prototype/` milik opsi C; sudah tidak dipakai, belum dihapus.
`SELA_PROTO` di Gradle dan `android/app/src/proto/` masih dipakai untuk memasang
build demo di emulator sebagai aplikasi terpisah (README).
