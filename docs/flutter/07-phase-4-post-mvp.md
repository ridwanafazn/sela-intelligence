# Phase 4 Mobile - Post-MVP Depth

Date: 2026-11-22
Status: on-device Phase 4 scope code complete and APK built; remote push,
English localization, and cost/model optimization remain external/product
work.

## 1. Scope

Phase 4 adds the Flutter-native depth that follows the beta hardening phase:

- encrypted read cache for all successful GET responses,
- offline reads across journal, Companion, memories, insights, search, profile,
  privacy, sessions, and analysis,
- journal offline writes and multi-device conflict resolution (from Phase 3),
- memory graph,
- monthly journal calendar with entry dots and selected-day entries,
- local insight reminders through Android/iOS notifications,
- Night Periwinkle matte visual system (Inter Tight + Inter),
- release APK configuration and signing.

## 2. Encrypted Read Cache

`ApiClient` now accepts a `ReadCache` and stores every successful JSON `GET`
response in the same encrypted store used for the journal cache.

Native:

- SQLCipher table `read_cache` (`cache_key`, `payload`, `updated_at`).
- The table is created on fresh install and through a version 2 migration.
- The cache is capped at 500 entries, oldest first.
- The database key stays in `flutter_secure_storage`.

Behavior:

- Online GET requests always refresh the cache.
- A network failure returns the last cached body with status
  `200 OK (cached)`.
- A cache miss still raises the original network error.
- Auth, health, export, and journal-change cursor endpoints are not cached.
- Logout and account deletion delete the database and key, which clears both
  journal and read caches.

Web:

- Offline remains disabled and the read cache is unavailable, so journal and
  memory content is never written to plain browser storage.

## 3. Offline and Multi-Device Behavior

Journals remain the offline-write surface:

- create/update/delete queue in the encrypted outbox,
- sync runs on app resume, connectivity regain, and manual refresh,
- `GET /journal-changes` merges server changes with the stored cursor,
- version conflicts preserve both sides and expose resolution actions.

All other features are offline-readable through the encrypted cache. Writes
outside journals still require connectivity because the backend contract does
not expose idempotent change feeds for those resources.

## 4. Memory Graph

The new `/memories/graph` screen visualizes memory clusters by category.

- Category hubs connect to their memories.
- Memory nodes scale with source count.
- Sensitive memories show a lock marker.
- Conflicts are drawn as red dashed edges.
- Tapping a node opens the existing memory detail screen.
- The graph respects the existing consent-gated memory list.

## 5. Local Notifications

When an insight schedule is enabled, the app schedules a local reminder for the
server-provided `next_run_at`.

- Android 13+ notification permission is requested when the user saves an
  enabled schedule.
- Disabling the schedule cancels the reminder.
- Logout and account deletion cancel it.
- `RECEIVE_BOOT_COMPLETED` and the plugin receivers keep scheduled reminders
  alive across reboots.
- Notifications use a dedicated small icon and the `sela_insights` channel.

Remote push is still external: the backend only guarantees in-app delivery and
does not yet store device tokens or send FCM/APNs messages.

## 6. Release Build

Release signing now reads `android/key.properties` when present and falls back
to debug signing only when it is absent. The generated keystore lives outside
the repository at `C:\Users\Ridwan\sela-release\sela-release.jks`; credentials
are not committed.

Network security config:

- cleartext HTTP is limited to the local staging hosts `192.168.0.106` and
  `127.0.0.1`, the Android emulator host `10.0.2.2`, and loopback,
- all other hosts require HTTPS.

APK build (hosted VPS, current artifact). `--target-platform` leaves out the
x86 libraries, which no phone needs (78.9 MB to 48.2 MB):

```powershell
flutter build apk --release `
  --target-platform android-arm,android-arm64 `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.191.222.34.92.sslip.io/api/v1
```

Local fallback variants:

```powershell
# adb reverse
flutter build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=http://127.0.0.1:18080/api/v1
adb reverse tcp:18080 tcp:18080

# same Wi-Fi
flutter build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=http://192.168.0.106:18080/api/v1
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

The current artifact is for sideloading against hosted VPS staging over HTTPS.
Local fallback builds require `adb reverse` or LAN reachability on port `18080`.

## 7. Verification

- `flutter analyze` clean.
- 38 tests pass, including encrypted read-cache offline fallback, memory graph
  rendering, and Companion citation parsing.
- `flutter build web --release` succeeds.
- `flutter build apk --release` succeeds with the release keystore.
- Partial Android device validation is recorded in
  `docs/testing/android-device-validation.md`. Notification/reboot, SQLCipher
  fault injection, and the remaining gates still need a physical-device pass.

## 8. Remaining External Work

- Remote push delivery (backend device tokens + FCM/APNs credentials).
- English localization; the beta UI remains Indonesian-first.
- Cost/model optimization and hosted scheduler/alerts.
- Play Console and store listing, if distribution moves beyond sideloading.
- Real-device validation of SQLCipher, notifications, and offline conflict
  flows.
