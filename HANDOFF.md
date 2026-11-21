# SELA Mobile - Session Handoff

Last updated: 2026-11-21 (Phase 3 code complete)

## Current state

- Repository: `C:\Users\Ridwan\Git-v2\sela-mobile`
- Flutter: 3.47.0
- Phase: **Phase 3 - Beta Hardening**, code complete
- Browser build validated; Android device, SQLCipher device validation, Play
  Console, signing, and crash-provider gates are still external
- Backend: `C:\Users\Ridwan\Git-v2\sela-server`
  - OpenAPI `1.7.0`
  - database schema `21`
  - Phase 4A journal analysis complete
  - Phase 4B privacy center and unified search complete
  - verified local staging: Docker + Neon + OpenRouter + Ollama
  - GCP deferred
- Backend documentation snapshots: `docs/backend/`
- Contract sync: `.\tool\sync_backend_docs.ps1`

## Completed

- **Dawn Paper** visual direction: warm dawn gradients, soft orbs, floating
  pill navigation, Plus Jakarta Sans + Lora, and a clay signature rule.
- GoRouter with auth redirects and a stateful bottom navigation shell.
- Welcome/privacy onboarding.
- Register, login, refresh, logout, session restore, account deletion.
- Secure token storage and single-flight refresh handling.
- Journal list, search, status/date filters, pagination, detail, create, edit,
  delete, server-side draft autosave (2 s), save status, unsaved-changes guard,
  `If-Match`, and `Idempotency-Key`.
- Companion conversation list, chat, and idempotent sends.
- Profile overview, environment label, logout, and re-authenticated deletion.
- Dawn Paper design system with bundled Plus Jakarta Sans + Lora.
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
- 27 unit and widget tests pass.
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
flutter test        # 27 tests pass
flutter build web --release `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
flutter build apk --debug `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://10.0.2.2:8081/api/v1
```

Authenticated flow was captured at 390x844 against a local backend with the
mock LLM provider: welcome, register, journal list, insights, profile, memory,
privacy, search, journal analysis, schedule, sessions, and profile editing.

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
- Release builds still use debug signing. A real keystore is an external gate.
- Backend snapshots are read-only. Do not edit `docs/backend/*`; edit the
  backend repository and rerun `tool/sync_backend_docs.ps1`.
- `impeccable` has a Snyk critical finding because its launcher downloads a
  binary. The binary is not executed; only its Markdown guidance is used.

## Next steps

1. Run `.\tool\sync_backend_docs.ps1` and read `docs/backend/SYNC.md`.
2. Validate Phase 2/3 flows on the Galaxy A35 when device testing resumes.
3. Configure release signing, Play internal/closed testing, and a redacted
   crash/analytics provider.
4. Complete final legal/privacy review and store assets.
5. Phase 4 Flutter-native depth: push notifications, encrypted read cache,
   full offline-first, multi-device sync, and additional localization.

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
