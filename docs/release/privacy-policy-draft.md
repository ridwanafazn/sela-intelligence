# SELA Privacy Policy - Beta Draft

> Draft for legal review. This is not a final public policy.

## Data we collect

- Account email and password hash.
- Profile preferences: display name, language, timezone, communication style.
- Journals, drafts, conversations, messages.
- Memory candidates and confirmed memories, including provenance.
- Insights, evidence, feedback, journal analyses.
- Consent, adult confirmation, legal versions, entitlement state.
- Session metadata, AI usage metadata, and operational logs without content.

## How AI uses data

- Companion and insight generation use only the context allowed by the user's
  privacy center.
- Per-entry analysis uses only the requested journal entry.
- Sensitive memories require explicit consent and are excluded when consent is
  absent or revoked.
- No journal or message content is used for model training by SELA.

## Local data

Android beta stores an encrypted journal cache and outbox in SQLCipher. The
database key is stored in the platform secure storage. The browser build does
not persist journal content because offline mode is disabled there.

## Retention and deletion

- Account deletion deactivates the account and schedules a purge.
- Journals, conversations, memories, insights, analyses, sessions, and local
  data are deleted.
- Backups follow the configured retention window and are protected from
  unauthorized access.
- Users can export their data before deletion. Note (2026-12-04): the Android
  app cannot download the export file yet; this must be fixed or disclosed
  before release.

## Sharing

SELA sends limited content to the configured AI provider for the requested
operation. Provider retention and training settings must be reviewed before
public launch.

## Contact

Add the final support email, business address, and policy URL before public
release.
