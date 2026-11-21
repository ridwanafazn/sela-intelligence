# Android Signing

Current state: release builds use the debug signing config. This is not a
Play Store release.

## Required external inputs

- keystore file,
- store password,
- key alias,
- key password,
- Play App Signing enrollment decision.

## Recommended setup

1. Create a keystore outside the repository.
2. Add `android/key.properties` locally (gitignored).
3. Read the properties in `android/app/build.gradle.kts`.
4. Use the release signing config only when the properties exist.
5. Never commit the keystore or passwords.
6. Upload a signed AAB to Play Console and enroll in Play App Signing.

Example `android/key.properties`:

```properties
storePassword=...
keyPassword=...
keyAlias=sela
storeFile=C:\\secure\\sela-release.jks
```

The final Gradle signing block is an external release step and must be tested
with a real keystore before closed testing.
