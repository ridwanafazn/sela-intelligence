# SELA Mobile

Flutter client for SELA, a private AI journaling and reflection companion.
The backend lives in a separate repository: `sela-server`.

## Status

**Phase 4 - Post-MVP Depth, on-device scope code complete.** A signed release
APK (`1.4.3+11`) is built for sideloading against the hosted VPS backend at
`https://api.191.222.34.92.sslip.io/api/v1`. Android on-device validation is
**partial**: a Galaxy A35 passed install, session restore, auth, online/offline
journal create, Companion citations/feedback, continuous chat, conversation
rename/delete, and the Indonesian empty-insight message. The hosted-URL APK
restored its session and reached `/journal-changes` on the VPS. Full sign-off,
remote push, English localization, Play Console, and legal review remain
external. The backend is complete through Phase 4B.

Implemented in this repository:

- GoRouter with centralized authentication redirects and a stateful bottom
  navigation shell.
- Register, login, refresh, logout, session restore, and account deletion with
  `flutter_secure_storage`.
- Journal list, monthly calendar, search, status and date filters, cursor pagination, detail,
  create, edit, delete, server-side draft autosave after two seconds, save
  status, optimistic concurrency (`If-Match`), and unsaved-changes protection.
- Companion conversation list, continuous chat, idempotent sends, rename, and
  delete. Each message can be edited, asked again from that point, or deleted
  with its reply (needs a server with schema 30).
- Profile overview, editing, privacy center, legal consent, export, and
  entitlement display.
- Insights list, request, polling, detail, evidence, feedback, delete, and
  schedule controls.
- Memory list, detail, sources, review actions, delete, and sensitive consent.
- Unified search across journals, memories, insights, and analyses.
- Journal analysis request, polling, inspection, stale state, and delete.
- Email verification, password reset, session inventory, and revoke-all.
- Offline L1: encrypted SQLCipher cache/outbox, sync on resume/reconnect,
  `journal-changes` cursor merge, conflict detection/resolution UI, offline
  indicators, and local cleanup on logout/deletion.
- Phase 4 encrypted read cache for successful JSON GET responses, with offline
  fallback across Companion, memories, insights, search, profile, privacy,
  sessions, and analysis.
- Memory graph with category hubs, source counts, sensitive markers, and
  conflict edges.
- Local insight reminders with notification permission, reboot persistence,
  and logout cancellation.
- Release signing, Android network-security allowlist for local staging, and a
  sideload-ready APK.
- Content-safe telemetry hooks and a safe error fallback.
- Accessibility semantics on primary controls and journal tiles.
- Legal/privacy and deletion disclosure screens.
- Welcome and privacy/AI onboarding.
- Flat app icon: cobalt field, two mirrored white page-like forms; no text, dot,
  gradient, or gloss; adaptive Android icon and legacy mipmaps.
- Portfolio screenshot set in `assets/portfolio/` using the synthetic Raka
  Pratama persona across five weeks, with weekly and monthly insights.
- v3.1 design (`DESIGN.md`, ADR-0003): Figtree static cuts, Material Symbols
  Rounded, floating navigation, writing openers, daily reminder, and PIN app
  lock. Released as 1.5.0 and tested by hand on a Galaxy A35; open findings are
  in `docs/testing/backlog-a35-2026-12-05.md`.
- Recurring themes on home and in Pola, theme detail with rename, merge, and
  delete, topics on an entry, pasting older writing, and a theme consent switch.
  Needs a server with schema 26, which the hosted backend runs; older servers
  hide these without an error.
- Call buttons under Companion replies that point to emergency numbers.
- Unit and widget tests for themes, app lock, reminder, templates, auth, models,
  router boot, autosave, consent, phase-2 screens, offline sync, read cache,
  memory graph, and Companion citations.

Not included yet:

- Full Android device sign-off. Partial Galaxy A35 validation has passed; see
  `docs/testing/android-device-validation.md` for the remaining gates. The
  release APK is at `docs/release/apk-install.md`.
- Remote push delivery (FCM/APNs) and backend device-token storage.
- English localization; the beta UI is Indonesian-first.
- Play Store internal/closed testing, store assets, and final legal review.
- Cost/model optimization and hosted scheduler/alerts.

## Authoritative documents

Backend behavior is canonical in `sela-server` and synchronized into this
repository as read-only snapshots:

```text
docs/backend/openapi.yaml
docs/backend/06-api-contract.md
docs/backend/09-roadmap.md
docs/backend/19-journal-analysis.md
docs/backend/20-phase-4b.md
docs/backend/SYNC.md
```

Sync before changing API models or repositories:

```powershell
.\tool\sync_backend_docs.ps1
```

Current baseline: app `1.5.0`, server `0.3.0`, OpenAPI `1.10.0`, schema `26`,
all deployed. The active staging path is the hosted VPS with Neon, OpenRouter,
Ollama, and Brevo; local Docker remains a fallback and GCP is deferred.

Mobile Flutter specifications remain in `docs/flutter/`. Phase 2 implementation
details are in `docs/flutter/05-phase-2-implementation.md`; Phase 3 hardening is
in `docs/flutter/06-phase-3-beta-hardening.md`; Phase 4 depth work is in
`docs/flutter/07-phase-4-post-mvp.md`. Release gates are in `docs/release/`.
Product truth and design decisions are local in `PRODUCT.md` and `DESIGN.md`.

See `docs/README.md` for the documentation map.

## Technology

- Flutter 3.47 / Dart 3.13.
- Riverpod 3 for state and dependency injection.
- GoRouter for navigation.
- Dio for HTTP with single-flight refresh-token retry.
- `flutter_secure_storage` for tokens.
- `shared_preferences` reserved for non-sensitive preferences.
- `intl` and Flutter localizations for Indonesian.
- Figtree (OFL), static cuts from `github.com/erikdkennedy/figtree`, for
  display, UI, and long-form journal content.
- Material Symbols Rounded for the icon family.

## Design direction

Light mode, cool and compact, colour with a job, no gradients, gloss, or blur. `DESIGN.md` holds the tokens, type, sizes, and rules;
`PRODUCT.md` holds product truth and phase context.

## Run the backend locally

The verified staging path is in `sela-server`:

```powershell
cd C:\Users\Ridwan\Git-v2\sela-server
.\scripts\staging-local-init.ps1
.\scripts\staging-local.ps1 up
```

For a direct local API process:

```powershell
docker compose up -d
go run ./cmd/migrate up
go run ./cmd/api
```

The local staging API is usually exposed at `http://127.0.0.1:18080/api/v1`.
The direct local API uses `http://127.0.0.1:8080/api/v1`. Check
`docs/backend/SYNC.md` and the backend `README.md` before wiring a base URL.

The API does not send CORS headers because the production target is native
Android. For browser development, run the local proxy from this repository:

```powershell
python tool/dev_proxy.py --port 8081 --target http://127.0.0.1:8080
```

Then:

```powershell
flutter run -d chrome `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
```

Use synthetic accounts and synthetic journal content only.

For deterministic memory and insight data, use the mock provider from
`sela-server/scripts/mock-llm.py` and start the API with
`AI_PROVIDER=openai`, `AI_BASE_URL=http://sela-mock-llm:9090/v1`,
`AI_API_KEY=test`, and `AI_MODEL=mock-model`.

## Android later

With the Galaxy A35 connected over USB:

```powershell
adb reverse tcp:8080 tcp:8080
flutter run -d <device-id> `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1
```

The emulator can use `http://10.0.2.2:8080/api/v1`. Cleartext HTTP is for debug
builds only; release builds must use HTTPS.

## Quality checks

```powershell
dart format .
flutter analyze
flutter test
flutter build web `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1
```

Visual checks can be captured at a mobile viewport with the local Chrome
DevTools helper:

```powershell
node tool/cdp_screenshot.mjs <url> <output.png> 9223 390 844
```

`tool/cdp_flow.mjs` drives the login and core screens against a local backend.

## Preview without a server

`lib/demo/main_demo.dart` runs the real screens in a browser with synthetic
data only. It is never imported by `lib/main.dart`.

```powershell
flutter build web -t lib/demo/main_demo.dart --dart-define=SKIP_SPLASH=true --no-web-resources-cdn
```

```powershell
python -m http.server 8765 --bind 127.0.0.1 --directory build/web
```

Switches: `LOGGED_OUT`, `SKIP_SPLASH`, `LOCKED` (PIN 2580), `DAY_ONE` (one
entry, themes not yet allowed), `TEXT_SCALE` (browser only; it drops the status
bar inset on Android). The browser may keep the previous build; reload with
Ctrl+Shift+R after rebuilding.

### On an Android emulator

`NATIVE` keeps the real secure storage and notifications, so app lock and the
daily reminder can be tried without a server. `SELA_PROTO=1` gives the build its
own application ID, so it never replaces SELA. In PowerShell:

```powershell
$env:SELA_PROTO = "1"; flutter build apk --release -t lib/demo/main_demo.dart --dart-define=NATIVE=true --target-platform android-x64; Remove-Item Env:SELA_PROTO
```

This overwrites `build/app/outputs/flutter-apk/app-release.apk`. Build the
production APK again before sharing that file. For large text, set the
emulator's font size instead of `TEXT_SCALE`.

## Design skills

Project skills are installed through `skills.sh` and recorded in
`skills-lock.json`:

- `pbakaus/impeccable` â€” used for its craft floor, Operate-mode rules, and
  Android guidance. Its launcher downloads a binary and has a Snyk critical
  finding, so the binary is **not executed**; only the Markdown guidance is
  used.
- `nextlevelbuilder/ui-ux-pro-max-skill` â€” Snyk Pass; used for its Flutter
  stack rules and UX guidance. Its generated landing-page/neumorphism palette
  was rejected as off-topic.

Restore skills on another machine:

```powershell
npx skills experimental_install
```

The installed `.agents/` directory is gitignored; the lock file is committed.

## API contract notes

- Envelope: `{ "data": ..., "pagination": { "next_cursor", "has_more" } }`.
- Errors: `{ "error": { "code", "message", "details", "request_id" } }`.
- `Idempotency-Key` is required for journal create, message send, and insight
  request.
- Journal update and delete require `If-Match` with the last known version.
- `429` responses carry `Retry-After`.
- Insight requests return `202` and are polled through `/insight-jobs/{id}`.
- `/themes` and `/journals/{id}/themes` answer `404` on servers older than
  schema 26; the app treats that as "no themes".
- `PUT /me/privacy` with `theme_extraction_enabled: true` also queues the newest
  30 published entries without themes.

## Security

- Do not use real journal content in development, tests, or screenshots.
- Tokens are stored with `flutter_secure_storage`; web storage is a development
  convenience, not the production boundary.
- Disable Android auto-backup or exclude secure storage before real use.
- The CORS proxy is development-only. Do not deploy it.
- Do not add provider keys, database credentials, or signing material to the
  app or repository.
