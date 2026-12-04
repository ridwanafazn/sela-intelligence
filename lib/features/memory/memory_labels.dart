/// Label kategori memory untuk ditampilkan. Backend mengirim label bebas yang
/// pendek dan biasanya berbahasa Inggris.
String memoryCategoryLabel(String? category) {
  final raw = category?.trim() ?? '';
  if (raw.isEmpty) {
    return 'Lainnya';
  }
  return switch (raw.toLowerCase()) {
    'preference' => 'Preferensi',
    'relationship' => 'Hubungan',
    'work' => 'Pekerjaan',
    'health' => 'Kesehatan',
    'goal' => 'Tujuan',
    'routine' => 'Rutinitas',
    'emotion' => 'Perasaan',
    'pattern' => 'Pola',
    'family' => 'Keluarga',
    'value' => 'Nilai',
    _ => raw[0].toUpperCase() + raw.substring(1),
  };
}
