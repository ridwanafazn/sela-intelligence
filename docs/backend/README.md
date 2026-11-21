# Backend Contract Snapshots

This directory contains read-only snapshots of the backend documentation for
mobile development. The backend repository is canonical:

```text
C:\Users\Ridwan\Git-v2\sela-server
```

## Sync

Run from the mobile repository root:

```powershell
.\tool\sync_backend_docs.ps1
```

Optional source override:

```powershell
.\tool\sync_backend_docs.ps1 -BackendRoot D:\src\sela-server
```

The script copies the contract, database, AI, security, operations, roadmap,
vision decisions, focus phase, pre-public, journal analysis, and Phase 4B
documents. It also writes:

- `docs/backend/openapi.yaml` — machine-readable API contract,
- `docs/backend/SYNC.md` — source commit, OpenAPI version, schema version,
- `docs/backend/HANDOFF.snapshot.md` — backend handoff at sync time.

Do not edit these copies by hand. Edit the backend documents and re-run the
script.

## Reading order

1. `SYNC.md` — current versions and source commit.
2. `openapi.yaml` — routes, schemas, status codes.
3. `06-api-contract.md` — behavior, idempotency, privacy and phase rules.
4. `09-roadmap.md` — backend phase position.
5. `19-journal-analysis.md` — per-entry analysis contract.
6. `20-phase-4b.md` — privacy preferences and unified search.
7. `HANDOFF.snapshot.md` — current backend state.

## Rules

- The backend repository remains the source of truth.
- A mobile feature is not implementation-ready until its endpoint exists in
  `openapi.yaml` and the backend tests pass.
- When a backend contract changes, run the sync script before updating Dart
  models or repositories.
- Never copy backend secrets, `.env` files, or provider keys into this
  directory.
- Historical backend snapshots (`10-phase-2-freeze.md` and
  `14-staging-validation.md`) are not copied here; use the current documents.

## Validation

Backend validation commands:

```powershell
cd C:\Users\Ridwan\Git-v2\sela-server
go test ./...
go test -tags=integration ./...
go vet ./...
npx --yes @redocly/cli@2.78.0 lint docs/shared/openapi.yaml
```

Mobile validation after syncing:

```powershell
cd C:\Users\Ridwan\Git-v2\sela-mobile
dart format .
flutter analyze
flutter test
```
