# SELA Mobile Testing and Release Guide

## 1. Purpose

This document defines the testing strategy, quality gates, build environments, and release procedures for SELA mobile.

The objective is to deliver a stable application while protecting sensitive personal information.

## 2. Testing Strategy

Testing should cover multiple layers:

1. Unit testing.
2. Widget testing.
3. Integration testing.
4. API contract testing.
5. Security testing.
6. Accessibility testing.
7. Manual device testing.

Testing effort should prioritize critical user flows and data integrity.

## 3. Unit Tests

Unit tests should cover isolated application logic.

Examples:

- Input validation.
- Date formatting.
- Error mapping.
- Authentication state transitions.
- Repository behavior.
- Data serialization.
- Journal state transitions.
- Insight feedback mapping.

Use mocks or fakes for external dependencies.

Do not make ordinary unit tests depend on a live LLM provider or production database.

## 4. Widget Tests

Widget tests should verify:

- Screen rendering.
- Form validation.
- Button interactions.
- Loading states.
- Empty states.
- Error states.
- Navigation behavior.
- Responsive layout.
- Accessibility semantics.

Priority widgets:

- Login and registration forms.
- Journal editor.
- Journal list item.
- Companion message input.
- Conversation message bubble.
- Insight card.
- Memory management controls.

## 5. Integration Tests

Integration tests should validate important end-to-end flows.

### Authentication Flow

- Register or log in.
- Restore session.
- Access authenticated routes.
- Log out.
- Verify protected routes are inaccessible afterward.

### Journal Flow

- Open journal.
- Create a draft.
- Confirm draft autosave.
- Publish the draft.
- Confirm the entry becomes active.
- Retrieve the entry.
- Update the entry.
- Delete the entry.
- Disable the network, create a draft, verify it is saved locally.
- Re-enable the network and verify the draft synchronizes.
- Create a version conflict and verify both versions are preserved.
- Log out and verify the local database and key are removed.

### Companion Flow

- Create a conversation.
- Send a message.
- Receive an AI response.
- Retrieve conversation history.
- Handle a generation failure.
- Retry with the same Idempotency-Key and verify no duplicate message.

### Insights Flow

- Request asynchronous insight generation.
- Receive a job identifier.
- Poll the job status.
- Handle `insufficient_evidence` without treating it as a server error.
- Open the completed insight detail.
- Verify evidence rows.
- Submit feedback with a note.
- Confirm the UI reflects the updated state.
- Delete the insight.

### Profile and Memory Flow

- Retrieve profile.
- Update communication preferences.
- View available memories.
- Inspect memory sources.
- Confirm, correct, and reject a memory.
- Verify the updated status.
- Request account deletion and verify local state is cleared.

### Account Security Flow

- Register and receive the verification screen.
- Confirm email verification and reject a reused token.
- Request password reset and confirm a new password.
- Verify old sessions are revoked after reset.
- List sessions, mark the current session, revoke one, and revoke others.
- Export data and verify the attachment contains no credential material.

### Privacy, Search, and Analysis Flow

- Change `ai_context_mode` and `memory_extraction_enabled`.
- Verify Companion and insight behavior respect the selected mode.
- Search across journals, memories, insights, and analyses.
- Request a journal analysis with `Idempotency-Key`.
- Poll the analysis job and inspect the result.
- Edit the journal and verify the stale marker.
- Delete the analysis and verify it disappears.
- Verify cross-account isolation.

Use a staging backend and controlled test accounts.

Do not use real personal journal content as test fixtures.

## 6. API Contract Testing

The mobile application must remain consistent with:

`C:\Users\Ridwan\Git-v2\sela-server\docs\shared\openapi.yaml`

The synchronized snapshot is `docs/backend/openapi.yaml`. Run
`.\tool\sync_backend_docs.ps1` before contract tests.

Contract tests should verify:

- Request paths.
- HTTP methods.
- Required headers.
- Request payloads.
- Response payloads.
- Error responses.
- Authentication requirements.

When the backend contract changes, identify affected mobile models, repositories, and screens.

Avoid silently accepting incompatible response structures.

## 7. Security Testing

Test the following:

- Tokens are not stored in plain text.
- Tokens do not appear in logs.
- Logout clears local credentials.
- User-specific state is cleared on account switching.
- Journal content is not sent to analytics.
- Sensitive content is not exposed through crash reporting.
- HTTPS is enforced outside development.
- Invalid sessions are handled safely.
- Authorization failures do not expose private records.
- Retrying a message or insight request with the same key does not create duplicates.
- A different payload with the same key is rejected.
- Account deletion clears tokens, user-scoped providers, and local state.
- Async polling stops on terminal states and when backgrounded.
- Insight evidence sources belong to the authenticated user.
- The local journal database is encrypted with SQLCipher.
- The SQLCipher key is stored in secure storage, not preferences.
- Android backup excludes the local database.
- Logout and account deletion remove the local database and key.
- Companion and Insights explain that AI requires a connection when offline.

Backend authorization must also be tested independently.

Client-side route protection is not a substitute for backend access control.

## 8. Accessibility Testing

Verify:

- Text scaling.
- Contrast.
- Screen-reader labels.
- Touch target size.
- Form field labels.
- Error message clarity.
- Navigation accessibility.
- Keyboard behavior.

Test at different screen sizes and font scaling settings.

## 9. Manual Testing

Manual testing should include:

- Android Emulator.
- At least one physical Android device.
- Different screen sizes.
- Slow network conditions.
- Network disconnection.
- Session expiration.
- App backgrounding and resuming.
- Keyboard interactions.
- Long journal entries.
- Long AI responses.
- Airplane mode with pending journal changes.
- Reconnection and outbox retry.
- Version conflict resolution.
- Logout while offline.
- Account deletion while offline.

Pay particular attention to journal persistence, outbox ordering, conflict resolution, and recovery after unexpected app closure.

## 10. Environment Strategy

Maintain three environments:

| Environment | Purpose |
|---|---|
| Development | Developer testing |
| Staging | Integration and pre-release validation |
| Production | Public release |

Each environment must use its own API endpoint and appropriate backend resources.

Do not expose production credentials in development builds.

## 11. Build Configuration

Recommended build flavors:

```text
development
staging
production
```

Each flavor should have:

- Environment-specific API base URL.
- Distinct application identifiers where appropriate.
- Environment label for internal builds.
- Appropriate logging behavior.
- Release-specific configuration.

Production builds must not expose debug menus or sensitive diagnostics.

## 12. Android Release

Android release preparation:

1. Confirm version and build number.
2. Run formatting and static analysis.
3. Run unit and widget tests.
4. Run critical integration tests.
5. Build the release artifact.
6. Verify signing configuration.
7. Test the release build on a physical device.
8. Prepare store listing assets and privacy disclosures.
9. Upload to the appropriate Google Play testing track.
10. Review results before production rollout.

Example build command:

```bash
flutter build appbundle \
  --release \
  --dart-define=APP_ENV=production \
  --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The example domain must be replaced with the actual production API endpoint.

Signing credentials must remain outside source control.

## 13. iOS Release

iOS builds require macOS and Xcode.

Release preparation:

1. Configure the iOS application identifier.
2. Configure signing and provisioning.
3. Verify permissions and platform configuration.
4. Run tests on supported iOS simulators and devices.
5. Build the release application.
6. Upload through the supported Apple distribution workflow.
7. Test with TestFlight.
8. Review privacy disclosures and store requirements.
9. Release through App Store Connect.

Do not make iOS release a blocker for Android MVP development.

## 14. CI/CD

Use GitHub Actions for automated quality checks.

Recommended pipeline:

```text
Pull Request
    |
    v
Install Flutter
    |
    v
Resolve Dependencies
    |
    v
Format Check
    |
    v
Static Analysis
    |
    v
Unit Tests
    |
    v
Widget Tests
    |
    v
Build Validation
    |
    v
Review and Merge
```

Release pipeline:

```text
Release Tag
    |
    v
Validate Version
    |
    v
Run Quality Gates
    |
    v
Build Release Artifact
    |
    v
Store Artifact
    |
    v
Manual Release Approval
    |
    v
Distribution
```

Use protected GitHub secrets for signing and deployment credentials.

Do not print secrets in CI logs.

## 15. Crash Reporting and Analytics

Crash reporting may be introduced when useful for production reliability.

Requirements:

- Avoid collecting journal content.
- Avoid collecting AI conversation text.
- Redact authentication credentials.
- Do not include personal memories in event metadata.
- Document third-party data processing.
- Respect applicable privacy requirements and user consent.

Technical analytics should focus on reliability and product behavior, not sensitive personal content.

## 16. Release Checklist

### Product

- [ ] Journal flow works.
- [ ] Companion flow works.
- [ ] Insights are presented with appropriate uncertainty.
- [ ] Profile and privacy controls work.
- [ ] No shame-based engagement patterns are present.

### Engineering

- [ ] `dart format` passes.
- [ ] `flutter analyze` passes.
- [ ] Unit tests pass.
- [ ] Widget tests pass.
- [ ] Critical integration tests pass.
- [ ] API contract is compatible.
- [ ] No known critical defects remain.

### Security and Privacy

- [ ] Production uses HTTPS.
- [ ] No secrets are embedded in the application.
- [ ] Tokens are securely stored.
- [ ] Sensitive content is excluded from logs.
- [ ] Logout clears user-specific state.
- [ ] Privacy disclosures are reviewed.

### Release

- [ ] Version and build number are correct.
- [ ] Signing configuration is valid.
- [ ] Release artifact is tested.
- [ ] Store metadata is ready.
- [ ] Rollback or mitigation plan is understood.
- [ ] Release approval is obtained.

## 17. Definition of Done

A release candidate is ready when:

- Critical user flows pass.
- No known critical data-loss or security issue remains.
- API compatibility is verified.
- Privacy requirements are satisfied.
- Release builds are validated on target devices.
- Store submission requirements are met.
- The team can identify and respond to production failures.
