# Phase 3 Mobile - Beta Hardening

Date: 2026-11-21
Status: code complete and browser-build verified; Android device, Play Console,
and crash-provider gates remain external.

## 1. Scope

Phase 3 adds:

- offline journal cache and outbox,
- foreground/resume synchronization,
- `GET /journal-changes` cursor merge,
- conflict detection and resolution UI,
- offline/sync indicators,
- local cleanup on logout and account deletion,
- telemetry and crash hooks without content logging,
- accessibility semantics on primary controls,
- legal/privacy and account-deletion disclosures,
- release, signing, device-matrix, and Play Store checklists.

## 2. Offline L1 Architecture

Native path:

- SQLCipher database through `sqflite_sqlcipher`.
- Database key generated with `Random.secure`, stored in
  `flutter_secure_storage`.
- Cache tables:
  - `journal_cache`,
  - `journal_outbox`,
  - `sync_state`.
- The key and database are deleted on logout and account deletion.

Web fallback:

- Browser builds use an in-memory store with offline disabled.
- The browser remains online-only so journal content is never written to
  plain browser storage.
- This keeps the web build available for UI validation without weakening the
  native privacy model.

## 3. Sync Behavior

- Online reads cache the server response.
- Offline reads fall back to the encrypted cache.
- Create/update/delete while offline enqueue outbox operations.
- Create uses an idempotency key.
- Update/delete use the cached version with `If-Match`.
- On reconnect, the outbox is pushed before changes are pulled.
- `journal-changes` merges server changes using the stored cursor.
- A version conflict preserves the local copy and marks the entry.
- Conflict actions:
  - use the server version,
  - save the local version as a new entry.
- Sync runs on app resume, connectivity regain, and manual refresh.
- The journal list shows offline, pending, syncing, error, and conflict states.

## 4. Telemetry

`lib/core/observability/telemetry.dart` defines a provider-independent
`Telemetry` interface.

- Release default: no-op until a provider is selected.
- Debug: prints error type and event attributes only.
- No journal content, prompts, tokens, or email addresses are recorded.
- Global Flutter and platform error hooks are installed in `main.dart`.
- A safe fallback `ErrorWidget` avoids raw stack traces.

External gate: choose and configure a crash/analytics provider with privacy
review before closed beta.

## 5. Accessibility and Quality

- Tooltip controls expose button semantics.
- Journal tiles expose a descriptive semantics label including draft, pending,
  and conflict state.
- Bottom navigation exposes selected state and labels.
- Loading, empty, and error states are present on the new Phase 2/3 screens.
- Date formatting uses `id_ID`.
- UI copy is Indonesian-first for beta; English localization remains Phase 4.
- Manual accessibility, text-scale, and device checks remain external.

## 6. Release Readiness

Added:

- `docs/release/privacy-policy-draft.md`
- `docs/release/account-deletion-disclosure.md`
- `docs/release/play-store-checklist.md`
- `docs/release/signing.md`
- `docs/release/device-matrix.md`
- Android `INTERNET` permission.
- SQLCipher ProGuard rules.
- In-app legal/privacy and deletion disclosure draft.
- Release build remains debug-signed until a signing key is supplied.

External gates:

- final privacy policy and terms review,
- Google Play internal and closed testing,
- release signing key and Play App Signing,
- store listing assets,
- real crash/analytics provider,
- manual device/accessibility/performance pass,
- Android SQLCipher validation on a physical device.

## 7. Verification

- `flutter analyze` clean.
- 27 tests pass, including offline create/update/cache/conflict sync tests.
- `flutter build web --release` succeeds with the offline native package
  present but inactive on web.
- Android build/device validation was intentionally deferred at that time.
  Historical note (2026-12-02): partial Galaxy A35 validation later passed; see
  `docs/testing/android-device-validation.md`.
- Background API, proxy, static server, and test database were stopped after
  validation.
