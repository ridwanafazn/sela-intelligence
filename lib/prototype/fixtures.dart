/// Synthetic persona "Raka" (assets/portfolio). No real journal content.
class Entry {
  Entry(this.id, this.date, this.title, this.body);

  final String id;
  final DateTime date;
  String title;
  String body;
}

/// Mirrors what the API gives per source: a source id, a date and a note.
/// There is no quoted span, so the prototype never highlights inside an entry.
class Evidence {
  const Evidence(this.entryId, this.note);

  final String entryId;
  final String note;
}

final today = DateTime(2026, 11, 22);

List<Entry> sampleEntries() => [
  Entry(
    'e22',
    DateTime(2026, 11, 22),
    'Pekan ini berbeda sedikit',
    'Aku masih lelah dan belum tahu semua jawabannya. Aku belum berhenti '
        'scroll atau ngisap pod, tapi aku lebih cepat sadar saat melakukannya. '
        'Aku ingin mulai dari jeda sepuluh menit, bukan langsung berhenti total.',
  ),
  Entry(
    'e20',
    DateTime(2026, 11, 20),
    'Belum rapi',
    'Kamar masih berantakan, tidurku belum teratur, dan aku masih ngisap pod. '
        'Tapi aku membalas dua email klien dan jalan sebentar. Aku tidak ingin '
        'menunggu hidup rapi untuk mulai.',
  ),
  Entry(
    'e17',
    DateTime(2026, 11, 17),
    'Menunda lagi',
    'Aku sadar aku menghindari brief baru. Rasanya sama seperti email klien '
        'kemarin: takut hasilnya tidak cukup. Dua jam kemudian aku membuka file '
        'dan menulis satu kalimat.',
  ),
  Entry(
    'e13',
    DateTime(2026, 11, 13),
    'Jam satu lagi',
    'Niatnya tidur jam sebelas. Jam satu aku masih scroll, padahal mataku '
        'sudah pedas.',
  ),
];

const insightTitle = 'Sadar lebih cepat, meski belum berhenti';
const insightPeriod = '16–22 November';

const insightSummary =
    'Dalam tiga catatan pekan ini, kamu menggambarkan pola yang sama: takut '
    'hasilnya tidak cukup, lalu menunda, lalu menyalahkan diri, dengan pod dan '
    'HP sebagai jalan keluar cepat. Yang berbeda bukan berhentinya kebiasaan '
    'itu, melainkan kecepatan kamu menyadarinya dan adanya langkah-langkah '
    'kecil yang tetap kamu lakukan.';

const insightEvidence = [
  Evidence('e17', 'Menunda brief, lalu tetap membuka file dan menulis.'),
  Evidence('e20', 'Kebiasaan lama masih ada, tapi dua email klien terbalas.'),
  Evidence('e22', 'Lebih cepat sadar, dan mengusulkan jeda sepuluh menit.'),
];

const insightQuestion =
    'Di momen apa jeda sepuluh menit paling mungkin kamu coba?';

const insightReading = <(String, String)>[
  (
    'Yang tercatat',
    'Ketiga catatan menyebut pod dan scroll masih berjalan. Yang berubah: kamu '
        'menulis satu kalimat setelah menunda, membalas dua email, dan '
        'mengusulkan jeda sepuluh menit.',
  ),
  (
    'Cara membacanya',
    'Khawatir hasilnya tidak cukup bisa memicu penundaan, lalu rasa bersalah. '
        'Yang mulai bergeser adalah jarak antara melakukan dan menyadari.',
  ),
  (
    'Kemungkinan lain',
    'Ini hanya tiga catatan dari satu pekan, jadi gambarannya belum tentu '
        'berlaku lebih luas.',
  ),
];

/// Writing prompts. Client-only: they become plain text inside the entry.
const prompts = [
  'Yang menguras:',
  'Yang ngebantu:',
  'Yang aku syukuri:',
  'Yang muter di kepala:',
];
