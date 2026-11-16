# SELA Mobile — Session Handoff

Last updated: 2026-11-16

## Current state

- Repository: `C:\Users\Ridwan\Git-v2\sela-mobile`
- Flutter: 3.47.0
- Phase: **Phase 1 — Walking Skeleton**, mobile code complete
- Staging deployment and Android-device validation are still pending
- Backend: `C:\Users\Ridwan\Git-v2\sela-server`, frozen Phase 2, schema v16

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
- Read-only copies of the canonical mobile docs in `docs/flutter/` and
  `docs/shared/09-roadmap.md`; see `docs/README.md`.
- Unit and widget tests for auth, models, router boot, and journal autosave.
- Local CORS proxy and Chrome DevTools screenshot/flow helpers.
- A debug APK build completed before the final visual pass. Rebuild and test on
  Android at the next test cycle.

## Verification

```powershell
dart format .
flutter analyze     # clean
flutter test        # 12 tests pass
flutter build web --release \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
flutter build apk --debug \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://10.0.2.2:8081/api/v1
```

Authenticated flow was captured at 390×844 against a local backend with the
mock LLM provider: welcome, login, journal list, detail, draft autosave,
Companion, and profile.

## Known deviations

- The browser harness is a development convenience. The production target is
  Android. The debug APK builds, but Phase 1 is not complete until the flow runs
  on an emulator or the Galaxy A35. Device testing is scheduled for the next
  test cycle.
- The shell currently exposes Journal, Companion, and Profile. Insights is
  Phase 2 and is not shown as a fake tab.
- The documentation package ships OpenAPI 1.2.0; the backend repository is
  1.3.0. Use the backend contract until the documentation is reconciled.
- `impeccable` has a Snyk critical finding because its launcher downloads a
  binary. The binary is not executed; only its Markdown guidance is used.

## Next steps

1. Deploy staging once billing is active (`sela-server/docs/backend/13-staging-runbook.md`).
2. Run the same core flow against staging and on the Galaxy A35.
3. Start Phase 2: Insights, memory review, profile preferences.
4. Phase 3: Drift + SQLCipher outbox, sync, conflict UI, observability,
   accessibility/localization passes, Play closed testing.

## Useful commands

```powershell
# Backend
docker compose up -d
go run ./cmd/migrate up
go run ./cmd/api

# Browser proxy
python tool/dev_proxy.py --port 8081 --target http://127.0.0.1:8080

# App
flutter run -d chrome `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

# Visual verification
node tool/cdp_screenshot.mjs "http://127.0.0.1:8095/#/welcome" "build/screens/welcome.png" 9223 390 844
node tool/cdp_flow.mjs "http://127.0.0.1:8095" "<journal-id>" "build/screens" 9223
```
