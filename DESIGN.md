# SELA — Design System

## Direction: Dawn Paper

SELA should feel like a private notebook opening at dawn: warm paper, forest
ink, a peach glow, and a quiet lavender edge. The interface is soft and
friendly, but not childish, clinical, or templated.

The reference character is a polished consumer wellness app: large friendly
headlines, generous rounded surfaces, soft depth, gentle gradients, and a
conversational rhythm. SELA takes that character without copying its lavender
clone or its habit-tracker scoreboards.

This is an **Operate** surface. Material 3 structure, Android navigation, and
familiar controls come first. Brand lives in type, palette, shape, and three
signature moves:

1. **Soft orbs** — a warm peach/lavender sphere used once per key surface.
2. **The clay rule** — a short 2–3 dp clay line under titles and section
   transitions.
3. **The floating pill navigation** — a rounded bottom bar with a soft shadow
   and a selected pill.

## Color tokens

| Token | Hex | Use |
|---|---|---|
| `background` | `#FBF7F1` | Warm paper base |
| `surface` | `#FFFFFF` | Cards, sheets, composer |
| `surfaceAlt` | `#FFF9F3` | Quiet fills |
| `surfaceVariant` | `#F3EBDD` | Chips, metadata blocks |
| `primary` | `#2F5D50` | Primary actions, brand |
| `primaryDeep` | `#23463D` | Gradient end, emphasis |
| `primaryContainer` | `#DFEDE5` | Selected nav, soft mint |
| `clay` | `#D98E62` | Accent word, rules, draft |
| `claySoft` | `#FBE7D8` | Peach surfaces |
| `lavender` | `#C9C4F2` | Orb and secondary accent |
| `lavenderSoft` | `#EFECFB` | Soft lavender surfaces |
| `ink` | `#221F1C` | Text and headings |
| `muted` | `#6F6A62` | Secondary copy |
| `outline` | `#EADFD1` | Borders and dividers |
| `error` | `#A33A2B` | Errors and destructive actions |
| `success` | `#3F6B4F` | Saved and confirmed |

Contrast: body text is `ink` on `background` or `surface`; secondary text is
`muted`, never a lighter gray. Clay is for accents and short headings, not long
body copy. Error and success always carry an icon or label.

The dawn gradient is a surface, not decoration: a cream-to-peach-to-lavender
wash behind onboarding, headers, and chat. Do not put gradient text on it.

## Typography

- **Plus Jakarta Sans** — UI, headlines, labels, buttons.
- **Lora** — journal content, journal titles, and journal detail. The serif is
  the private writing voice; never use it for buttons or dense controls.

| Role | Size / line | Face |
|---|---|---|
| Display | 34 / 40 | Plus Jakarta Sans 700, -0.8 tracking |
| Headline | 28 / 35 | Plus Jakarta Sans 700, -0.6 |
| Screen title | 20 / 26 | Plus Jakarta Sans 700 |
| Card title | 16 / 24 | Plus Jakarta Sans 600 |
| Body | 15 / 24 | Plus Jakarta Sans 400 |
| Journal body | 18 / 32 | Lora 400 |
| Journal title | 27–30 / 38 | Lora 600 |
| Label | 12 / 16 | Plus Jakarta Sans 600 |

Use two-tone headlines sparingly: one key word in clay, the rest in ink. No
gradient text. Respect system font scaling; keep journal measure at 60–72
characters.

## Shape and depth

- Cards: 24 dp radius, surface, one soft shadow
  (`0 12 28`, ink at 8% alpha) or one 1 dp outline. Never both.
- Auth/onboarding cards: 24 dp radius with a soft shadow.
- Inputs: 18 dp radius, white fill, 1 dp outline; focus uses primary.
- Buttons: 54 dp height, 18 dp radius. Primary uses the forest gradient with
  white text; secondary uses mint with deep-green text.
- Bottom navigation: floating 28 dp pill, 16 dp side margins, 8 dp inner
  padding, soft shadow, selected item in `primaryContainer`.
- Journal date badge: 16 dp radius, mint for active, peach for draft.
- Chat bubbles: 22 dp radius with one squared corner; user bubble uses a peach
  gradient, assistant bubble is white with a soft shadow. Time is a small
  muted label above the bubble.
- Avoid nested cards, pill-shaped body containers, and wide shadows under thin
  borders.

## Motion

- 180–240 ms, ease-out. One authored moment per screen.
- Onboarding orbs may drift very slowly; disable with reduced motion.
- Save status cross-fades between “Belum tersimpan”, “Menyimpan”, “Draf
  tersimpan”, and “Gagal menyimpan”.
- Chat messages fade and rise 8 dp on arrival.
- The selected bottom-nav pill animates in 220 ms.
- Respect `MediaQuery.disableAnimations` and Android Remove animations.

## Components

- **Header:** greeting/date, large two-tone headline, one soft orb. No default
  AppBar on the three main tabs.
- **Write card:** peach-to-lavender gradient card with a white edit button and
  one clear action. This replaces the generic FAB.
- **Journal tile:** date badge, title, two-line excerpt, draft chip, chevron.
- **Editor:** custom top bar with back, save-status pill, and “Terbitkan”;
  borderless Lora title and body on paper; clay rule under the title.
- **Journal detail:** date pill, Lora title, clay rule, Lora body, version.
- **Companion:** header, conversation chips, time-labelled bubbles, rounded
  composer with a circular send button.
- **Insights (Phase 2):** title, summary, observation, interpretation, optional
  hypothesis, confidence label, evidence rows, reflection question, feedback.
- **Profile:** gradient hero card with avatar, preference/privacy/development
  sections, logout row, destructive account deletion.
- **Forms:** visible labels, errors beside fields, loading state on the primary
  gradient button.
- **Empty/error:** soft orb or icon, one sentence, one action. Keep the draft.

## Copy

- Indonesian, plain, warm, and specific.
- Controls name their action: “Tulis jurnal”, “Terbitkan”, “Simpan draf”.
- Avoid “AI magic”, “perfect”, “streak”, “gagal menjadi lebih baik”.
- AI output is an interpretation, never a fact.
- Crisis resources are always free and never buried.

## Accessibility

- 48×48 dp touch targets with 8 dp separation.
- Body contrast ≥ 4.5:1; large text ≥ 3:1.
- Semantic labels for icon-only actions.
- No meaning conveyed by color alone.
- Text scaling and keyboard focus must work on web and Android.
- Reduced motion is a first-class setting.

## Anti-patterns

- A purple copy of Reflection or any other wellness app.
- Generic Material AppBar + card grid + FAB as the whole design.
- Glassmorphism, neumorphism, glow orbs used as decoration without meaning.
- Gradient text, emoji as icons, clinical white-on-white screens.
- Shame, streaks, scores, leaderboards, or “growth percentages”.
- Real journal content in screenshots, logs, analytics, or tests.
