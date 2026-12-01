# Phase 2 Mobile Implementation

Date: 2026-11-21
Status: code complete and browser-validated; Android/device validation deferred
at that time. Historical note (2026-12-02): partial Galaxy A35 validation later
passed; see `docs/testing/android-device-validation.md`.

## 1. Scope

Phase 2 completes the online Core MVP mobile experience against the backend
contract OpenAPI `1.7.0` and schema `21`.

Implemented:

- Insight list, request, polling, detail, evidence, feedback, delete, and
  schedule controls.
- Memory list, detail, sources, confirm/correct/reject/delete, and
  sensitive-memory consent.
- Editable profile preferences.
- Privacy center with AI context mode, legal/adult confirmation, and automatic
  memory-extraction control.
- Unified search across journals, memories, insights, and analyses.
- Journal analysis request, polling, inspection, stale state, and deletion.
- Email verification and resend.
- Password reset request and confirmation.
- Session inventory, single-session revoke, and revoke-all-others.
- Data export through the web download path.
- Entitlement display.

Not implemented:

- Android emulator or Galaxy A35 validation.
- Push notifications.
- Encrypted read cache and full offline-first.
- Multi-device conflict-resolution UI.
- Additional localization beyond the current Indonesian-first UI.

## 2. Navigation

Bottom navigation now has four sections:

1. Jurnal
2. Insight
3. Companion
4. Profil

Additional routes:

- `/insights`, `/insights/:id`, `/insights/schedule`
- `/memories`, `/memories/:id`
- `/privacy-center`
- `/sessions`
- `/search`
- `/profile/edit`
- `/journal/:id/analysis`
- `/forgot-password`

## 3. Backend Integration

New repositories:

- `insight_repository.dart`
- `memory_repository.dart`
- `search_repository.dart`
- `journal_analysis_repository.dart`
- `account_repository.dart`

Extended auth repository:

- profile update,
- email verification,
- password reset,
- sessions and revocation.

The browser development proxy now supports `PUT` for consent, privacy, memory,
schedule, and profile updates.

## 4. Browser Validation

Validated with a static web build served on `127.0.0.1:8096`, a local API on
`127.0.0.1:8080`, and the CORS proxy on `127.0.0.1:8081`.

Screens verified at 390x844:

- welcome, register, journal list
- insights list and detail
- profile and profile edit
- memory list and detail
- privacy center and consent dialog
- unified search with real results
- journal analysis
- insight schedule
- sessions
- forgot-password route (public only)

Android was intentionally not started.

## 5. Test Coverage

- 21 Flutter tests pass.
- Model parsing coverage for memory, insight, analysis, search, privacy, and
  entitlement.
- Auth controller coverage for profile update, email verification, and resend.
- Widget coverage for legal consent and insight empty-state loading.

## 6. Remaining Work

- Android emulator and Galaxy A35 validation.
- Push notification backend and provider credentials.
- Drift + SQLCipher offline L1 and conflict UI.
- Encrypted read cache and multi-device sync.
- Localization and accessibility passes.
- Live backend staging validation with the Android target.
