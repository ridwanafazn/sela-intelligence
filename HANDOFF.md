# SELA Mobile - Session Handoff

Last updated: 2026-11-21 (backend Phase 4B sync)

## Current state

- Repository: `C:\Users\Ridwan\Git-v2\sela-mobile`
- Flutter: 3.47.0
- Phase: **Phase 1 - Walking Skeleton**, mobile code complete
- Staging deployment and Android-device validation are still pending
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
- Unit and widget tests for auth, models, router boot, and journal autosave.
- Local CORS proxy and Chrome DevTools screenshot/flow helpers.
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
flutter test        # 12 tests pass
flutter build web --release `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
flutter build apk --debug `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://10.0.2.2:8081/api/v1
```

Authenticated flow was captured at 390x844 against a local backend with the
mock LLM provider: welcome, login, journal list, detail, draft autosave,
Companion, and profile.

## Known deviations

- The browser harness is a development convenience. The production target is
  Android. The debug APK builds, but Phase 1 is not complete until the flow runs
  on an emulator or the Galaxy A35. Device testing is scheduled for the next
  test cycle.
- The shell currently exposes Journal, Companion, and Profile. Insights,
  memory review, privacy center, and search are not shown as fake tabs.
- Backend snapshots are read-only. Do not edit `docs/backend/*`; edit the
  backend repository and rerun `tool/sync_backend_docs.ps1`.
- `impeccable` has a Snyk critical finding because its launcher downloads a
  binary. The binary is not executed; only its Markdown guidance is used.

## Next steps

1. Run `.\tool\sync_backend_docs.ps1` and read `docs/backend/SYNC.md`.
2. Finish Phase 2 mobile: insights, memory review, profile preferences,
   schedule controls, and sensitive-memory consent.
3. Add the new backend surfaces:
   - email verification and password reset,
   - session inventory and revoke-all,
   - privacy center,
   - unified search,
   - journal analysis,
   - data export and entitlement.
4. Run the core flow against local staging and the Galaxy A35.
5. Phase 3: Drift + SQLCipher outbox, sync, conflict UI, observability,
   accessibility/localization passes, Play closed testing.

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
