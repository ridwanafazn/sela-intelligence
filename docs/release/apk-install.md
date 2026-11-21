# SELA APK - Sideload Install

Build: `1.3.2+6` (`versionCode` 6)
File: `build/dist/SELA-1.3.2-release.apk`
SHA-256: `B8DFC0978A362884F421B00A05556AB6E50384A4BC74C776438504FCE097EFC6`
Size: 76,335,410 bytes (about 72 MB)

## Device compatibility

- Samsung Galaxy A35: supported (Android 14+, arm64-v8a).
- `minSdkVersion` 24 (Android 7.0+).
- `targetSdkVersion` 36.
- Native ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`.

The APK is signed with the local SELA release key:

- Subject: `CN=SELA, OU=Mobile, O=SELA, L=Jakarta, ST=DKI Jakarta, C=ID`
- SHA-256 certificate: `BCBABB814AF3E5D5B35892E64AF1AF00403BEDE96CB4333AA2DD635B9677FDDD`

## Before installing

The APK points to the local staging API:

```text
http://192.168.0.106:18080/api/v1
```

1. Start the backend on the PC:

   ```powershell
   cd C:\Users\Ridwan\Git-v2\sela-server
   .\scripts\staging-local.ps1 up
   ```

2. Put the phone and PC on the same Wi-Fi.
3. Allow inbound TCP `18080` on Windows if the phone cannot connect:

   ```powershell
   New-NetFirewallRule -DisplayName "SELA staging API" `
     -Direction Inbound -Protocol TCP -LocalPort 18080 -Action Allow
   ```

4. Open `http://192.168.0.106:18080/health/live` in the phone browser first.
   It should return a healthy response before opening the app.

If the PC's LAN IP changes, rebuild the APK with the new `API_BASE_URL`, and
update the cleartext allowlist in
`android/app/src/main/res/xml/network_security_config.xml`.

## Download from the phone browser

While the PC is on the same Wi-Fi, serve the build directory:

```powershell
cd C:\Users\Ridwan\Git-v2\sela-mobile
python -m http.server 8097 --bind 0.0.0.0 --directory build\dist
```

Open `http://192.168.0.106:8097/` on the phone and tap Download APK.

## Install on the Galaxy A35

### Option A - transfer the file

1. Copy `SELA-1.3.2-release.apk` to the phone with USB, Google Drive, or another
   file-transfer method.
2. Open the APK from Files.
3. Allow "Install unknown apps" for the Files app when prompted.
4. Tap Install, then Open.

### Option B - ADB

Enable Developer options and USB debugging, connect USB, then:

```powershell
adb install -r build\dist\SELA-1.3.2-release.apk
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
