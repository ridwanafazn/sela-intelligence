# SELA Mobile Documentation

This directory contains the mobile documentation and read-only backend
contract snapshots.

## Canonical sources

| Area | Source |
|---|---|
| Backend API, database, and AI behavior | `C:\Users\Ridwan\Git-v2\sela-server` |
| Mobile Flutter specifications | `C:\Users\Ridwan\Documents\Default Project\sela-documentation\sela-mobile\docs\flutter` |
| Product truth and design | Local `PRODUCT.md` and `DESIGN.md` |
| Mobile phase checklist | Local `MOBILE-PHASES.md` |
| Current session state | Local `HANDOFF.md` |

## Backend snapshots

`docs/backend/` contains read-only snapshots copied from the backend repository.
Current baseline:

- OpenAPI `1.9.0`,
- database schema `25`,
- backend Phase 4A and 4B complete,
- RAG P0–P3 engineering and P4.1 complete,
- verified hosted VPS staging path,
- GCP deferred.

Read `docs/backend/SYNC.md` for the exact source commit and versions.

Sync:

```powershell
.\tool\sync_backend_docs.ps1
```

Do not edit `docs/backend/*.md` or `docs/backend/openapi.yaml` directly. Update
the backend repository and re-run the script.

## Flutter specifications

`docs/flutter/` contains the mobile implementation, UI/UX, development, and
release references.

- `01-development-guide.md`
- `02-ui-ux-specification.md`
- `03-mobile-implementation.md`
- `04-testing-and-release.md`
- `05-phase-2-implementation.md`
- `06-phase-3-beta-hardening.md`
- `07-phase-4-post-mvp.md`

These remain mobile-owned documents. When they conflict with the backend
contract, `docs/backend/openapi.yaml` wins for API behavior.

## Local derived documents

- `PRODUCT.md` — product truth and current mobile phase context.
- `DESIGN.md` - Night Periwinkle design system.
- `MOBILE-PHASES.md` — mobile checklist, status, and backend dependency map.
- `HANDOFF.md` — current session state and next actions.

## Decision records

- `docs/adr/0001-sapaan-dan-bahasa-ui.md` — accepted and applied.
- `docs/adr/0002-arah-visual-dingin-rapat.md` — proposed, gated on a prototype.

## Release documents

- `docs/release/privacy-policy-draft.md`
- `docs/release/account-deletion-disclosure.md`
- `docs/release/play-store-checklist.md`
- `docs/release/signing.md`
- `docs/release/device-matrix.md`
- `docs/release/apk-install.md`

## Sync workflow for a backend change

1. Backend changes the contract, migration, or behavior and updates backend
   docs.
2. Backend runs `go test ./...`, integration tests, and OpenAPI lint.
3. Mobile runs `.\tool\sync_backend_docs.ps1`.
4. Read `docs/backend/SYNC.md` and `docs/backend/openapi.yaml`.
5. Update Dart models, repositories, and screens.
6. Run `dart format .`, `flutter analyze`, and `flutter test`.
7. Record the contract version in `HANDOFF.md` when it changes.

## Documentation rule

A mobile feature is implementation-ready only when:

- the endpoint exists in `docs/backend/openapi.yaml`,
- the backend behavior is documented,
- the backend tests pass,
- the mobile phase checklist lists the dependency.
