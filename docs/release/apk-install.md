# SELA APK - Sideload Install

Build: `1.3.3+7` (`versionCode` 7)
File: `build/app/outputs/flutter-apk/app-release.apk`
SHA-256: `AE894D41E023F822D3F7E10C283E109D170AA8CD1A0733D3B15040D6C6E1BBE`
Size: 76,626,871 bytes (about 73.1 MiB)

The older `build/dist/SELA-1.3.3-release.apk` predates the final icon and font
update; do not distribute it.

## Device compatibility

- Samsung Galaxy A35: supported (Android 14+, arm64-v8a).
- `minSdkVersion` 24 (Android 7.0+).
- `targetSdkVersion` 36.
- Native ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`.

The APK is signed with the local SELA release key:

- Subject: `CN=SELA, OU=Mobile, O=SELA, L=Jakarta, ST=DKI Jakarta, C=ID`
- SHA-256 certificate: `BCBABB814AF3E5D5B35892E64AF1AF00403BEDE96CB4333AA2DD635B9677FDDD`

## Before installing

The current artifact points to the local staging API at:

```text
http://127.0.0.1:18080/api/v1
```

It requires `adb reverse tcp:18080 tcp:18080` while the phone is connected over
USB. For a phone-only install over Wi-Fi, rebuild with the host LAN IP:

```powershell
flutter build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=http://192.168.0.106:18080/api/v1
```

1. Start the backend on the PC:

   ```powershell
   cd C:\Users\Ridwan\Git-v2\sela-server
   .\scripts\staging-local.ps1 up
   ```

2. For the current artifact, connect USB and run `adb reverse tcp:18080
   tcp:18080`. For a LAN build, put the phone and PC on the same Wi-Fi and allow
   inbound TCP `18080` on Windows if the phone cannot connect:

   ```powershell
   New-NetFirewallRule -DisplayName "SELA staging API" `
     -Direction Inbound -Protocol TCP -LocalPort 18080 -Action Allow
   ```

3. Check health before opening the app. On the PC:

   ```powershell
   curl http://127.0.0.1:18080/health/live
   ```

   For a LAN build, open `http://192.168.0.106:18080/health/live` in the phone
   browser instead.

If the PC's LAN IP changes, rebuild the APK with the new `API_BASE_URL`, and
update the cleartext allowlist in
`android/app/src/main/res/xml/network_security_config.xml`.

## Download from the phone browser

While the PC is on the same Wi-Fi, serve the build directory:

```powershell
cd C:\Users\Ridwan\Git-v2\sela-mobile
python -m http.server 8097 --bind 0.0.0.0 --directory build\app\outputs\flutter-apk
```

Open `http://192.168.0.106:8097/` on the phone and tap `app-release.apk`.
Downloading over LAN is fine; the installed app still needs `adb reverse`
(current artifact) or a LAN-built APK to reach the API.

## Install on the Galaxy A35

### Option A - transfer the file

1. Copy `app-release.apk` to the phone with USB, Google Drive, or another
   file-transfer method. The current artifact still needs `adb reverse`; use a
   LAN-built APK for a phone-only setup.
2. Open the APK from Files.
3. Allow "Install unknown apps" for the Files app when prompted.
4. Tap Install, then Open.

### Option B - ADB

Enable Developer options and USB debugging, connect USB, then:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
adb reverse tcp:18080 tcp:18080   # current 127.0.0.1 artifact
```

## First-run checks

- Register or log in against the local staging backend.
- Create a journal, then enable airplane mode and edit it.
- Re-enable connectivity and confirm the pending badge disappears.
- Open Memory, then tap the graph icon.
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
