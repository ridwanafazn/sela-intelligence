# SELA Mobile

Flutter client for SELA, a private AI journaling and reflection companion.
The backend lives in a separate repository: `sela-server`.

## Status

**Phase 1 — Walking Skeleton, mobile code complete.** The staging deployment
gate and Android-device validation are still pending.

Implemented in this repository:

- GoRouter with centralized authentication redirects and a stateful bottom
  navigation shell.
- Register, login, refresh, logout, session restore, and account deletion with
  `flutter_secure_storage`.
- Journal list, search, status and date filters, cursor pagination, detail,
  create, edit, delete, server-side draft autosave after two seconds, save
  status, optimistic concurrency (`If-Match`), and unsaved-changes protection.
- Companion conversation list, chat, and idempotent message sending.
- Profile overview, logout, and re-authenticated account deletion.
- Welcome and privacy/AI onboarding.
- Dawn Paper design system: warm gradients, soft orbs, floating pill
  navigation, and bundled Plus Jakarta Sans + Lora fonts.
- Unit and widget tests for auth, models, router boot, and journal autosave.

Not included yet:

- Insights module and memory controls (Phase 2).
- Android emulator/device validation. A debug APK build completed before the
  final visual pass; rebuild and validate at the next test cycle.
- Offline journal database and sync (Phase 3).
- Payments, push notifications, analytics, and crash reporting.

## Authoritative documents

The project documentation package is maintained outside this repository:

```text
C:\Users\Ridwan\Documents\Default Project\sela-documentation
```

Read-only reference copies are included locally:

- `docs/flutter/01-development-guide.md`
- `docs/flutter/02-ui-ux-specification.md`
- `docs/flutter/03-mobile-implementation.md`
- `docs/flutter/04-testing-and-release.md`
- `docs/shared/09-roadmap.md`

The copies are described in `docs/README.md`. The canonical package remains the
source of truth; update it and re-copy rather than editing the local copies.

The documentation package ships OpenAPI **1.2.0**. The implemented backend
repository `sela-server` is at **1.3.0** with the same paths plus newer error
details. Treat `sela-server/docs/shared/openapi.yaml` as canonical until the
documentation package is reconciled.

Product truth and design decisions are recorded locally in `PRODUCT.md` and
`DESIGN.md`.

## Technology

- Flutter 3.47 / Dart 3.13.
- Riverpod 3 for state and dependency injection.
- GoRouter for navigation.
- Dio for HTTP with single-flight refresh-token retry.
- `flutter_secure_storage` for tokens.
- `shared_preferences` reserved for non-sensitive preferences.
- `intl` and Flutter localizations for Indonesian.
- Plus Jakarta Sans for UI and headlines; Lora for journal writing and reading.

## Design direction

**Dawn Paper.** Warm cream paper, forest ink, peach and lavender dawn gradients,
soft orbs, generous 24 dp surfaces, a floating pill navigation bar, and a clay
rule as the recurring signature. The character is soft, friendly, and premium
like the reference wellness app, without copying its purple palette or adding
streak/score mechanics.

`DESIGN.md` holds the tokens, type scale, shape, motion, and anti-patterns.
`PRODUCT.md` holds product truth and phase context.

## Run the backend locally

In `sela-server`:

```powershell
docker compose up -d
go run ./cmd/migrate up

# Terminal 1
go run ./cmd/api
```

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

## Design skills

Project skills are installed through `skills.sh` and recorded in
`skills-lock.json`:

- `pbakaus/impeccable` — used for its craft floor, Operate-mode rules, and
  Android guidance. Its launcher downloads a binary and has a Snyk critical
  finding, so the binary is **not executed**; only the Markdown guidance is
  used.
- `nextlevelbuilder/ui-ux-pro-max-skill` — Snyk Pass; used for its Flutter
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

## Security

- Do not use real journal content in development, tests, or screenshots.
- Tokens are stored with `flutter_secure_storage`; web storage is a development
  convenience, not the production boundary.
- Disable Android auto-backup or exclude secure storage before real use.
- The CORS proxy is development-only. Do not deploy it.
- Do not add provider keys, database credentials, or signing material to the
  app or repository.
