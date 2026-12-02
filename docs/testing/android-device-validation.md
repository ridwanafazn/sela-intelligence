# Android Device Validation

Date: 2026-12-01 (partial validation; updated 2026-12-02 with APK 1.4.1)
Status: Partial physical-device validation passed; remaining gates open.
Target device: Samsung Galaxy A35 (`SM-A356E`, Android 16).
APK: `build/app/outputs/flutter-apk/app-release.apk` (`1.4.3+11`).

## 1. Purpose

Validate the signed Android build against staging before closed beta. Browser
validation is not a substitute for SQLCipher, notifications, offline sync,
conflict handling, and Android lifecycle behavior.

## 2. Environments

| Target | API base URL |
|---|---|
| Hosted VPS staging | `https://api.191.222.34.92.sslip.io/api/v1` |
| Physical device on same Wi-Fi (fallback) | `http://<host-lan-ip>:18080/api/v1` |
| Physical device via adb reverse (fallback) | `http://127.0.0.1:18080/api/v1` |
| Android emulator (fallback) | `http://10.0.2.2:18080/api/v1` |
| Browser harness | `http://127.0.0.1:8081/api/v1` via `tool/dev_proxy.py` |

Prerequisites:

- backend local staging or hosted staging is running,
- a test account exists (do not use real journal content for the first pass),
- the APK was built with the matching `API_BASE_URL`,
- `adb` is on `PATH` or at `%LOCALAPPDATA%\Android\Sdk\platform-tools`.

## 3. Install and capture

```powershell
flutter devices
adb install -r build/app/outputs/flutter-apk/app-release.apk
# No adb reverse for the hosted HTTPS build.
adb shell am start -n com.ridwanafazn.sela/.MainActivity
adb logcat -c
adb logcat | Select-String "flutter|AndroidRuntime|SQLite|SELA"
```

Capture screenshots for each gate. Do not paste journal content into logs or
screenshots used for review; use synthetic test entries.

## 4. Test gates

### A. Install and onboarding

- [ ] Fresh install opens the welcome screen without a crash.
- [ ] Privacy/AI explanation is readable at default and large text scale.
- [ ] Adult/legal consent can be accepted and persists after restart.
- [ ] No journal or token material appears in logcat.

### B. Auth and session

- [ ] Register or login with the staging test account.
- [ ] Access token refresh works after the access token expires.
- [ ] App restart restores the session.
- [ ] Logout clears tokens, cache, and local journal database.
- [ ] Re-authenticated account deletion completes and blocks login.

### C. Journal online

- [ ] Create, edit, publish, and delete a journal.
- [ ] Draft autosave survives app restart.
- [ ] `If-Match` conflict is surfaced, not silently overwritten.
- [ ] Calendar, filters, search, and pagination work.
- [ ] `GET /journal-changes` merge does not duplicate entries.

### D. Offline L1 and sync

- [ ] Airplane mode: create, update, and delete entries.
- [ ] Offline indicator appears and writes queue in the outbox.
- [ ] Reconnect: queued writes sync in order.
- [ ] Conflict UI offers keep-local and keep-server; no silent overwrite.
- [ ] Local database is encrypted; pulling the file without the key fails.
- [ ] Logout/deletion removes the local database and key.

### E. Companion citations and feedback

- [ ] Send a message that retrieves journal evidence.
- [ ] Assistant bubble shows up to five journal sources with title/date/snippet.
- [ ] Source text is escaped and bounded; no raw journal dump.
- [ ] Helpful/not-helpful feedback submits successfully.
- [ ] Source-correct/incorrect appears only when sources exist.
- [ ] Feedback failure shows an error and does not crash.
- [ ] History reload still shows sources.

### F. Memory, insight, privacy, search, analysis

- [ ] Memory review, source detail, delete, and sensitive consent.
- [ ] Insight request/poll/detail/evidence/feedback/delete.
- [ ] Insight schedule opt-in, edit, and disable.
- [ ] Privacy center changes persist and affect Companion context.
- [ ] Unified search works across journals, memories, insights, analyses.
- [ ] Journal analysis request, stale state, and delete.

### G. Notifications

- [ ] Notification permission prompt appears.
- [ ] Local insight reminder fires at the scheduled time.
- [ ] Reminder survives reboot.
- [ ] Logout cancels reminders.
- [ ] Remote push is explicitly out of scope until FCM/APNs is configured.

### H. Accessibility and performance

- [ ] Primary controls have semantics labels.
- [ ] Text scale 1.3 and 2.0 do not clip critical actions.
- [ ] Journal list and Companion remain usable on a mid-range device.
- [ ] No ANR or crash during the full flow.

## 5. Exit criteria

- All gates pass on the Galaxy A35 or an equivalent Android device.
- Evidence is attached: screenshots, logcat excerpt, and pass/fail notes.
- Any failure has an owner and a follow-up issue.
- Do not mark Phase 3/4 device validation complete from emulator-only evidence.

## 6. Current status

Validated on 2026-12-01/02 with a physical Samsung Galaxy A35 (`SM-A356E`,
Android 16), release APK built with
`API_BASE_URL=http://127.0.0.1:18080/api/v1` and `adb reverse tcp:18080`.
A hosted-URL APK was installed on 2026-12-02 with
`API_BASE_URL=https://api.191.222.34.92.sslip.io/api/v1`; session restore
succeeded and `/journal-changes` returned `200` from the VPS. The tightened
icon is visible in the app drawer. A later update surfaced the local SQLCipher
`file is not a database` error again; `adb shell pm clear
com.ridwanafazn.sela` restored the welcome screen while server data remained
intact. On the current build the journal screen loaded its empty state, an online
journal create appeared in the list with count `1`, and deleting it returned the
list to `0`. An offline journal created in airplane mode synced automatically
after reconnect and the pending badge cleared without a manual pull-to-refresh.
A Companion prompt returned an assistant reply. The SQLCipher auto-recovery path
is implemented but has not yet been fault-injected on the physical device.
Explicit fresh login remains pending.

APK `1.4.1+9` was installed on 2026-12-02 and restored the hosted session.
An empty weekly insight request showed the Indonesian guidance card instead of
the backend's English message. Companion rename updated the selected chip
immediately without restart; delete showed the confirmation dialog, removed the
test conversation, and selected the remaining conversation. The deleted row
remains soft-deleted server-side. The temporary `Uji 1.4.1` conversation was
removed during cleanup.

APK `1.4.3+11` increased the closed-keyboard clearance to 88 dp and was
installed on the A35 on 2026-12-02. The full composer card and send button now
sit above the navigation bar with the same visual gap as the browser build.
The earlier `1.4.2+10` build had verified two consecutive messages and context
recall; this spacing-only follow-up does not change message behavior.

Browser validation for `1.4.2+10` found that the Companion send button was
covered by the floating navigation bar when the keyboard was closed; tapping it
opened Profil. The composer now adds clearance for the nav bar, with the padding
removed while the keyboard is open. Four consecutive messages then succeeded in
one conversation, including a follow-up after a full page reload. The assistant
recalled the learning plan and the earlier small-step discussion. The build was
then installed on the A35: with the keyboard closed the composer stayed visible
above the nav, two consecutive messages sent, and the second reply referenced
the first (“Sebelumnya kamu bilang ingin merapikan pikiran hari ini”).

Passed:

- install, launch, and session restore;
- APK `1.4.1+9` install and hosted-session restore (2026-12-02);
- Companion composer stays above the floating nav; four-message browser chat,
  including a follow-up after reload, kept context (`1.4.2+10`);
- APK `1.4.2+10` installed on the A35; two consecutive messages sent and the
  reply referenced the earlier message;
- APK `1.4.3+11` installed; the composer card clears the navigation bar with
  browser-equivalent spacing;
- empty weekly insight shows Indonesian guidance, not the English job message;
- Companion rename updates the chip immediately and delete soft-deletes the
  conversation and selects the next one;
- fresh verified-account login (2026-12-02): profile shows `ridwanafazn`, the
  empty journal state renders, and a Companion reply succeeds;
- journal list and online journal create;
- offline journal create, offline notice, reconnect, and entry persistence;
- Companion citations: three journal sources with title/date/snippet;
- helpful and source-correct feedback recorded in `message_feedback`
  (`helpful=true`, `source_correct=true`, 3 sources);
- final ivory/navy interval icon and Inter Tight/Inter fonts visible on device;
- no FATAL logcat entry; app remained running.

Still pending for full sign-off:

- conflict detection/resolution with a concurrent server edit;
- SQLCipher file extraction test;
- local notification/reboot behavior;
- account deletion local cleanup;
- memory, insight, privacy, search, analysis, and schedule flows;
- text scale/accessibility and performance;
- long offline queue and multi-device sync.

Emulator `Medium_Phone_API_36.1` is available for additional runtime smoke. Do
not mark the full device gate complete until the pending items pass.
