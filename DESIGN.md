# SELA - Design System

## Direction: what keeps coming back

SELA is light, cool, compact, and flat in colour. The home screen leads with the
themes that return in the user's own writing; everything else supports that.
Reference mockups: `docs/design-v3/`. Decision history:
`docs/adr/0003-beranda-pola-kembali.md`.

This is an **Operate** surface. Familiar navigation and controls come first.

Hard rules from the product owner:

- Light mode only for now.
- No gradients, no gloss, no blur, no orbs.
- Cool, never warm. Compact, never zoomed or chunky.
- Lively through colour that means something, not through effects.
- Figtree only.

## Signature

1. **The pattern card.** One deep navy card on home: each recurring theme with
   its count, last date, and a strip of 28 days.
2. **Theme colours.** Rose, cyan, violet, green. A theme takes its colour from
   its place in the list, so neighbours never match.
3. **Accent phrase.** A screen heading may write one phrase in cobalt or in the
   theme's colour (`AccentHeading`).
4. **Date tile.** Entries are listed by a 46 x 52 tile with day and month.
5. **The forming mark.** The splash forms the comma: head, then tail (1.6 s). Geometry matches
   `tool/generate_app_icon.py`.

No streak counts, scores, or progress shaming. An empty day is only an empty box.

The habit tracker (ADR-0004) is the one place that shows a count of days, and it
is a plain figure: no badges, no ranks, no memes, and a slip says "mulai lagi"
and keeps the history. A tracker can hide its count.

## Colour tokens

Source: `lib/app/theme/app_colors.dart`.

| Token | Hex | Use |
|---|---|---|
| `background` | `#EFF3FA` | Page ground |
| `surface` | `#FFFFFF` | Cards, bars, inputs, the editor page |
| `surfaceAlt` | `#E6ECF8` | Quiet fills |
| `primary` | `#2449D8` | Actions, selection, accent phrase |
| `primaryContainer` | `#E1E8FB` | Tinted blocks |
| `deep` / `deep2` | `#16224D` / `#222F61` | Pattern card, identity card, selected chips |
| `onDeepMuted` | `#AEBBE6` | Secondary text on navy |
| `ink` | `#101A36` | Text |
| `muted` | `#5C6783` | Secondary text, switch when off |
| `outline` / `outlineSoft` | `#D3DCEF` / `#E3E9F4` | Borders, hairlines |
| `success` | `#07704C` | Saved |
| `warning` | `#855100` | Warnings |
| `error` / `errorSoft` | `#B01E52` / `#FDE7EE` | Errors, destructive |

| Theme hue (`ThemeHue`) | Fill (day boxes) | Ink (name) | Tint |
|---|---|---|---|
| Rose | `#F0527E` | `#B01E52` | `#FDE7EE` |
| Cyan | `#22B8D6` | `#036578` | `#DEF3F8` |
| Violet | `#8B6CF0` | `#5233B0` | `#ECE7FD` |
| Green | `#22BD87` | `#07704C` | `#DFF5EC` |

Body and label text meet 4.5:1. Colour is never the only signal: a theme always
carries its name and count.

## Type

Figtree static cuts from <https://github.com/erikdkennedy/figtree> (OFL):
400, 500, 600, 700, and 400 italic.

| Role | Size / weight |
|---|---|
| Display | 30 / 700 |
| Screen heading | 27 / 700 |
| Headline | 20 / 700 |
| Title | 17, 15, 14 / 700 |
| Body | 15 and 14 |
| Meta | 13 and 12 |

## Shape, size, and lift

| Component | Value (dp) |
|---|---|
| Primary button | pill, 50 high |
| Other buttons | pill, 44 high, 48 touch |
| Round icon button | 40 visible, 48 touch, white |
| Card | radius 20; navy hero 24; padding 14 |
| Input | radius 18, white, 1 px outline |
| Chip | pill; selected is navy with white text |
| Dialog and sheet | radius 24 |
| Navigation | floating pill, 64 high: two tabs, write button, two tabs |

One soft, navy-tinted shadow (`AppShadows`) lifts white cards, round buttons,
menus, and the navigation off the ground. Tinted and navy blocks carry no shadow.
No coloured side bars on cards, no small label above a heading.

## Screens

| Screen | Leads with |
|---|---|
| Jurnal (home) | Greeting, calendar and search, pattern card, ask card, draft, recent entries |
| Pola (route `/insights`) | Themes with their four weeks, then insights |
| Companion | Conversation; cobalt user bubbles; floating composer |
| Profil | Navy identity card, then settings groups |
| Theme detail | Accent heading, four-week grid, dated excerpts, "Muncul bersama" |
| Entry detail | Title, date, text, topics, analysis, "Bahas dengan Companion" |
| Editor | White page; openers behind "Butuh pemantik?" |
| Tempel tulisan lama | Paste box and the date it was written |
| Cari | One field, status and date chips, theme chips, other results |

## Layout and behaviour

| Law of UX | Where |
|---|---|
| Hick | Filters live in Cari; openers sit behind one control |
| Fitts | The write button is in the middle of the navigation |
| Miller (chunking) | Entries grouped by week and month |
| Zeigarnik | "Lanjutkan draf" on home |

- Writing starts blank. A title, a topic, and an opener are all optional.
- An entry's date is when it was written, not when the story happened. Pasted old
  writing is not saved until the user picks that date.
- Themes appear from three published entries. Before that home says so plainly.
- Every AI theme can be renamed, merged, deleted, or removed from one entry, and
  the removal is offered back ("Urungkan").
- "Bahas dengan Companion" fills the composer; the user decides to send.
- A server without themes hides the theme surfaces and shows no error.

## Consent

AI reads themes only after the user allows it, from the home card or Privasi.
The card says existing entries are read too, at most the newest 30. Sensitive
themes stay off screen without sensitive-memory consent.

## Motion

- 180-240 ms, ease-out. The splash is the one longer moment (1.8 s).
- Respect `MediaQuery.disableAnimations`.

## Launcher icon

White mark on a flat cobalt field, generated by `tool/generate_app_icon.py`
(adaptive and legacy Android assets). The native launch screen is plain
`#F6F7FB`.

## Privacy surfaces

- App lock: 4-digit PIN stored on the phone as a salted hash; locks on start and
  after 30 s away; 30 s wait after five wrong tries. Signing out removes it.
- Daily reminder text says nothing about the journal.
- Android 13 and newer: the recent-apps list shows a blank card. Screenshots the
  user takes still work.
- Times are 24-hour whatever the phone is set to (`lib/app/app_frame.dart`).
- Not covered: Android 12 and older still show a thumbnail in recent apps, and
  there is no biometric unlock.

## Copy

- Indonesian, plain and direct. Address the user as "kamu"; the user's own voice
  uses "aku". See `docs/adr/0001-sapaan-dan-bahasa-ui.md`.
- Controls name their action: "Terbitkan", "Betulkan", "Tempel tulisan lamamu".
- AI output is an interpretation, never a fact.
- Crisis resources are always free and never buried.

## Accessibility

- 48x48 dp touch targets.
- Body contrast >= 4.5:1; large text and controls >= 3:1.
- Semantic labels for icon-only actions.
- Layouts hold at text scale 1.3. Navigation labels stop growing at 1.15 and
  shrink to fit their tab.

## Not yet redrawn

- Memory, memory graph, calendar, and settings screens took the new tokens but no
  new layout.
- Dark mode.
