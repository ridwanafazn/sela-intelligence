# SELA — Design System

## Direction

**Quiet paper and ink.** A calm, personal reading and writing surface. The
interface should feel like a well-made notebook: warm paper, dark green ink, a
small clay accent, generous margins, and precise Material 3 controls.

This is an **Operate** surface. Familiar Android navigation and controls come
first; the brand lives in type, palette, spacing, and one restrained signature
move: a short clay rule that marks section transitions and the journal's
date line.

Avoid the generic AI look: purple gradients, glassmorphism, neumorphism,
glowing orbs, gradient text, emoji as icons, and card grids used as page
structure.

## Color tokens

| Token | Hex | Use |
|---|---|---|
| `background` | `#F6F1E7` | App background, warm paper |
| `surface` | `#FFFDF8` | Cards, sheets, composer |
| `surfaceVariant` | `#EAE2D3` | Quiet fills, selected states |
| `primary` | `#2F5D50` | Primary actions, focus, brand |
| `onPrimary` | `#FFFFFF` | Text on primary |
| `secondary` | `#B97A5B` | Clay accent, signature rule |
| `onSecondary` | `#2B1A12` | Text on clay |
| `textPrimary` | `#1D2521` | Body and headings |
| `textSecondary` | `#5F6B64` | Secondary copy |
| `outline` | `#D6CCBB` | Borders and dividers |
| `error` | `#A33A2B` | Errors and destructive actions |
| `success` | `#3F6B4F` | Saved and confirmed |

Contrast: body text is `textPrimary` on `background` or `surface`; secondary
text is `textSecondary`, not a lighter gray. Clay is never used for long body
copy. Error and success are always paired with an icon or label, never color
alone.

## Typography

- **Inter** — UI, controls, labels, metadata.
- **Lora** — journal content, journal titles, and selected display headings.
  The serif is the product's voice; do not use it for buttons or dense UI.

Type scale (Material roles, sp):

| Role | Size / line | Face |
|---|---|---|
| Display small | 32 / 40 | Lora 600 |
| Headline medium | 28 / 36 | Lora 600 |
| Title large | 22 / 28 | Inter 600 |
| Title medium | 16 / 24 | Inter 600 |
| Body large (journal) | 18 / 30 | Lora 400 |
| Body medium | 15 / 24 | Inter 400 |
| Label large | 14 / 20 | Inter 600 |
| Label small | 12 / 16 | Inter 500 |

Journal measure: 60–72 characters; on a phone, keep 20–24 dp side margins.
Never set body copy below 14 sp. Respect system font scaling.

## Spacing and shape

- Spacing scale: 4, 8, 12, 16, 24, 32, 48.
- Screen horizontal padding: 20–24 dp.
- Group related items tightly; separate groups generously.
- Cards: 16 dp radius, surface color, one 1 dp outline. No wide shadow plus
  border. No nested cards.
- Inputs: 12 dp radius, filled surface, visible label.
- Buttons: 12 dp radius, 48 dp minimum height.
- FAB: one per screen, only for the primary writing action.

## Motion

- 180–240 ms, ease-out. One authored moment per screen.
- Journal save status cross-fades between "Menyimpan", "Tersimpan", "Gagal".
- Message bubbles fade and rise 8 dp on arrival.
- Respect `MediaQuery.disableAnimations` / Android Remove animations.
- Never animate layout dimensions when a transform or opacity will do.

## Components

- **Navigation:** Material 3 `NavigationBar` on compact width; rail on
  expanded widths. Four destinations when Insights ships; three in Phase 1.
- **Journal card:** title (Inter 600), excerpt (Inter 400), date (label), draft
  chip. Whole card is one tap target; no nested buttons.
- **Editor:** title field, status line, generous writing area. Save status is
  always visible. Destructive exit asks before discarding.
- **Chat:** user messages in a quiet primary-container tint; assistant messages
  on surface. AI is always labeled by position and icon, not by a fake avatar.
- **Insight:** title, summary, observation, interpretation, optional hypothesis,
  confidence label, evidence rows, reflection question, feedback actions.
- **Forms:** visible labels, errors next to the field, helper text where useful.
  Do not rely on placeholder-only labels.
- **Empty states:** one sentence, one action, no illustration-as-decoration.
- **Errors:** name the problem and the recovery. Keep the user's draft.

## Accessibility

- 48×48 dp minimum touch targets with 8 dp separation.
- Body contrast ≥ 4.5:1; large text ≥ 3:1.
- Semantic labels for icon-only actions.
- Support text scaling; avoid fixed-height text containers.
- Focus states visible; keyboard navigation works on web.
- No meaning conveyed by color alone.

## Copy

- Indonesian, plain, warm, and specific.
- Controls name their action: "Simpan draf", "Terbitkan", "Hapus jurnal".
- Avoid "AI magic", "perfect", "streak", "gagal menjadi lebih baik".
- AI output is an interpretation, never a fact.

## Phase 1 anti-patterns

- No Insights charts or scores yet.
- No offline database, sync badges, or conflict UI before Phase 3.
- No journal analysis actions before Phase 4.
- No real journal content in screenshots, tests, or logs.
