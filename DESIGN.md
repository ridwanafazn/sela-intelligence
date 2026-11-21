# SELA - Design System

## Direction: Cold Current

SELA should feel like clear morning light through cold glass: a bright,
blue-white room, deep navy ink, and a cobalt current running through the
interface. It is confident and modern like a well-made fintech app, but it is
still a private reflective space, not a dashboard, a scoreboard, or a bank.

The visual reference is the clarity and confidence of Jago's product UI,
translated into a cold palette: strong cobalt, glacier cyan, violet, and mint
on a light ground. No yellow, no warm cream, no terracotta, and no beige paper.

This is an **Operate** surface. Familiar navigation and controls come first.
Brand lives in type, palette, shape, and three signature moves:

1. **The current rule** - a short cobalt-to-cyan-to-violet thread under
   titles and section transitions.
2. **Cool light** - a blue-white aurora ground with one or two soft,
   cool-toned orbs per key screen.
3. **The floating cobalt pill** - the selected bottom-navigation item is a
   saturated cobalt capsule with white icon and label.

## Color tokens

| Token | Hex | Use |
|---|---|---|
| `background` | `#F2F7FE` | Blue-white app ground |
| `surface` | `#FFFFFF` | Cards, sheets, composer |
| `surfaceAlt` | `#F7FAFF` | Quiet fills and inputs |
| `surfaceVariant` | `#E6EEFB` | Chips, metadata blocks |
| `primary` | `#2457F5` | Primary actions, brand, selected nav |
| `primaryDeep` | `#173BB8` | Pressed, gradient end, emphasis |
| `primaryContainer` | `#DFE8FF` | Soft selected surfaces |
| `onPrimaryContainer` | `#15317F` | Text on soft blue |
| `accent` | `#6D5DF6` | Accent words, draft, secondary emphasis |
| `accentSoft` | `#ECE9FF` | Violet surfaces |
| `sky` | `#8FD8FF` | Cyan glow and orb |
| `skyTint` | `#D6ECFF` | Info surfaces |
| `violetTint` | `#E3DCFF` | Companion and memory surfaces |
| `mintTint` | `#D6F8EE` | Insight and confirmation surfaces |
| `coral` | `#F47C8A` | Destructive signal, never brand |
| `ink` | `#0E1730` | Text and headings |
| `muted` | `#5B6780` | Secondary copy |
| `outline` | `#D6E2F3` | Borders and dividers |
| `outlineSoft` | `#EAF1FB` | Hairline separation |
| `success` | `#0F7A5A` | Saved and confirmed |
| `warning` | `#A05A00` | Warning text and icon |
| `error` | `#C23B4A` | Errors and destructive actions |

Contrast: body text is `ink` on `background` or `surface`; secondary text is
`muted`, never a lighter gray. White text is used only on saturated cobalt,
violet, or error fills. Coral is a signal, not decoration.

The aurora gradient is a surface, not decoration: a blue-white wash behind
onboarding, headers, and chat. Do not put gradient text on it.

## Typography

- **Bricolage Grotesque** - display headlines, screen titles, journal titles,
  and the wordmark. It has enough character to carry the brand without becoming
  a novelty.
- **Manrope** - UI, labels, buttons, body copy, and long-form journal content.
  It is open, legible, and comfortable at phone sizes.
- **Material Symbols Rounded** - the icon family. One rounded stroke language
  across navigation, controls, and empty states.

| Role | Size / line | Face |
|---|---|---|
| Display | 36 / 40 | Bricolage Grotesque 700, -1.1 tracking |
| Headline | 30 / 35 | Bricolage Grotesque 700, -0.8 |
| Screen title | 21 / 26 | Bricolage Grotesque 700, -0.3 |
| Card title | 16 / 23 | Manrope 700 |
| Body | 15 / 24 | Manrope 500 |
| Journal body | 18 / 32 | Manrope 500 |
| Journal title | 28-31 / 38 | Bricolage Grotesque 700, -0.6 |
| Label | 12 / 16 | Manrope 700 |

Use two-tone headlines sparingly: one key word in `accent`, the rest in `ink`.
No gradient text. Respect system font scaling and keep journal measure at
60-72 characters.

## Shape and depth

- Cards: 26 dp radius, white surface, one cool shadow
  (`0 14 30`, navy at 8% alpha) or one 1 dp outline. Never both.
- Auth/onboarding hero: 30 dp radius with the cobalt gradient and a cool glow.
- Inputs: 18 dp radius, `surfaceAlt` fill, 1 dp outline; focus uses cobalt.
- Buttons: 56 dp height, 18 dp radius. Primary uses the cobalt gradient with
  white text; secondary uses a soft blue fill with cobalt text.
- Bottom navigation: floating 30 dp pill, 16 dp side margins, 7 dp inner
  padding, a hairline outline, a cool shadow, and a saturated cobalt selected
  capsule.
- Journal date badge: 16 dp radius. Active is solid cobalt with white text;
  draft is solid violet with white text.
- Chat bubbles: 22 dp radius with one squared corner; user bubble uses a cool
  sky gradient, assistant bubble is white with a cool shadow. Time is a small
  muted label above the bubble.
- Avoid nested cards, pale-on-pale stacks, and wide shadows under thin borders.

## Motion

- 180-240 ms, ease-out. One authored moment per screen.
- The selected nav pill animates in 220 ms.
- Onboarding orbs may drift very slowly; disable with reduced motion.
- Save status cross-fades between "Belum tersimpan", "Menyimpan", "Draf
  tersimpan", and "Gagal menyimpan".
- Chat messages fade and rise 8 dp on arrival.
- Respect `MediaQuery.disableAnimations` and Android Remove animations.

## Components

- **Header:** greeting/date, large two-tone headline, one cool orb. No default
  AppBar on the main tabs.
- **Write card:** cobalt gradient card with white copy and a translucent white
  edit button. This replaces the generic FAB and is the primary journal action.
- **Journal tile:** solid cobalt or violet date badge, title, two-line excerpt,
  draft chip, chevron.
- **Editor:** custom top bar with back, save-status pill, and "Terbitkan";
  borderless Bricolage title and Manrope body on a cool white surface; current
  rule under the title.
- **Journal detail:** date pill, Bricolage title, current rule, Manrope body,
  version.
- **Companion:** header, conversation chips, time-labelled bubbles, rounded
  composer with a cobalt circular send button.
- **Insights:** title, cobalt primary action, tinted empty state, summary,
  observation, interpretation, optional hypothesis, confidence label, evidence
  rows, reflection question, feedback.
- **Memory:** list, graph entry point, consent card, source rows, review
  actions; the graph uses cobalt/violet/mint category colors and coral conflict
  edges.
- **Profile:** cobalt gradient hero with white identity copy, blue verification
  notice, preference/privacy sections, logout row, destructive account
  deletion.
- **Empty/error:** one cool orb or rounded icon tile, one sentence, one action.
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
- Semantic labels for icon-only actions.
- No meaning conveyed by color alone.
- Text scaling and keyboard focus must work on web and Android.
- Reduced motion is a first-class setting.

## Anti-patterns

- Warm cream, beige, terracotta, or yellow as a brand color.
- A purple copy of Reflection or any other wellness app.
- Pale pastel cards with no saturated anchor.
- Generic Material AppBar + card grid + FAB as the whole design.
- Glassmorphism, neumorphism, or glow used as decoration without meaning.
- Gradient text, emoji as icons, clinical white-on-white screens.
- Shame, streaks, scores, leaderboards, or "growth percentages".
- Real journal content in screenshots, logs, analytics, or tests.
