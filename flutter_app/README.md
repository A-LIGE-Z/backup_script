# SpeedBackup for Android

Flutter front end for the existing SpeedBackup root backup engine. The app
targets Android 15 through Android 17 (API 35-37) and uses Material 3 UI based
on the information architecture of Android-DataBackup.

## Implemented

- Root/environment checks and installed-application selection.
- Application, media, Wi-Fi, updated-application, and restore tasks.
- Foreground `dataSync` service with notification, wake lock, cancellation,
  Android 15 timeout handling, structured logs, and persisted task state.
- Storage Access Framework directory picker with persisted URI permission.
- Local backup discovery and guarded restore identifiers.
- WebDAV/SMB configuration with Android Keystore encrypted credentials and a
  real connection-test task.
- Backup and restore scope settings materialized into the shell engine only
  when a task starts.
- Responsive Material 3 light/dark UI, predictive back, large-text support,
  explicit Root/version recovery guidance, and no persistent bottom
  navigation.

## Verify

```powershell
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

Android Lint can be run from the `android` directory:

```powershell
.\gradlew.bat :app:lintRelease
```

If the machine-level proxy contains angle brackets, override it before Gradle
or SDK downloads:

```powershell
$env:HTTP_PROXY='http://127.0.0.1:7897'
$env:HTTPS_PROXY='http://127.0.0.1:7897'
```

Artifacts are written to `build/app/outputs/flutter-apk/`.

## Signing

Release signing reads `android/key.properties`. The referenced keystore and
properties file are intentionally ignored by Git. Back up both files securely;
losing the keystore prevents future APK updates from using the same app
identity. Never commit or share either file.

The current release certificate SHA-256 digest is:

```text
130A93E747E0B42F4608E346A0E239A4FC0839BDA27A8291C71FD0FD1E4A516F
```

The current release APK SHA-256 is:

```text
1A21B410BDC624556F203D6ED55225B92946E24ADBDE68926F5CBFE0588C98A3
```

## Runtime Requirements

- Android API 35, 36, or 37.
- Root manager capable of granting `su` access to the app process.
- Sufficient storage for the selected backup scope.
- Notification permission is recommended so foreground task progress remains
  visible.

## Runtime validation note

The non-Root UI and recovery paths were exercised on Android 15/API 35,
Android 16/API 36, and Android 17/API 37 x86_64 emulators. The Google APIs images
used for that validation do not allow the application UID to execute
`/system/xbin/su`, so they cannot prove a real backup or restore. Run the
end-to-end task smoke test on a device with Magisk or KernelSU authorization
before shipping a production build.

The universal APK includes native `arm64-v8a`, `armeabi-v7a`, and `x86_64`
libraries. An arm64 API 37 system image was parsed successfully, but Android's
QEMU2 emulator cannot boot that architecture on this x86_64 Windows host; an
arm64 physical-device smoke test therefore remains a release gate.

The terminal entry point remains available for shell users. App-launched shell
commands are restricted by `app_bridge.sh` and documented in
`../docs/app-bridge-protocol.md`.
