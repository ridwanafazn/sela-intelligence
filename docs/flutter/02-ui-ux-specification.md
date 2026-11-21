# SELA Mobile UI/UX Specification

## 1. Purpose

This document defines the user experience and interface requirements for SELA mobile.

SELA is a personal AI companion that helps users understand their experiences, recognize recurring patterns, and make more thoughtful decisions.

Tagline:

**A space to understand yourself.**

Product philosophy:

**Remember. Understand. Grow.**

The interface should feel calm, personal, clear, and trustworthy.

## 2. UX Principles

### 2.1 Simple Interface, Intelligent System

The user interface should remain simple even when the underlying system performs complex analysis.

Do not expose technical concepts such as:

- Embedding vectors.
- Retrieval pipelines.
- Memory extraction.
- Context-window management.
- LLM provider selection.
- Internal AI orchestration.

These are backend responsibilities.

### 2.2 Journal First

Journaling is the primary source of personal context.

The journal experience must be comfortable and easy to access.

Users should be able to write freely without being forced through complicated forms or questions.

### 2.3 No Self-Improvement Scoreboard

SELA is not a productivity competition or habit-tracking game.

Avoid:

- Daily performance scores.
- Artificial streak pressure.
- Leaderboards.
- Punitive reminders.
- Shame-based messages.
- Arbitrary personal growth percentages.

### 2.4 Empathetic but Grounded

The interface must support an AI experience that is:

- Empathetic.
- Honest.
- Respectful.
- Adaptive.
- Practical.
- Willing to challenge assumptions when appropriate.

Avoid excessive sentimentality, generic praise, moralizing, and forced advice.

### 2.5 User Control

Users must be able to understand and manage how their personal information is used.

Memory and insight controls should be accessible without requiring users to understand the underlying AI architecture.

## 3. Information Architecture

SELA has four primary modules:

| Module | Main Purpose |
|---|---|
| Journal | Record personal experiences and thoughts |
| Companion | Talk with the personal AI companion |
| Insights | Review patterns and reflections |
| My Profile | Manage personal context and preferences |

Recommended bottom navigation:

1. Journal
2. Companion
3. Insights
4. Profile

The navigation should remain consistent across authenticated screens.

## 4. Onboarding

### Objective

Introduce SELA's purpose and establish a minimum personal profile.

### Recommended Flow

1. Welcome screen.
2. Short explanation of SELA.
3. Privacy and AI usage explanation.
4. Account registration or login.
5. Basic profile setup.
6. Communication preference.
7. Enter the main application.

### Required Principles

- Keep onboarding short.
- Do not ask for excessive personal information.
- Make optional questions skippable.
- Explain why information is requested.
- Do not imply that a complete profile is required to start journaling.

### Basic Profile Data

Potential fields:

- Display name.
- Preferred language.
- Time zone.
- Optional personal background.
- Preferred AI communication style.

Sensitive personal information must not be required during onboarding.

## 5. Journal Module

### Purpose

Provide a comfortable place to record thoughts, experiences, feelings, and reflections.

### Main Screen

Recommended elements:

- Greeting or neutral contextual header.
- Prominent writing action.
- Recent journal entries.
- Search or filtering when needed.
- Empty state encouraging free writing without pressure.

### Journal Editor

The editor is one of the most important screens in SELA.

Requirements:

- Large and comfortable writing area.
- Minimal visual distractions.
- Clear save status.
- Ability to create and edit entries.
- Optional title.
- Creation and update timestamps.
- Support for long-form text.
- Clear exit behavior when there are unsaved changes.

Suggested editor layout:

1. Back navigation.
2. Optional title field.
3. Main writing area.
4. Save status.
5. Save or finish action.

### Journal Modes

Support two approaches:

**Free Writing**

Users write anything without predefined structure.

**Guided or Conversational Writing**

Users may use prompts or questions to help express their thoughts.

Guided writing must remain optional.

### AI Analysis

The backend implements asynchronous per-entry journal analysis. The Flutter
screen is Phase 2 work.

The editor must show analysis only as an explicit user action, never
automatically. The analysis must not interrupt writing and must never modify
the original journal text.

The UI must support:

- request and job polling,
- inspect summary, observation, interpretation, confidence, and reflection
  question,
- a stale marker when the entry changes,
- delete the analysis.

Do not call an endpoint that is absent from `docs/backend/openapi.yaml`.

### Journal States

- Empty.
- Loading.
- Loaded.
- Draft.
- Saving.
- Saved.
- Save failed.
- Publishing.
- Deleting confirmation.

Drafts are stored on the server. The UI must show a clear draft label and must not imply that a draft is eligible for AI analysis.

Never display a successful remote-save state before receiving backend confirmation.

## 6. Companion Module

### Purpose

Provide an ongoing conversational space for personal reflection and exploration.

### Main Screen

Recommended elements:

- Conversation history.
- New conversation action.
- Recent conversation titles or summaries.
- Empty state with a simple invitation to start talking.

### Chat Screen

Required elements:

- Clear distinction between user and AI messages.
- Readable message spacing.
- Comfortable text input.
- Send action.
- AI response loading state.
- Error and retry state.
- Scroll behavior that does not interrupt reading.
- Appropriate keyboard handling.

### Conversation Behavior

The UI should not make the AI feel like a generic chatbot.

It should communicate continuity and context naturally.

Avoid exposing internal technical details such as retrieved memory chunks or prompt construction.

### Suggested Interaction Principles

- Allow the AI to ask clarifying questions.
- Do not force users to answer every question.
- Avoid overwhelming users with long responses.
- Support practical follow-up actions.
- Avoid presenting assumptions as facts.

## 7. Insights Module

### Purpose

Help users recognize recurring patterns and understand their experiences over time.

Insights are interpretations and hypotheses, not objective measurements of a person's worth or identity.

### Insight Types

Potential categories:

- Recurring themes.
- Emotional patterns.
- Situational triggers.
- Personal strengths and resources.
- Changes in perspective.
- Conflicting needs or priorities.
- Possible behavioral patterns.

### Insight Presentation

Each insight should contain:

1. Short title.
2. Summary.
3. Observation.
4. Interpretation.
5. Optional hypothesis, clearly separated.
6. Relevant period or context.
7. Evidence references with source type, date, and note.
8. Confidence or uncertainty expressed in understandable language.
9. Reflection question.
10. Suggested direction: improve, maintain, or accept.
11. User feedback actions.

Insight content is immutable. Users may confirm, correct, or reject it and attach a note. Corrections are stored as feedback, not as a rewrite of the AI-generated content.

### Feedback Actions

Users should be able to:

- Confirm.
- Correct, with a note explaining what was inaccurate.
- Reject.

Do not force users to accept AI-generated interpretations.

Do not show an “explore further” action unless a supported endpoint exists.

### On-Demand and Scheduled Insights

The backend supports on-demand and scheduled insights. Users explicitly request
an insight and receive an asynchronous result.

Scheduled weekly or monthly reflections require explicit opt-in and can be
disabled at any time. They must not create pressure or imply that users failed
when they did not journal.

### Insight States

- No insights available.
- Queued.
- Processing.
- Available.
- Generation failed.
- Feedback submitted.
- Insufficient information.

Generation is asynchronous. Show progress without blocking navigation, poll with backoff, stop when the screen is not visible, and offer manual refresh after a long wait.

Do not generate artificial conclusions when the available personal context is insufficient.

## 8. My Profile Module

### Purpose

Allow users to manage their identity, preferences, personal context, and privacy controls.

### Recommended Sections

**Personal Information**

- Display name.
- Basic profile information.
- Language and time zone.

**Communication Preferences**

- Adaptive communication style.
- Optional preference adjustments.
- Response tone preferences.

**Personal Memory**

- Review stored personal context.
- Inspect the origin of relevant memories when available.
- Correct inaccurate information.
- Reject or delete memory items.
- Understand how memory supports personalization.

**Privacy and Data**

- Privacy explanation.
- Account deletion with re-authentication and clear consequences.
- Current-session logout, session inventory, and revoke-all.
- Data export.
- Privacy center: AI context mode and automatic memory-extraction control.
- Sensitive-memory consent.
- Unified search.

**Application**

- Version information.
- Help and support.
- Terms and privacy policy.

## 9. Design System

The design system should support a calm, minimal, and readable experience.

### Visual Direction

Recommended direction:

- Minimalist.
- Warm but not overly decorative.
- Clear typography.
- Generous spacing.
- Restrained use of color.
- Subtle surfaces and borders.
- Consistent interaction patterns.

Avoid a clinical hospital-like appearance and avoid excessive playful gamification.

### Color System

Define semantic color tokens rather than scattering raw color values throughout the application.

Suggested semantic tokens:

- `background`
- `surface`
- `surfaceVariant`
- `primary`
- `secondary`
- `textPrimary`
- `textSecondary`
- `border`
- `success`
- `warning`
- `error`

Exact color values should be established in the design implementation and reviewed for accessibility.

### Typography

Prioritize readability for long-form journal entries and AI responses.

Use a consistent type scale for:

- Display titles.
- Screen headings.
- Section headings.
- Body text.
- Secondary text.
- Captions.
- Input text.

### Spacing

Use a consistent spacing scale.

Avoid dense layouts, particularly in the journal editor and companion conversation.

### Components

Create reusable components for:

- Primary and secondary buttons.
- Text fields.
- Journal cards.
- Conversation bubbles.
- Insight cards.
- Loading indicators.
- Empty states.
- Error messages.
- Confirmation dialogs.
- Bottom navigation.

## 10. Accessibility

The application should:

- Support scalable text.
- Maintain sufficient contrast.
- Use readable font sizes.
- Provide semantic labels for controls.
- Avoid relying on color alone to communicate status.
- Support screen readers.
- Provide sufficiently large touch targets.
- Handle keyboard navigation where applicable.

## 11. Notifications

Notifications should be useful, optional, and non-punitive.

Potential notifications:

- A user-requested reminder.
- A weekly insight is ready from an opted-in scheduled insight.
- An important account or security notification.

Do not use guilt-inducing messages such as:

- You failed your daily journal.
- You are losing your streak.
- You have not improved today.

Users should be able to manage notification preferences.

## 12. Privacy in the Interface

- Do not display sensitive journal content in notification previews by default.
- Do not expose private journal content in analytics events.
- Avoid placing sensitive content in screenshots or debug logs.
- Explain when AI processing is being performed.
- Make memory and data controls discoverable.
- Avoid sharing personal context without clear user authorization.

## 13. Offline and Sync States

Journal writing is offline-capable in Phase 3.

Required states:

- Online and synced.
- Offline with pending local changes.
- Syncing.
- Sync failed with retry.
- Conflict requiring resolution.

UI rules:

- Show a clear offline indicator.
- Label journal content as saved on device until the server confirms synchronization.
- Never display “synced” before the backend confirms it.
- Show pending, failed, and conflict status per journal.
- Conflict resolution must show both versions and must not silently discard either.
- Companion and Insights must explain that AI features require a connection.
- Do not show stale content as current without an indicator.

## 14. UX Acceptance Criteria

A UI/UX implementation is acceptable when:

- Users can reach the journal quickly.
- Users can write without unnecessary friction.
- Save status is accurate.
- AI interactions are clearly distinguished from user-authored content.
- Insights show uncertainty and supporting context.
- Users can correct or reject AI interpretations.
- Privacy and memory controls are accessible.
- The application does not use shame-based engagement.
- Offline, syncing, failed, and conflict states are designed.
- Core screens work across supported Android screen sizes.
- Loading, empty, error, and success states are designed.
