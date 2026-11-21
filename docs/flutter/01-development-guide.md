# Flutter Development Guide

## 1. Purpose

This document defines the development standards, project structure, tooling, and workflow for the SELA mobile application.

SELA mobile is the primary user-facing interface for journaling, personal AI conversations, insights, and personal context management.

The mobile application must prioritize simplicity, reliability, privacy, and a comfortable writing experience.

## 2. Technology Stack

| Area | Technology |
|---|---|
| Framework | Flutter |
| Language | Dart |
| State management | Riverpod |
| Navigation | GoRouter |
| HTTP client | Dio |
| Secure token storage | flutter_secure_storage |
| Local preferences | shared_preferences |
| Offline journal database | Drift + SQLCipher (Phase 3) |
| API format | REST / JSON |
| API contract | OpenAPI 3.1 |
| Backend | Go + Gin |
| Database | Neon PostgreSQL |
| Minimum platform priority | Android first |

Riverpod is the baseline state-management choice for the initial implementation. Avoid introducing multiple state-management solutions.

Use code generation only when it provides a clear benefit. Packages such as Freezed and json_serializable may be adopted for immutable models and JSON serialization.

## 3. Platform Strategy

### Android

Android is the first development and testing target.

Development on Windows should support:

- Flutter development.
- Android SDK.
- Android Emulator.
- Debug and release APK/AAB builds.
- Android-specific integration testing.

### iOS

iOS support is part of the product direction, but local iOS builds require macOS and Xcode.

Do not block initial Android development on the availability of an iOS build environment.

Keep platform-specific code isolated and document any platform limitations.

## 4. Project Structure

Use a feature-oriented structure with clear separation between presentation, application logic, domain models, and data access.

Recommended structure:

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router.dart
│   ├── bootstrap.dart
│   └── theme/
│       ├── app_theme.dart
│       ├── app_colors.dart
│       ├── app_typography.dart
│       └── app_spacing.dart
├── core/
│   ├── config/
│   ├── constants/
│   ├── errors/
│   ├── network/
│   ├── storage/
│   ├── security/
│   ├── utils/
│   └── widgets/
├── features/
│   ├── auth/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── journal/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── companion/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── insights/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   └── profile/
│       ├── data/
│       ├── domain/
│       └── presentation/
└── shared/
    ├── models/
    └── widgets/

test/
├── unit/
├── widget/
└── integration/
```

### Layer Responsibilities

**Presentation**

- Screens and reusable feature widgets.
- UI state rendering.
- User interactions.
- Form validation and presentation-level feedback.

**Domain**

- Feature entities and business rules.
- Repository interfaces.
- Use cases when they meaningfully isolate business logic.

**Data**

- API data sources.
- DTOs and serialization.
- Repository implementations.
- Local data sources where required.

**Core**

- Shared infrastructure.
- Networking.
- Secure storage.
- Error handling.
- App configuration.

Avoid creating abstractions that do not solve an actual maintenance or testing problem.

## 5. Development Environment

Required tools:

- Flutter SDK.
- Dart SDK included with Flutter.
- Android Studio or Android SDK command-line tools.
- Android Emulator or physical Android device.
- Visual Studio Code or Android Studio.
- Git.

Verify the environment:

```bash
flutter doctor
flutter --version
dart --version
```

Create the project:

```bash
flutter create sela_mobile
cd sela_mobile
```

Install dependencies after selecting and reviewing compatible package versions:

```bash
flutter pub get
```

Do not blindly use the latest package version without checking compatibility with the project's Flutter SDK.

## 6. Environment Configuration

Support three environments:

| Environment | Purpose |
|---|---|
| Development | Local development and debugging |
| Staging | Pre-release integration testing |
| Production | Public application |

Use compile-time configuration for non-secret environment values.

Example:

```bash
flutter run \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```

For Android Emulator, `10.0.2.2` can be used to reach the host machine's localhost.

For physical devices, use an accessible development server address.

Never embed backend secrets, LLM API keys, database credentials, or service-account credentials in the mobile application.

## 7. Coding Standards

### General

- Follow Dart and Flutter official style conventions.
- Use `dart format` before committing.
- Prefer small, focused widgets.
- Keep business logic outside presentation widgets.
- Avoid unnecessary global state.
- Use descriptive names.
- Avoid duplicated API and validation logic.
- Handle loading, empty, success, and error states explicitly.

### Naming

| Element | Convention | Example |
|---|---|---|
| Files | snake_case | `journal_screen.dart` |
| Classes | PascalCase | `JournalScreen` |
| Variables | lowerCamelCase | `journalContent` |
| Constants | lowerCamelCase | `defaultPageSize` |
| Providers | descriptive | `journalListProvider` |

### Widget Guidelines

- Extract reusable widgets when they improve readability.
- Avoid excessively large build methods.
- Use `const` constructors where appropriate.
- Do not perform network requests directly inside `build()`.
- Dispose controllers and subscriptions correctly.
- Avoid unnecessary rebuilds.

## 8. Navigation

Use GoRouter for declarative navigation.

Recommended primary navigation:

1. Journal
2. Companion
3. Insights
4. My Profile

Authentication routes should be separated from authenticated application routes.

Protect authenticated screens through a centralized authentication state and route redirect logic.

Do not duplicate authentication checks across every screen.

## 9. State Management

Use Riverpod consistently.

Separate:

- Authentication state.
- Journal list and editor state.
- Companion conversation state.
- Insight state.
- Profile and memory settings.
- Shared application configuration.

State should be owned by the feature or application layer that needs it.

Do not put all application state into one global provider.

## 10. Networking

Use Dio as the HTTP client.

Networking responsibilities should be centralized:

- Base URL configuration.
- Authorization headers.
- Request timeouts.
- Response parsing.
- Error normalization.
- Authentication refresh handling.
- Request correlation IDs when supported.
- `Idempotency-Key` generation for costly POST requests.

Feature repositories should not independently implement token refresh or low-level HTTP configuration.

The API contract is maintained in the backend repository:

```text
C:\Users\Ridwan\Git-v2\sela-server\docs\shared\openapi.yaml
```

A read-only snapshot is synchronized into this repository at
`docs/backend/openapi.yaml`. Run `.\tool\sync_backend_docs.ps1` before changing
API models. The mobile implementation must follow the backend contract rather
than inventing separate request and response formats.

## 11. Secure Storage

Use `flutter_secure_storage` for authentication credentials and other secrets that must persist on the device.

Do not store authentication tokens in:

- Plain shared preferences.
- Hardcoded constants.
- Source code.
- Debug logs.
- Unencrypted local files.

Journal content must be treated as sensitive personal information.

Journal drafts are stored on the server in the MVP. Journal content is not persisted locally.

Phase 3 introduces an encrypted journal outbox using Drift and SQLCipher. Plain SQLite must not be used for journal content.

The local database key must be stored in the platform secure store. Local journal data and keys must be removed on logout and after account deletion.

## 12. Development Workflow

Recommended workflow:

1. Run `.\tool\sync_backend_docs.ps1`, then read `docs/backend/SYNC.md` and the
   relevant backend contract.
2. Confirm the expected screen and user flow.
3. Implement domain and data layers.
4. Implement presentation and interaction.
5. Connect to the backend API.
6. Handle loading, empty, error, and success states.
7. Write or update tests.
8. Run static analysis and formatting.
9. Test on an Android emulator or device.
10. Submit a focused commit.

## 13. Quality Checks

Before committing:

```bash
dart format .
flutter analyze
flutter test
```

Run integration tests when changing authentication, networking, persistence, or critical user flows.

## 14. Important Constraints

- Do not expose LLM provider credentials in the app.
- Do not implement AI reasoning directly in the mobile client.
- Do not treat client-side validation as a replacement for backend validation.
- Do not assume a journal draft has been saved remotely until the backend confirms success.
- Do not use gamification or arbitrary self-improvement scores.
- Do not make AI-generated interpretations appear as established facts.

## 15. Definition of Done

A mobile feature is complete when:

- Its user flow matches the product specification.
- Its UI handles all expected states.
- Its API integration follows the OpenAPI contract.
- Sensitive data is handled appropriately.
- Important logic is tested.
- `flutter analyze` passes.
- No known critical defects remain.
- Its behavior is documented when it introduces a new technical convention.
