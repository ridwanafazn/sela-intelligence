# Android Signing

Current state: release APKs are signed with a local 4096-bit RSA keystore for
sideloading. This is not a Play Store release.

## Local keystore

- Keystore: `C:\Users\Ridwan\sela-release\sela-release.jks`
- Alias: `sela`
- Credentials: `C:\Users\Ridwan\sela-release\credentials.txt`
- Gradle config: `android/key.properties` (gitignored)

`build.gradle.kts` loads `key.properties` from the Android project root and uses
the release signing config only when the file exists. Without it, release builds
fall back to the debug key.

The keystore is PKCS12, so the key password equals the store password. Keep a
backup of the keystore and credentials outside the repository.

## Verify a build

```powershell
& "C:\Users\Ridwan\AppData\Local\Android\sdk\build-tools\36.1.0\apksigner.bat" `
  verify --verbose --print-certs `
  build\app\outputs\flutter-apk\app-release.apk
```

Expected certificate subject:

```text
CN=SELA, OU=Mobile, O=SELA, L=Jakarta, ST=DKI Jakarta, C=ID
```

## Play Store path

1. Keep the upload keystore safe or enroll in Play App Signing.
2. Build an AAB with the release signing config.
3. Upload to Play Console and complete data safety, content rating, privacy
   policy, and account deletion requirements.

The current APK is for sideloading only. Android requires every update to use
the same certificate; losing the keystore means future builds cannot update an
installed copy in place.
