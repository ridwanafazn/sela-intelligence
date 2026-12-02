# SELA - Design System

## Direction: Night Periwinkle

SELA should feel like a quiet room with the lights low and a clear notebook on
the desk: off-white paper, deep navy ink, periwinkle and lavender washes, and a
soft blue focus. It borrows the calm, premium color impression of Sort AI, but
stays a private reflective space, not a dashboard or a bank.

Everything is **matte**. No glossy highlights, no specular orbs, no colored
glow, no glass. Soft neutral shadows and flat color fields are allowed. A
gradient is allowed only when it is a quiet, matte transition between two close
tones.

This is an **Operate** surface. Familiar navigation and controls come first.
Brand lives in type, palette, shape, and three signature moves:

1. **The current rule** - a short violet-to-periwinkle-to-lavender thread under
   titles and section transitions.
2. **Deep navy panels** - the writing card, profile hero, and primary moments
   sit on a flat night-ink field with white copy.
3. **The floating pill navigation** - a light bar with a saturated indigo
   selected capsule and white icon/label.

## App icon

A warm ivory matte field, no text and no dot. The mark is a tight interval
(`sela`) between two mirrored navy page-like forms. The angled top and bottom
edges keep the silhouette architectural rather than reading as a pause icon.
One color, flat matte, no gradient, gloss, bevel, or letterform.

The same geometry is used for the Android adaptive foreground
(`drawable-nodpi/ic_launcher_foreground.png`) and the legacy mipmap PNGs.
Source master: `assets/branding/sela_app_icon.png`. Reproduce with
`tool/generate_app_icon.py`.

## Color tokens

| Token | Hex | Use |
|---|---|---|
| `background` | `#F6F7FB` | Off-white cool ground |
| `surface` | `#FFFFFF` | Cards, sheets, composer |
| `surfaceAlt` | `#F1F3F9` | Quiet fills and inputs |
| `surfaceVariant` | `#E7EAF3` | Chips, metadata blocks |
| `primary` | `#4051E0` | Primary actions, selected nav |
| `primaryDeep` | `#232B6B` | Indigo emphasis |
| `primaryContainer` | `#E0E5FF` | Soft selected surfaces |
| `accent` | `#6A5AE0` | Accent words, draft, secondary emphasis |
| `accentSoft` | `#E9E6FF` | Violet surfaces |
| `sky` | `#AFC3FF` | Periwinkle orb and secondary accent |
| `skyTint` | `#DDE6FF` | Blue-lavender surfaces |
| `violet` | `#C9C2FF` | Lavender accent |
| `violetTint` | `#E4DFFF` | Companion and memory surfaces |
| `mint` | `#A7E8D6` | Calm confirmation accent |
| `mintTint` | `#DDF7EF` | Insight and confirmation surfaces |
| `coral` | `#E88795` | Destructive signal, never brand |
| `ink` | `#171B2E` | Text and headings |
| `muted` | `#646B80` | Secondary copy |
| `outline` | `#DDE2EE` | Borders and dividers |
| `outlineSoft` | `#EDF0F7` | Hairline separation |
| `success` | `#1F7A5C` | Saved and confirmed |
| `warning` | `#8A5A00` | Warning text and icon |
| `error` | `#B73A4A` | Errors and destructive actions |

Contrast: body text is `ink` on `background` or `surface`; secondary text is
`muted`, never a lighter gray. White text is used only on deep navy, indigo, or
error fills. Coral is a signal, not decoration.

The aurora gradient is a surface, not decoration: a quiet off-white to
blue-lavender wash behind onboarding and key screens. No gradient text.

## Typography

- **Inter Tight** - display headlines, screen titles, journal titles, and the
  wordmark. It mirrors the tighter display cut used by iOS while remaining
  open-source (OFL).
- **Inter** - UI, labels, buttons, body copy, and long-form journal content.
  Neutral, high x-height, and close to SF Pro Text without Apple licensing.
- **Material Symbols Rounded** - the icon family. One rounded stroke language
  across navigation, controls, and empty states.

| Role | Size / line | Face |
|---|---|---|
| Display | 31 / 34 | Inter Tight 700, -0.7 tracking |
| Headline | 26 / 30 | Inter Tight 700, -0.5 |
| Screen title | 18.5 / 22 | Inter Tight 700, -0.25 |
| Card title | 14.5 / 19 | Inter 600, -0.15 |
| Body | 13.5 / 20 | Inter 400, -0.1 |
| Journal body | 16.5 / 28 | Inter 400 |
| Journal title | 24 / 30 | Inter Tight 700, -0.4 |
| Label | 11 / 14 | Inter 600 |

Compact density: page padding 20 dp, card padding 14 dp, primary button height
50 dp, and a 50 dp floating navigation item. This keeps the A35 from feeling
zoomed at 360-384 dp width. Respect system font scaling and keep the journal
measure at 60-72 characters.

## Shape and depth

- Cards: 22 dp radius, white surface, one neutral shadow
  (`0 10 24`, navy at 7% alpha) or one 1 dp outline. Never both.
- Night-ink panels: 30 dp radius, flat navy gradient (two close tones), no
  specular highlight, no colored glow.
- Inputs: 18 dp radius, `surfaceAlt` fill, 1 dp outline; focus uses indigo.
- Buttons: 56 dp height, 18 dp radius. Primary uses deep navy or indigo with
  white text; secondary uses a periwinkle tint with indigo text.
- Bottom navigation: floating 30 dp pill, 16 dp side margins, 7 dp inner
  padding, a hairline outline, a neutral shadow, and a saturated indigo
  selected capsule.
- Journal date badge: 16 dp radius. Active is solid indigo with white text;
  draft is solid violet with white text.
- Calendar: white card, 48 dp day cells, selected day in indigo with white
  text, today outlined in indigo, entry dots in indigo/violet.
- Chat bubbles: 22 dp radius with one squared corner; user bubble uses a flat
  periwinkle tint, assistant bubble is white with a neutral shadow.
- Avoid nested cards, pale-on-pale stacks, glossy highlights, and colored glows.

## Motion

- 180-240 ms, ease-out. One authored moment per screen.
- The selected nav pill animates in 220 ms.
- Onboarding orbs are flat and static; no drifting specular highlight.
- Save status cross-fades between "Belum tersimpan", "Menyimpan", "Draf
  tersimpan", and "Gagal menyimpan".
- Chat messages fade and rise 8 dp on arrival.
- Respect `MediaQuery.disableAnimations` and Android Remove animations.

## Components

- **Header:** greeting/date, large two-tone headline, calendar and search
  actions. No default AppBar on the main tabs.
- **Write card:** flat deep-navy card with white copy and a translucent white
  edit button. This replaces the generic FAB and is the primary journal action.
- **Calendar:** month header, weekday strip, flat day grid, entry dots, and the
  selected day's entries below. Month navigation and "Hari ini" are always
  visible.
- **Journal tile:** solid indigo or violet date badge, title, two-line excerpt,
  draft chip, chevron.
- **Editor:** custom top bar with back, save-status pill, and "Terbitkan";
  borderless Inter Tight title and Inter body on a cool white surface; current
  rule under the title.
- **Journal detail:** date pill, Inter Tight title, current rule, Inter body,
  version.
- **Companion:** header, conversation chips, time-labelled bubbles, rounded
  composer with an indigo circular send button.
- **Insights:** title, indigo primary action, tinted empty state, summary,
  observation, interpretation, optional hypothesis, confidence label, evidence
  rows, reflection question, feedback.
- **Memory:** list, graph entry point, consent card, source rows, review
  actions; the graph uses indigo/violet/mint category colors and coral conflict
  edges.
- **Profile:** flat deep-navy hero with white identity copy, periwinkle avatar,
  blue verification notice, preference/privacy sections, logout row,
  destructive account deletion.
- **Empty/error:** one flat orb or rounded icon tile, one sentence, one action.
  Keep the draft.

## Copy

- Indonesian, plain, warm in tone but direct in structure.
- Controls name their action: "Tulis jurnal", "Terbitkan", "Simpan draf".
- Avoid "AI magic", "perfect", "streak", "gagal menjadi lebih baik".
- AI output is an interpretation, never a fact.
- Crisis resources are always free and never buried.

## Accessibility

- 48x48 dp touch targets with 8 dp separation.
- Body contrast >= 4.5:1; large text >= 3:1.
- Semantic labels for icon-only actions; calendar days announce their entry
  count.
- No meaning conveyed by color alone.
- Text scaling and keyboard focus must work on web and Android.
- Reduced motion is a first-class setting.

## Anti-patterns

- Glossy highlights, specular orbs, colored glow, glass, or neumorphism.
- Warm cream, beige, terracotta, or yellow as a brand color.
- A purple copy of Reflection or any other wellness app.
- Pale pastel cards with no deep-navy anchor.
- Generic Material AppBar + card grid + FAB as the whole design.
- Gradient text, emoji as icons, clinical white-on-white screens.
- Shame, streaks, scores, leaderboards, or "growth percentages".
- Real journal content in screenshots, logs, analytics, or tests.
