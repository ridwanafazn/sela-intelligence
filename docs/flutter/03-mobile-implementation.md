# SELA Mobile Implementation Guide

## 1. Purpose

This document defines the implementation architecture and integration requirements for the SELA Flutter application.

It translates the product and UI/UX specifications into practical mobile engineering responsibilities.

The mobile application is responsible for presentation, user interaction, secure session handling, local state, and communication with the SELA backend.

AI reasoning, memory extraction, retrieval, and insight generation belong to the backend.

## 2. Architecture Overview

Use a feature-oriented architecture with the following layers:

```text
Presentation
    |
    v
Application / State Management
    |
    v
Domain
    |
    v
Repository Interface
    |
    v
Data
    |
    v
Remote API / Local Storage
```

### Presentation Layer

Responsible for:

- Screens.
- Widgets.
- Forms.
- User interactions.
- Rendering application state.

### Application Layer

Responsible for:

- Riverpod providers.
- Feature orchestration.
- UI-facing asynchronous operations.
- Coordinating use cases and repositories.

### Domain Layer

Responsible for:

- Entities.
- Repository contracts.
- Business rules.
- Use cases when needed.

### Data Layer

Responsible for:

- API clients.
- DTOs.
- JSON serialization.
- Repository implementations.
- Local persistence.

## 3. Backend Integration

The backend is the source of truth for persistent application data.

Base API path:

```text
/api/v1
```

The mobile application must follow the contract defined in:

```text
C:\Users\Ridwan\Git-v2\sela-server\docs\shared\openapi.yaml
```

The synchronized read-only snapshot is `docs/backend/openapi.yaml`. Run
`.\tool\sync_backend_docs.ps1` before changing API models.

Do not independently invent API endpoints, field names, or response formats.

When the backend contract changes, update the generated or manually maintained mobile API models accordingly.

### API Client

Use Dio with a centralized configuration.

Responsibilities:

- Base URL.
- Connection timeout.
- Receive timeout.
- Authorization headers.
- Request and response interceptors.
- Error normalization.
- Token refresh coordination.
- Request IDs where supported.
- `Idempotency-Key` generation for costly POST requests.
- Error envelope and field-error parsing.

Suggested configuration:

```dart
BaseOptions(
  baseUrl: apiBaseUrl,
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 30),
  sendTimeout: const Duration(seconds: 30),
  headers: {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  },
)
```

Timeout values are initial defaults and should be adjusted based on real API behavior. AI generation requests may need a separate timeout strategy.

## 4. Authentication and Session Management

The mobile application must support the authentication flow defined by the backend.

Expected operations:

- Register.
- Verify email and resend verification.
- Login.
- Request and confirm password reset.
- Refresh session.
- Logout.
- Retrieve current user and profile.
- List sessions, revoke one, and revoke all others.
- Request account deletion with re-authentication.
- Export account data.

### Token Storage

Use secure device storage for authentication tokens.

Never store tokens in plain text preferences or log them.

### Request Authorization

Authenticated requests should include:

```http
Authorization: Bearer <access_token>
```

### Token Refresh

Implement centralized token refresh handling.

Requirements:

- Refresh only when appropriate.
- Prevent multiple concurrent refresh requests from racing.
- Queue or coordinate requests during refresh.
- Retry the failed request at most once after a successful refresh.
- Do not retry indefinitely.
- If refresh fails, clear the invalid session and return the user to authentication.
- Persist only the latest refresh token returned by rotation.
- Treat refresh-token reuse or family revocation as a terminal session failure.
- Do not expose tokens in exceptions or logs.

### Logout

Logout should:

1. Request backend session invalidation when possible.
2. Clear locally stored authentication credentials.
3. Clear user-specific in-memory state.
4. Remove sensitive user-specific local cache according to retention policy.
5. Navigate to the authentication flow.

Local cleanup must still happen if the network request fails.

## 5. API Response and Error Handling

The mobile application must normalize backend errors into application-level error types.

Expected error categories:

- Validation error.
- Authentication error.
- Authorization error.
- Resource not found.
- Conflict.
- Rate limit.
- Network unavailable.
- Request timeout.
- Server error.
- Unknown error.

Follow the actual backend response envelope defined in the OpenAPI contract.

`error.details` is an array of `{field, code, message}` objects. Map entries with a `field` to the relevant form control. Do not assume every endpoint returns the same success payload.

### UI Error Behavior

Examples:

| Error | Expected Behavior |
|---|---|
| Network unavailable | Explain connection issue and offer retry |
| Validation error | Show relevant field feedback |
| Unauthorized | Refresh session or request login |
| Rate limit | Explain that the action must wait |
| Server error | Show a recoverable error message |
| AI generation failure | Preserve user input and allow retry |

Do not display raw stack traces, internal server errors, or provider error messages to users.

## 6. Feature Implementation

### 6.1 Authentication

Responsibilities:

- Registration screen.
- Login screen.
- Authentication validation.
- Session restoration.
- Logout.
- Route protection.

Authentication state must be available to the application router.

Do not duplicate session state in individual feature modules.

### 6.2 Journal

Responsibilities:

- List journal entries.
- Create journal entries.
- Read journal entries.
- Update journal entries.
- Delete journal entries.
- Search by text, status, and date range.
- Autosave server-side drafts.
- Publish drafts.

Journal analysis is implemented in the backend:

- `POST /journals/{journalId}/analysis` with `Idempotency-Key`,
- `GET /journals/{journalId}/analysis`,
- `DELETE /journals/{journalId}/analysis`,
- `GET /journal-analysis-jobs/{jobId}`.

The Flutter editor must expose it as an explicit action, poll the job, show the
stale marker after an edit, and allow deletion. See
`docs/backend/19-journal-analysis.md`.

#### Journal Data Flow

```text
User opens editor
      |
      v
User writes content
      |
      v
User selects save
      |
      v
Mobile sends request
      |
      v
Backend validates and persists
      |
      v
Backend confirms success
      |
      v
Mobile updates UI state
```

A journal must not be marked as remotely saved until the backend confirms persistence.

#### Draft Handling

Drafts are persisted on the server in the MVP.

Rules:

- A draft has status `draft`; a published entry has status `active`.
- Autosave sends a `PATCH` after approximately two seconds of inactivity.
- Show saving, saved, and failed states.
- Keep the latest content in memory if autosave fails.
- Drafts are visible only to the owner.
- Drafts are excluded from embeddings, memory extraction, and insights.
- Publishing a draft sets status to `active` and queues eligible background processing.
- Do not mark a draft as remotely saved before the backend confirms it.
- Do not silently overwrite newer server content.
- Offline draft storage is not part of the MVP.

### 6.3 Companion

Responsibilities:

- Create conversation.
- Retrieve conversation history.
- Send user messages.
- Display AI responses.
- Handle generation status.
- Handle errors and retry.
- Load previous messages.

#### Message Submission

Recommended flow:

1. Validate that the message is not empty.
2. Create one `Idempotency-Key` for this send attempt.
3. Add the user's message to the UI as pending.
4. Submit the request with the header.
5. Show a generation state.
6. Receive the backend response.
7. Update the conversation state.
8. Handle failures without losing the user's message.

On failure, retry with the same key. Do not create a new key for a retry, because that can produce duplicate messages.

Do not implement direct LLM provider calls from Flutter.

The backend is responsible for:

- Prompt construction.
- Memory retrieval.
- Context selection.
- Model selection.
- AI response generation.
- Token accounting.
- Safety controls.

### 6.4 Insights

Responsibilities:

- Retrieve completed insights.
- Request asynchronous insight generation.
- Poll the generation job status.
- Display insight details and evidence.
- Submit confirm, correct, or reject feedback.
- Delete an insight.
- Refresh insight state.

Generation flow:

1. Create an `Idempotency-Key`.
2. Submit `POST /insights`.
3. Receive `202` with `job_id`, `status_url`, and `retry_after_seconds`.
4. Poll `GET /insight-jobs/{jobId}` using the server-provided delay.
5. Back off up to 30 seconds.
6. Stop on a terminal state.
7. On `insight_created`, open the insight by `insight_id`.
8. On `insufficient_evidence`, show a clear message without treating it as an error.

Polling rules:

- Stop polling when the screen is not visible.
- Resume on foreground.
- Stop after 10 minutes of foreground polling and offer manual refresh.
- Do not create a replacement job while one is still processing.
- Do not poll indefinitely.

Feedback:

- Insight content is immutable.
- `confirm`, `correct`, and `reject` are supported.
- `correct` requires a note explaining what was inaccurate.
- Feedback is stored separately from the AI content.

Evidence:

- Render evidence rows with source type, date, and note.
- Evidence sources must open only if the user still owns them.
- If a source was deleted, show a neutral “source deleted” state.

The mobile application must preserve the distinction between:

- User-authored information.
- AI-generated interpretation.
- Confirmed personal information.

Do not convert an AI hypothesis into a confirmed memory without an explicit backend-supported process.

### 6.5 My Profile and Memory

Responsibilities:

- Retrieve the current user and profile.
- Update display name, language, timezone, and communication style.
- View personal memories.
- Inspect memory sources.
- Confirm, correct, reject, and delete memories.
- Request account deletion with re-authentication.
- Clear local state after deletion.

Memory statuses:

- `candidate`: needs review; may be used at lower retrieval priority.
- `active`: confirmed; normal retrieval priority.
- `rejected`: excluded.
- `superseded`: replaced by a newer memory; excluded.
- `deleted`: not returned by default.

Memory items should show understandable descriptions and, where available, their source and status.

The backend enforces privacy preferences at `GET` and `PUT /me/privacy`:

- `ai_context_mode`: `none`, `journals`, or `journals_and_memories`.
- `memory_extraction_enabled`: automatic memory extraction opt-out.

The Flutter screen is pending. Do not display controls that the backend does not
enforce.

Do not expose raw embeddings or internal retrieval metadata.

## 7. Local Data and Caching

The backend remains the source of truth.

Use local storage only when there is a clear product or technical need.

Potential local data:

- Authentication tokens in secure storage.
- Non-sensitive application preferences.
- Temporary UI state.
- Small cache of non-sensitive reference data.

Journal drafts are stored on the server in the MVP. Journal content is not persisted locally.

Do not casually persist:

- Full journal history.
- Sensitive AI conversations.
- Personal memory records.
- Access tokens in plain text.
- Private content in analytics or crash reports.

Define cache expiration and account-switch cleanup behavior.

### 7.1 Offline Journal Outbox (L1)

The MVP offline scope is journal writing only.

Companion, insights, and memory browsing remain online-only.

#### Local Storage

Use:

- Drift for typed SQLite access and migrations.
- SQLCipher for encryption at rest.
- flutter_secure_storage for the database key.
- A separate database per account.

Do not use plain SQLite for journal content.

#### Local Tables

```text
local_journals
- local_id
- server_id
- title
- content
- entry_date
- status
- sync_status
- server_version
- created_at
- updated_at
- deleted_at

outbox
- id
- entity_type
- entity_id
- operation
- payload
- idempotency_key
- attempts
- next_retry_at
- created_at

sync_state
- key
- value
```

#### Write Flow

1. Write journal content and an outbox entry in one local transaction.
2. Render from the local database immediately.
3. Show `Saved on device` or equivalent.
4. Sync when online and when the app returns to the foreground.

#### Sync Flow

1. Push outbox mutations in order.
2. Create uses `Idempotency-Key`; store the returned server ID and version.
3. Update and delete send `If-Match` with the last known version.
4. On `409 VERSION_CONFLICT`, do not overwrite. Fetch the server journal, keep the local version, and show a conflict resolution screen.
5. Pull changes from `GET /journal-changes` using the opaque cursor.
6. Apply tombstones; remove deleted journals from local lists.
7. Save the next cursor in `sync_state`.

#### Conflict Rules

- Never silently overwrite newer server content.
- Preserve both versions when in doubt.
- Offer “keep device version”, “use server version”, or “save as a new entry”.
- A conflict must not block unrelated journals.

#### AI Behavior Offline

- Companion and insight generation are unavailable offline.
- The UI explains that AI features require a connection.
- Active journals are queued for embedding and memory extraction only after synchronization.
- Drafts are never sent to AI.

#### Security

- Encrypt the database with SQLCipher.
- Store the key in Android Keystore or iOS Keychain.
- Do not store the key in shared preferences.
- Disable Android auto backup for the database or exclude it through backup rules.
- Apply iOS file protection.
- Remove the database and key on logout and after account deletion.
- Do not cache full conversations, insights, or memory records in the L1 implementation.

## 8. AI Response Handling

AI output must be rendered as conversational content, not as an authoritative assessment.

The mobile application should:

- Clearly identify AI-generated responses.
- Preserve readable formatting.
- Support long responses.
- Avoid rendering untrusted content as executable HTML.
- Handle partial or failed generation according to the backend contract.
- Provide retry behavior without duplicating messages.

Do not infer that a response is correct merely because the API returned HTTP 200.

## 9. State Management

Use Riverpod for feature state.

Recommended state groups:

```text
authStateProvider
currentUserProvider

journalListProvider
journalDetailProvider
journalEditorProvider

conversationListProvider
conversationMessagesProvider

insightsProvider
insightDetailProvider
insightJobProvider

profileProvider
memoryListProvider
memoryDetailProvider
```

These are naming suggestions, not mandatory exact identifiers.

Use asynchronous state patterns consistently.

Avoid:

- Duplicated state across widgets.
- Business logic inside large build methods.
- Uncontrolled mutable global variables.
- Network requests triggered directly from widget rendering.

## 10. Security Requirements

- Use HTTPS outside local development.
- Store authentication tokens securely.
- Do not hardcode backend or AI provider secrets.
- Do not log journal content.
- Do not log full AI conversations.
- Do not include personal content in analytics events.
- Clear user-specific state on logout.
- Validate user input on both client and server.
- Treat backend authorization as mandatory.
- Do not assume a hidden UI element provides security.

The backend must enforce ownership checks for every user-specific resource.

## 11. Application Configuration

Use environment-specific configuration.

Example:

```text
development
staging
production
```

The application must not use production data for ordinary development testing.

Environment configuration should include:

- API base URL.
- Environment identifier.
- Debug behavior.
- Optional feature flags.

Never include secret credentials in compile-time variables.

## 12. Observability

The mobile application may record technical events such as:

- App startup failures.
- API request failures.
- Navigation errors.
- Crash reports.
- Performance issues.

However, observability must not capture sensitive personal content.

Do not send journal text, conversation messages, or personal memory values to analytics or crash reporting systems.

Use privacy-aware logging and redaction.

## 13. Performance

Prioritize:

- Fast application startup.
- Responsive journal editor.
- Smooth conversation scrolling.
- Efficient list rendering.
- Controlled network requests.
- Appropriate image and asset loading.
- Avoiding unnecessary widget rebuilds.

Long-running AI operations must not block the UI thread.

## 14. Implementation Priorities

Recommended MVP sequence:

1. Application foundation and routing.
2. Authentication and session management.
3. Journal list and editor.
4. Companion conversation.
5. Insights.
6. Profile and memory controls.
7. Error handling and polish.
8. Integration and release preparation.

The sequence may be adjusted based on backend readiness, but the journal experience remains the primary product foundation.

## 15. Definition of Done

A mobile implementation is complete when:

- It follows the shared product specification.
- It follows the OpenAPI contract.
- Authentication is handled securely.
- Feature state is predictable.
- Network errors are handled.
- Sensitive information is protected.
- AI-generated interpretations are presented responsibly.
- Critical user flows have automated tests.
- The app behaves correctly on supported Android devices.
- No critical data-loss or authorization issues remain.
