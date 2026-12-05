# SELA — Product Context

**Tagline:** A space to understand yourself.

**Philosophy:** Remember. Understand. Grow.

## What SELA is

SELA is a private AI journaling and reflection companion. The journal is the
primary source of personal context. The Companion helps the user reflect, and
Insights surface evidence-backed patterns over time.

The product is not a productivity scoreboard, a diagnosis tool, or a
replacement for professional care.

## Primary modules

1. Journal — write, draft, publish, revisit, paste older writing.
2. Companion — a continuous reflective conversation.
3. Pola — recurring themes the user can correct, plus asynchronous,
   evidence-backed insights.
4. Profile — identity, preferences, memory, privacy, account deletion.

## Audience and context

- Indonesian adults who want a calm, private place to reflect.
- Primary device: Android phone (Samsung Galaxy A35).
- Writing often happens in quiet, private moments, sometimes at night.
- Emotional context can be sensitive. The interface must never feel clinical,
  intrusive, or judgmental.

## The problem to solve

"I have written a lot, but I cannot see the pattern." Home answers it with the
themes that keep coming back, each tied to the user's own entries.

## Visual character

Light, cool, compact, and lively through colour that means something: one navy
pattern card, four theme colours, date tiles, and Figtree. No gradients, gloss,
blur, streaks, scores, or gamification. See `DESIGN.md`.

## Writing and habit

- An entry need not be about today: an old memory or a passing thought counts.
  Writing starts blank; title, topic, and opener are optional.
- Four optional one-line openers behind "Butuh pemantik?": Yang menguras, Yang
  ngebantu, Yang aku syukuri, Yang muter di kepala.
- Older writing can be pasted in with the date it was written.
- Themes are read by AI only after the user allows it, and every theme can be
  corrected by hand.
- Optional daily reminder and a PIN app lock, both kept on the phone.

## Product principles

- Journal first. Writing must be the lowest-friction action.
- Simple interface, intelligent system. Do not expose retrieval, embeddings,
  prompt construction, or provider details.
- Evidence-aware. Insights separate observation, interpretation, and
  uncertainty.
- User agency. Memories and insights can be reviewed, corrected, rejected, and
  deleted.
- Privacy by default. No real journal content in analytics, logs, or previews.
- Calm, not competitive. No streaks, scores, leaderboards, or shame.
- Crisis resources are always free and never buried.

## Phase context

Phase 1 - Walking Skeleton is code-complete and awaiting staging and
Android-device validation:

- Flutter shell, theme, and routing.
- Authentication and secure token storage.
- API client, error mapping, and token refresh.
- Journal list, editor, detail, search, and server-side draft autosave.
- Loading, empty, error, and offline/network states.

The backend is complete through Phase 4B: OpenAPI `1.7.0`, schema `21`,
per-entry journal analysis, privacy preferences, and unified search.

Phase 2 - Core MVP is code complete and browser-validated:

- Insights, memory review, and schedule controls.
- Profile preferences, sensitive-memory consent, and the privacy center.
- Email verification, password reset, session inventory, and revoke-all.
- Unified search and the journal-analysis screen.
- Data export and entitlement display.

Phase 3 - Beta Hardening is code complete:

- encrypted SQLCipher offline cache and outbox,
- sync on resume/reconnect and conflict resolution,
- content-safe telemetry hooks,
- accessibility semantics and Indonesian-first localization,
- legal/privacy and deletion disclosure screens,
- release, signing, and device documentation.

Phase 4 - Post-MVP Depth on-device scope is code complete:

- encrypted read cache for all GET surfaces,
- offline reads for Companion, memories, insights, search, and analysis,
- memory graph,
- local insight reminders,
- signed release APK for sideloading.

The remaining gates are external: Android on-device validation, remote FCM/APNs
push, English localization, Play Console testing, crash/analytics provider,
cost/model optimization, and final legal review.

## Constraints

- Do not implement AI reasoning in the client.
- Do not hardcode provider keys or backend secrets.
- Do not persist journal content locally in Phase 1.
- Do not mark a draft as saved remotely before the backend confirms it.
- Do not use real journal data in development.
