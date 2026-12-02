# Manual Device Matrix

Android validation is **partial**: a Galaxy A35 has passed the gates recorded in
`docs/testing/android-device-validation.md`; the remaining rows are pending. A
hosted-VPS APK was installed on 2026-12-02; session restore succeeded,
`/journal-changes` returned `200`, and the tightened icon is visible in the app
drawer. The compact-density build was installed after resetting the A35 display
density from 480 to the physical 450. Explicit fresh login is still pending.

| Area | Target | Status |
|---|---|---|
| Primary device | Samsung Galaxy A35, Android current | Partial - install, auth, online/offline create, Companion |
| Secondary phone | Mid-range Android | Pending |
| Small viewport | 360x640 | Browser checked |
| Standard viewport | 390x844 | Browser checked |
| Large viewport | Tablet portrait | Pending |
| Text scale | 1.0, 1.3, 2.0 | Pending device |
| Dark mode | System dark theme | Not supported in beta |
| Offline | Airplane mode create/edit/delete | Partial - create/reconnect passed; update/delete pending |
| Conflict | Two devices editing the same entry | Pending device |
| Deletion | Logout/deletion removes DB and key | Pending device |
| Storage | Low-storage behavior | Pending device |
| Network | Wi-Fi, mobile data, captive portal | Partial - Wi-Fi + adb reverse |

Record device model, Android version, build number, and pass/fail notes for
each run.
