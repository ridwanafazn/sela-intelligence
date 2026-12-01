# SELA Portfolio Assets - Raka

Synthetic demo persona and screenshots for `ridwanafazn.my.id`.

## Persona

**Raka Pratama**, 26, freelance designer in Bandung. The data is fictional and
was created only for product screenshots. No real journal content is used.

Raka is in a difficult season: his sleep is irregular, work piles up, he avoids
client emails, doomscrolls late into the night, uses pods, and criticizes
himself when things slip. The app does not "fix" him. It helps him notice the
loop and try one small, repeatable step without waiting for his life to be tidy.

The demo covers five weeks:

- Week 1: 20-24 October 2026
- Week 2: 27-31 October 2026
- Week 3: 3-7 November 2026
- Week 4: 10-13 November 2026
- Week 5: 17-22 November 2026

The account has 12 journal entries, 50 extracted memory candidates, one
weekly insight (16-22 November), and one monthly insight (1-22 November).

## The two addictions

Doomscrolling and pod/nicotine use are portrayed as **coping patterns**, not a
clinical diagnosis. They are shown with dignity: the app names the loop
(anxiety -> quick relief -> avoidance -> self-blame) and supports a small pause,
not a moral verdict or a miracle cure.

## Files

All images use a 390x844 logical viewport.

- `01-welcome.png` - brand and privacy value proposition.
- `02-journal-list.png` - journal home with 12 entries across five weeks.
- `03-calendar.png` - monthly calendar with entry dots and selected-day entries.
- `04-insights-overview.png` - weekly and monthly insights in one list.
- `05-insight-weekly.png` - weekly insight: "Sadar lebih cepat, meski belum berhenti."
- `06-insight-weekly-evidence.png` - interpretation, hypothesis, reflection
  question, and evidence section.
- `07-insight-monthly.png` - monthly insight: "Jeda kecil di tengah pola yang
  belum berubah."
- `08-journal-detail.png` - journal entry about pod, scrolling, and a ten-minute
  pause.
- `09-journal-editor.png` - distraction-free writing view.
- `10-memory-list.png` - reviewable memory candidates, including scrolling
  patterns.
- `11-profile.png` - Raka's identity, preferences, privacy, and data controls.

Each asset is provided at:

- `assets/portfolio/<name>.png` - 780x1688 (2x web use).
- `assets/portfolio/3x/<name>.png` - 1170x2532 (3x master).

`persona.json` holds the structured synthetic persona data.

`contact-sheet.png` is a quick preview grid of six key screens.

## Banner and RAG diagram

- `sela-banner.png` - 16:9 project banner (3200x1800) with the journal screen
  and a weekly insight card.
- `sela-rag-architecture.png` - plain-language RAG explainer (3200x2000):
  write -> retrieve -> AI reads evidence -> grounded reflection.
- `html/banner.html` and `html/rag.html` - editable HTML sources for both
  graphics. They use the bundled Poppins and Nunito Sans fonts from the earlier
  visual direction; the app itself now uses Inter Tight and Inter.

## Suggested website usage

- Hero or project cover: `01-welcome.png` and `02-journal-list.png`.
- Feature cards: `03-calendar.png`, `05-insight-weekly.png`,
  `08-journal-detail.png`, and `10-memory-list.png`.
- Case-study evidence: `06-insight-weekly-evidence.png` and
  `07-insight-monthly.png`.
- Persona or profile section: `11-profile.png`.
- Project cover / OG image: `sela-banner.png`.
- Architecture or "how it works" section: `sela-rag-architecture.png`.

Suggested captions:

- "Ruang tenang untuk memahami diri."
- "Jurnal, kalender, dan pencarian dalam satu alur."
- "Insight mingguan dan bulanan yang punya bukti."
- "Memory bisa ditinjau, dikoreksi, atau ditolak."
- "Bukan hidup yang langsung rapi. Hanya satu langkah kecil yang lebih terlihat."

## Notes

- All data is synthetic and safe to show publicly.
- The email `raka.pratama@sela.id` is a demo identity, not a real inbox.
- The screenshots were captured from the local staging build; the app is a
  Flutter Android client.
- The visual system is Night Periwinkle: off-white light, deep navy, indigo,
  periwinkle, lavender, mint, and matte surfaces.
