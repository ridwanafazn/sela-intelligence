# SELA Mobile - Session Handoff

Last updated: 2026-12-01 (Companion citations/feedback; backend launch freeze)

## Current state

- Repository: `C:\Users\Ridwan\Git-v2\sela-mobile`
- Flutter: 3.47.0
- Phase: **Phase 4 - Post-MVP Depth**, on-device scope code complete
- Signed release APK built for sideloading against local staging
- Browser build validated; Android on-device validation, remote push provider,
  English localization, Play Console, and legal review remain external
- Backend: `C:\Users\Ridwan\Git-v2\sela-server`
  - OpenAPI `1.8.0`
  - database schema `25`
  - Phase 4A journal analysis complete
  - Phase 4B privacy center and unified search complete
  - RAG P0–P3 engineering and P4.1 complete; P4.2 paused for launch freeze
  - verified local staging: Docker + Neon + OpenRouter + Ollama
  - GCP deferred
- Backend documentation snapshots: `docs/backend/`
- Contract sync: `.\tool\sync_backend_docs.ps1`

## Completed

- **Night Periwinkle** visual direction: off-white light, deep navy panels,
  periwinkle/lavender tints, floating indigo pill navigation, Poppins + Nunito
  Sans, a violet-to-periwinkle current rule, and a fully matte surface system.
- GoRouter with auth redirects and a stateful bottom navigation shell.
- Welcome/privacy onboarding.
- Register, login, refresh, logout, session restore, account deletion.
- Email verification gate: unverified sessions are routed to a token-entry
  screen and cannot reach journal/AI routes until confirmed.
- Secure token storage and single-flight refresh handling.
- Journal list, monthly calendar, search, status/date filters, pagination, detail, create, edit,
  delete, server-side draft autosave (2 s), save status, unsaved-changes guard,
  `If-Match`, and `Idempotency-Key`.
- Companion conversation list, chat, and idempotent sends.
- Profile overview, environment label, logout, and re-authenticated deletion.
- Night Periwinkle design system with bundled Poppins + Nunito Sans and
  Material Symbols Rounded icons.
- Matte SELA launcher icon: navy rounded square, open-journal mark in
  periwinkle/lavender with a mint dot, adaptive and legacy Android assets.
- Portfolio screenshot set in `assets/portfolio/`: Raka Pratama synthetic
  persona, five weeks of journals, doomscrolling and pod coping patterns,
  calendar, weekly/monthly insights, memory, and profile; 2x and 3x PNGs plus a
  contact sheet.
- `PRODUCT.md`, `DESIGN.md`, and `MOBILE-PHASES.md`.
- Backend contract snapshots and sync tooling in `docs/backend/` and
  `tool/sync_backend_docs.ps1`.
- Insights list, request, polling, detail, evidence, feedback, delete, and
  schedule controls.
- Memory list, detail, sources, review actions, delete, and sensitive consent.
- Profile editing, privacy center, legal/adult consent, and export.
- Unified search across journals, memories, insights, and analyses.
- Journal analysis request, polling, inspection, stale state, and delete.
- Email verification, password reset, and session management.
- Phase 3 offline L1:
  - encrypted SQLCipher cache and outbox,
  - secure-storage database key,
  - offline create/update/delete,
  - sync on resume/reconnect,
  - journal-changes cursor merge,
  - conflict detection and resolution UI,
  - offline/sync indicators,
  - local cleanup on logout and account deletion.
- Telemetry hooks with content-safe events and a safe error widget.
- Accessibility semantics on primary controls and journal tiles.
- Legal/privacy and deletion disclosure screens.
- Release docs: privacy draft, deletion disclosure, Play checklist, signing,
  device matrix.
- Phase 4:
  - Companion journal citations (bounded source cards in chat),
  - Companion helpful/source-correct feedback against
    `POST /messages/{messageId}/feedback`,
  - encrypted read cache for all successful JSON GET responses,
  - offline reads for Companion, memories, insights, search, profile, privacy,
    sessions, and analysis,
  - memory graph at `/memories/graph`,
  - local insight reminders with notification permission, reboot receivers,
    and logout cancellation,
  - release signing from `android/key.properties`,
  - Android network-security allowlist for local staging,
  - version `1.3.3+7`.
- 34 unit and widget tests pass, including Companion source parsing,
  read-cache offline fallback, and memory graph rendering.
- Local CORS proxy and Chrome DevTools screenshot/flow helpers, including PUT
  support for consent and privacy updates.
- Browser validation at 390x844 with seeded journal, memory, insight, and
  analysis data.
- A debug APK build completed before the final visual pass. Rebuild and test on
  Android at the next test cycle.

## Backend available to mobile

- Auth: register, login, refresh, logout, email verification, password reset,
  session inventory, revoke-one, revoke-others.
- Account: profile, communication preferences, export, consent, entitlement,
  deletion.
- Journals: CRUD, drafts, search, versioning, tombstones, `journal-changes`.
- Companion: conversations, messages, safety handling, privacy-aware context.
- Memory: candidates, review, feedback, sources, sensitive-memory consent.
- Insights: async generation, polling, evidence, feedback, schedules.
- Analysis: request, poll, inspect, stale state, delete.
- Privacy: context modes and automatic memory-extraction control.
- Search: unified journals, memories, insights, analyses.

## Verification

```powershell
dart format .
flutter analyze     # clean
flutter test        # 34 tests pass
flutter build web --release `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

# Signed release APK for sideloading (local staging via LAN)
flutter build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=http://192.168.0.106:18080/api/v1
```

APK: `build/app/outputs/flutter-apk/app-release.apk`.
Keystore: `C:\Users\Ridwan\sela-release\sela-release.jks` (outside repo).
`android/key.properties` is gitignored.

Authenticated flow was captured at 390x844 against a local backend with the
mock LLM provider: welcome, register, journal list, insights, profile, memory,
privacy, search, journal analysis, schedule, sessions, and profile editing.

## Device validation

- Galaxy A35 physical (`SM-A356E`, Android 16) partial validation passed on
  2026-12-01: install/launch, session restore, online/offline journal create,
  reconnect, Companion citations, and helpful/source-correct feedback.
- Remaining: conflict UI, notifications/reboot, deletion cleanup, memory/
  insight/privacy/search/analysis, text scale, performance, long offline queue.
- Runbook and evidence checklist:
  `docs/testing/android-device-validation.md`.
- Emulator `Medium_Phone_API_36.1` remains available for runtime smoke, not
  final sign-off.

## Known deviations

- The browser harness is a development convenience. The production target is
  Android. The debug APK builds, but Phase 2 is not fully validated until the
  flow runs on an emulator or the Galaxy A35. Device testing is scheduled for
  the next test cycle.
- The shell exposes Journal, Insight, Companion, and Profile.
- Phase 2 and Phase 3 were validated in Chrome/web only. Android is
  intentionally deferred.
- Browser builds use an in-memory offline store with offline disabled, so
  journal content is never written to plain browser storage.
- SQLCipher native path compiles and is covered by sync unit tests, but has not
  been validated on a physical Android device.
- The release APK uses a local release keystore and is intended for sideloading,
  not Play Store distribution. Keep `key.properties` and the keystore safe.
- The APK points to `http://192.168.0.106:18080/api/v1`, so the phone must be on
  the same Wi-Fi and the local staging stack must be running.
- Remote push is not implemented; insight reminders are local notifications
  scheduled from the server-provided `next_run_at`.
- Backend snapshots are read-only. Do not edit `docs/backend/*`; edit the
  backend repository and rerun `tool/sync_backend_docs.ps1`.
- `impeccable` has a Snyk critical finding because its launcher downloads a
  binary. The binary is not executed; only its Markdown guidance is used.

## Next steps

1. Install the rebuilt signed APK on the Galaxy A35 and run
   `docs/testing/android-device-validation.md`: login, journal offline
   create/update/delete, sync, conflict UI, Companion citations/feedback,
   memory graph, and insight reminders. Emulator smoke is not final sign-off.
2. Configure remote push (backend device tokens + FCM/APNs) if notifications
   must arrive without opening the app.
3. Complete English localization, cost/model optimization, and hosted
   scheduler/alerts.
4. Configure Play internal/closed testing, a redacted crash/analytics provider,
   and final legal/privacy review.

## Useful commands

```powershell
# Backend contract sync
.\tool\sync_backend_docs.ps1

# Backend local staging
cd C:\Users\Ridwan\Git-v2\sela-server
.\scripts\staging-local.ps1 up

# Browser proxy
cd C:\Users\Ridwan\Git-v2\sela-mobile
python tool/dev_proxy.py --port 8081 --target http://127.0.0.1:18080

# App
flutter run -d chrome `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

# Visual verification
node tool/cdp_screenshot.mjs "http://127.0.0.1:8095/#/welcome" "build/screens/welcome.png" 9223 390 844
node tool/cdp_flow.mjs "http://127.0.0.1:8095" "<journal-id>" "build/screens" 9223
```
