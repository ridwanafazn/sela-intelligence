# SELA APK - Sideload Install

Build: `1.6.4+21` (`versionCode` 21), built 2026-12-09, commit `0377709`
File: `build/release/SELA-1.6.4.apk`
SHA-256: `D672A95EA0BD7B02A3CE8A742B67393FDC48C6E65E8A1480F44E44635BC9125C`
Size: 50,563,918 bytes (about 48.2 MiB)
Release: `https://github.com/ridwanafazn/sela-intelligence/releases/download/v1.6.4/SELA-1.6.4.apk`
Always the newest: `https://github.com/ridwanafazn/sela-intelligence/releases/latest/download/SELA.apk`
Previous published build: `1.6.3+20` (v1.6.3, 78,918,127 bytes, with x86 libraries).

Why 1.6.1 and not 1.6.0: test build `1.6.0+15` was put on the owner's phone,
and the in-app check compares only `major.minor.patch`, so a v1.6.0 release
would never show as an update there. The release must be above the version
installed on the phone.

## In-app updates (from 1.5.1)

Profil > Aplikasi > Pembaruan aplikasi reads the latest GitHub release of this
repository, shows its notes as "Yang baru", and downloads the first `.apk`
asset through Android's DownloadManager (it keeps going in the background and
resumes). The file is checked against the size and SHA-256 GitHub reports,
then handed to the system installer. So that this works:

- Publish each release as a non-draft, non-prerelease with a `vX.Y.Z` tag.
- Attach the APK signed with the SELA release key; the release notes body is
  shown in the app, so write it for users, in Indonesian.
- Also attach the same file as `SELA.apk`, for the stable website link above.

To rehearse an update, build with an older `--build-name` and
`--dart-define=UPDATE_FEED=tags/vX.Y.Z` (the default feed is `latest`).

The older `build/dist/SELA-1.3.3-release.apk` predates the final icon and font
update; do not distribute it.

## Device compatibility

- Samsung Galaxy A35: supported (Android 14+, arm64-v8a).
- `minSdkVersion` 24 (Android 7.0+).
- `targetSdkVersion` 36.
- Native ABIs: `arm64-v8a`, `armeabi-v7a`. From 1.6.4 the build leaves out x86
  and x86_64 (flag `--target-platform android-arm,android-arm64` plus the
  packaging exclude in `android/app/build.gradle.kts`), so an x86 emulator cannot
  run it.

The APK is signed with the local SELA release key:

- Subject: `CN=SELA, OU=Mobile, O=SELA, L=Jakarta, ST=DKI Jakarta, C=ID`
- SHA-256 certificate: `BCBABB814AF3E5D5B35892E64AF1AF00403BEDE96CB4333AA2DD635B9677FDDD`

## Before installing

The current artifact points to hosted VPS staging:

```text
https://api.191.222.34.92.sslip.io/api/v1
```

It uses a valid Let's Encrypt certificate and does not need `adb reverse`.
Check health from any browser or terminal:

```powershell
curl.exe -fsS https://api.191.222.34.92.sslip.io/api/v1/health/ready
```

Local staging remains a fallback only. To build against it, use
`http://127.0.0.1:18080/api/v1` with `adb reverse tcp:18080`, or the LAN host
`192.168.0.106:18080`; both are allowlisted in
`android/app/src/main/res/xml/network_security_config.xml`.

## Download from the phone browser

While the PC is on the same Wi-Fi, serve the build directory:

```powershell
cd C:\Users\Ridwan\Git-v2\sela-mobile
python -m http.server 8097 --bind 0.0.0.0 --directory build\app\outputs\flutter-apk
```

Open `http://192.168.0.106:8097/` on the phone and tap `app-release.apk`.
Downloading over the local network only transfers the APK; the app connects to
the hosted HTTPS backend.

## Install on the Galaxy A35

### Option A - transfer the file

1. Copy `app-release.apk` to the phone with USB, Google Drive, or another
   file-transfer method.
2. Open the APK from Files.
3. Allow "Install unknown apps" for the Files app when prompted.
4. Tap Install, then Open.

### Option B - ADB

Enable Developer options and USB debugging, connect USB, then:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

## First-run checks

- Register or log in against the hosted VPS backend.
- Create a journal, then enable airplane mode and edit it.
- Re-enable connectivity and confirm the pending badge disappears.
- Open Memory, then tap the graph icon.
- Open Companion, rename a conversation, and confirm the chip changes; delete a
  test conversation and confirm the next one is selected.
- Request a weekly insight with no entries and confirm the Indonesian guidance
  card appears.
- Open Profile, email verification, privacy center, and export.
- Enable a weekly insight schedule and accept the notification permission.
- Log out and confirm the local database is removed.

## Update and uninstall notes

- Future APKs must be signed with the same keystore
  (`C:\Users\Ridwan\sela-release\sela-release.jks`) or Android will reject the
  update.
- Uninstalling removes the encrypted local database and stored key.
- This APK is for sideloading only and is not configured for Play Store
  distribution.
