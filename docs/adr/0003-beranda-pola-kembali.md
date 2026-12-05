# ADR-0003: Beranda "yang sering kembali" (v3.1)

- Status: Disetujui lewat mockup pada 2026-12-05 dan diterapkan di kode. Dicek di
  web browser dengan data contoh; belum dicek di HP dan belum di server hosted.
- Tanggal: 2026-12-05
- Menggantikan: arah tampilan di ADR-0002.

## Konteks

Pemilik produk menilai tampilan "terang, datar, kobalt" (ADR-0002) lebih buruk
daripada versi yang dirilis. Pain yang mau dijual tetap "sudah banyak menulis,
polanya tidak kelihatan", tetapi beranda lama tidak memperlihatkan pola apa pun.
Pemilik juga mengingatkan bahwa tulisan tidak selalu soal kejadian hari itu:
bisa cerita lama atau pikiran yang lewat.

## Keputusan

1. Beranda dibuka dengan tema yang berulang: nama, jumlah, tanggal terakhir, dan
   kotak 28 hari.
2. Tema dibaca AI, hanya setelah diizinkan, dan selalu bisa dibetulkan pengguna
   (ganti nama, gabung, hapus, cabut dari satu tulisan, tambah topik sendiri).
3. Menulis dimulai kosong. Empat templat pindah ke "Butuh pemantik?".
4. Tulisan lama bisa ditempel dengan tanggal saat ditulis.
5. Tab "Insight" menjadi "Pola": tema di atas, insight di bawahnya.
6. Filter jurnal pindah ke layar Cari. Navigasi menjadi pil mengambang dengan
   tombol tulis di tengah.
7. Kartu boleh punya satu bayangan lembut. Gradien, kilap, blur, dan orb tetap
   dilarang.

Token, ukuran, dan aturan rinci ada di `DESIGN.md`.

## Server

Tema disimpan di server (`themes`, `journal_themes`, migrasi 26, OpenAPI 1.10.0)
dengan izin terpisah `theme_extraction_enabled` yang mati secara bawaan. Aplikasi
tetap jalan di server lama: bagian tema disembunyikan tanpa pesan error.

Tema tidak disimpan di cache jurnal offline.

## Konsekuensi

- Saat izin dinyalakan, paling banyak 30 tulisan terbit terbaru yang belum
  bertema ikut dibaca. Ini memakai kuota model.
- Mutu tema dari model sungguhan belum dievaluasi. Evaluasi wajib sebelum prompt
  dipakai di produksi.
- Strip minggu ("WeekLine") hilang; digantikan strip per tema.
- Warna tema mengikuti urutan, jadi bisa berubah kalau urutannya berubah.
- Belum diuji ke pengguna mana pun.
