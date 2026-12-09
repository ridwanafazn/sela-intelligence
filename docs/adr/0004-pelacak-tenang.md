# ADR-0004: Pelacak kebiasaan yang tenang

- Status: Disetujui pemilik produk pada 2026-12-09 (arah). Server (fase 1) sudah
  dibangun di branch `feat/tracker`; belum ada kode mobile.
- Tanggal: 2026-12-09
- Terkait: `PRODUCT.md` ("Calm, not competitive"), `DESIGN.md` (tanpa streak,
  skor, atau rasa malu), spec server `sela-server/docs/backend/44-tracker.md`.

## Konteks

Pemilik produk mau pelacak kecanduan (rokok, alkohol, judi online, dan
sejenisnya) yang dibaca AI supaya SELA bisa membantu pengguna memahami diri.
Referensinya aplikasi hitungan hari dengan lencana meme berjenjang ("Clown" di
hari ke-0 sampai "Absolute Chad"). Bentuk itu bertabrakan dengan aturan SELA:
tanpa streak, skor, papan peringkat, dan rasa malu. Pemilik memilih versi
tenang tanpa lencana, jadi `PRODUCT.md` dan `DESIGN.md` tidak berubah.

## Keputusan

1. Tidak ada lencana, meme, peringkat, atau skor.
2. Hitungan hari hanya angka biasa dan boleh disembunyikan per pelacak.
3. Kambuh adalah kejadian yang dicatat. Riwayat tidak terhapus. Yang
   ditampilkan: hari berjalan, rentang terpanjang, dan total hari. Bahasa
   layar: "mulai lagi", bukan "gagal" atau "reset".
4. Tiap pelacak punya tujuan **berhenti** atau **kurangi**. Game dan media
   sosial biasanya kurangi.
5. Jenis bawaan dengan ikon `material_symbols_icons` (sudah dicek ada di versi
   4.2960.0):

   | Jenis | Ikon |
   |---|---|
   | Rokok | `smoking_rooms` |
   | Vape | `vaping_rooms` |
   | Alkohol | `local_bar` |
   | Judi online | `casino` |
   | Konten dewasa | `lock` (label netral, tanpa singkatan PMO) |
   | Game | `sports_esports` |
   | Media sosial / gadget | `phone_iphone` |
   | Obat / narkoba | `medication` |
   | Belanja impulsif | `shopping_bag` |
   | Makanan / gula | `cookie` |
   | Lainnya (nama bebas) | `favorite_border` |

6. Kejadian: mulai, dorongan, kambuh, catatan. Catatan boleh kosong.
7. Hitungan hari dihitung dari tanggal kejadian, jadi layar jalan tanpa
   internet. Aturannya sama dengan server: kelipatan 24 jam penuh dalam UTC,
   bukan hari kalender di zona waktu pengguna. Pencatatan kejadian memakai pola outbox/sync jurnal (fase 2.5).
8. AI membaca ringkasan pelacak hanya setelah pengguna menyalakan izin baru,
   mati secara bawaan, dan datanya ditandai sensitif. Catatan bebas tidak
   dikirim ke AI pada versi pertama.
9. SELA tidak memberi saran detoks medis. Berhenti mendadak dari alkohol atau
   obat bisa berbahaya, jadi Companion merujuk ke tenaga profesional.
10. Layar pelacak ditulis dengan `AsyncNotifier` sebagai pola acuan untuk
    migrasi Riverpod bertahap (fase 4).

## Belum diputuskan

- Nomor bantuan adiksi. Hasil verifikasi ada di bawah.
- Apakah pengguna bisa menyembunyikan pelacak dari Home.
- Apakah ada pengingat harian khusus pelacak (default: tidak).

## Verifikasi nomor bantuan (2026-12-09)

| Layanan | Nomor | Status |
|---|---|---|
| Healing119 (dulu SEJIWA), Kemenkes | 119 ekstensi 8, healing119.id | Terkonfirmasi di materi Kemenkes. Sudah ada di `resources.json` |
| BNN Call Center | 184 | Terkonfirmasi di bnn.go.id (beranda dan /kontak, "Call Center: 184") pada 2026-12-09. Pusat panggilan umum untuk informasi dan laporan, bukan konseling; situs tidak menampilkan nomor WhatsApp. Tidak masuk `resources.json` (daftar itu tampil di pesan krisis bunuh diri). Tampil hanya di catatan pelacak narkoba/obat |
| Layanan adiksi alkohol, rokok, judi | Belum ada | Cari, atau pakai Healing119 dan rujukan ke Puskesmas |

Tidak ada nomor baru yang masuk `resources.json` sebelum dicek manusia di situs
resmi.

## Konsekuensi

- Fitur ini menyimpan data sangat pribadi. Ekspor data dan hapus akun wajib
  mencakupnya, dan izin AI harus bisa dicabut kapan saja.
- Server lama tidak punya endpoint pelacak. Aplikasi menyembunyikan bagiannya
  tanpa pesan error, seperti tema (ADR-0003).
- Pelacak tidak disimpan di cache jurnal offline. Antrean kejadian terpisah.
