# SpeedBackup Flutter App Plan

## Goal

Build an installable Flutter backup manager in `D:\AI\backup_script` that
uses the existing shell engine, follows the information architecture and
Material 3 visual language of Android-DataBackup, and supports Android 15
through Android 17 (API 35-37).

The reference project is used only for layout and interaction patterns. Its
name, branding, and assets are not copied.

## Product Scope

### Version 1 core

- Root capability and Android version checks.
- Installed application discovery and multi-selection.
- Application, media, Wi-Fi, and updated-application backup commands.
- Foreground backup execution with notification, wake lock, cancellation,
  structured task events, and a bounded log view.
- Material 3 light/dark themes, predictive back, dynamic text support, and
  phone/tablet responsive layout.
- Engine-backed backup/restore settings for application data, OBB, media,
  restore scope, and running-application handling.
- Noninteractive, allowlisted shell bridge that preserves the original
  terminal workflow.

### Optional follow-up capabilities

- WorkManager schedules and battery/network/storage constraints.
- Remote backup discovery and staged cloud restore.
- Rich multi-run task history beyond the persisted latest task.

## UI Direction

- No persistent bottom navigation. Home is the hub; Restore, Tasks, and
  Settings are independent routes with predictable system back behavior.
- Large page titles, generous vertical spacing, version chip, and tonal
  overview panels.
- Pink, yellow, purple, orange, and red quick actions with consistent Material
  icons, 48 dp minimum touch targets, and visible pressed/disabled states.
- Full-screen app selector with large search field, filters, checkboxes, and a
  safe-area-aware Continue action.
- Use semantic theme colors for system state; never communicate success or
  failure by color alone.

## Architecture

1. Flutter presentation and state live under `flutter_app/lib/src`.
2. `BackupPlatform` is the testable boundary between Dart and Android.
3. `MainActivity` provides allowlisted method/event channels.
4. `BackupTaskService` owns foreground execution, wake lock, notification,
   cancellation, and event forwarding.
5. `EngineInstaller` extracts the bundled shell engine into app-private
   storage.
6. `app_bridge.sh` exposes stable noninteractive commands and `SB_EVENT` JSON
   events while `tools/tools.sh` keeps its original terminal entry point.

## Delivery Plan

### Phase 1: Foundation (complete)

- Clone and preserve the existing backup engine.
- Create the Flutter/Android project and set min SDK 35, target/compile SDK 37,
  Java/Kotlin 17, with arm64-v8a plus Flutter compatibility ABIs.
- Add the shell bridge protocol and engine asset packaging.

### Phase 2: Core backup workflow (complete)

- Implement root/environment checks and installed-app discovery.
- Implement app selection persistence and foreground backup commands.
- Stream task lifecycle and logs to Flutter, with cancellation support.

### Phase 3: Reference UI (complete)

- Implement Home, application selector, Restore shell, Tasks, and Settings.
- Match Android-DataBackup's hierarchy without copying branding/assets.
- Add responsive layout, light/dark Material 3 themes, predictive back, safe
  areas, semantics, and stable test keys.

### Phase 4: Restore and storage (complete)

- Scan and validate complete local backup directories, then route guarded
  restore identifiers through the bridge.
- Present restore candidates, selection, confirmation, progress, and recovery
  actions in Flutter.
- Add SAF directory selection and persist URI permission.

### Phase 5: Remote backup and security (complete)

- Add WebDAV/SMB forms, connectivity checks, and explicit local fallback.
- Store secrets with Android Keystore encrypted credentials; never emit secrets
  to logs or shell event payloads.
- Materialize credentials only for a running engine task and clear plaintext
  values afterward.

### Phase 6: Reliability and release (UI/runtime validation complete; real-Root gate pending)

- Persist the active task and reconcile interrupted state after process
  restart. (complete)
- Add script contract, model, widget, responsive-layout, and engine-settings
  tests, including the API/library-mode bridge guard. (complete)
- Run Android Lint, configure project-specific release signing, and produce
  verified Debug/Release APKs. (complete)
- Validate install, launch, navigation, selection, dark mode, landscape, and
  Root-denied recovery on API 35, 36, and 37.
- Validate backup, cancellation, restore, notification permissions, and
  process-death recovery on a device where the app UID can receive Magisk or
  KernelSU authorization. The available Google APIs images do not grant that
  permission to third-party app UIDs, so this remains an explicit release
  gate rather than an unverified claim.
- Treat WorkManager scheduling and remote restore discovery as optional
  enhancements rather than blockers for the interactive version 1 workflow.

## Current Verification

- `flutter analyze`: no issues.
- `flutter test`: 20 tests pass, including the Root-shell invocation contract,
  dark theme, responsive layouts, and Root recovery states.
- Android `lintRelease`: succeeds; remaining output is limited to toolchain
  compatibility/deprecation notices.
- `flutter build apk --debug`: succeeds.
- `flutter build apk --release`: succeeds with a project-specific RSA 4096
  certificate and APK Signature Scheme v3.
- Release APK SHA-256:
  `1A21B410BDC624556F203D6ED55225B92946E24ADBDE68926F5CBFE0588C98A3`.
- APK metadata confirms min SDK 35, target/compile SDK 37, and arm64-v8a,
  armeabi-v7a, and x86_64 native code.
- The packaged engine configuration contains empty WebDAV/SMB password fields.
- On API 37, an upgrade from the pre-fix release refreshed the private engine
  marker from `1` to `1-2`; the extracted shell entry point contains LF line
  endings and the no-Root task path terminates cleanly without an app crash.
- Debug APK: `flutter_app/build/app/outputs/flutter-apk/app-debug.apk`.
- Release APK: `flutter_app/build/app/outputs/flutter-apk/app-release.apk`.

### Device evidence

- `SpeedBackupApi35` (Android 15 / API 35, x86_64): the app was installed and
  launched; the home semantics, Settings route, app selector/search state,
  dark theme, landscape layout, and Root-denied recovery action were checked.
  Evidence: `flutter_app/build/api35-home-fixed2.png`,
  `flutter_app/build/api35-dark.png`, and
  `flutter_app/build/api35-landscape.png`.
- `SpeedBackupApi36` (Android 16 / API 36, x86_64): the release APK installed and
  launched; the hierarchy exposed `Android API 36 / Root denied`, and the
  Settings route was reachable. A one-time System UI ANR dialog appeared
  during emulator startup; choosing Wait recovered the emulator and no app
  fatal exception was observed. Evidence:
  `flutter_app/build/api36-release-ok.png`.
- `SpeedBackupApi37` (Android 17 / API 37, x86_64): the release APK installed and
  launched. After the first-frame settling period, the UI hierarchy exposed
  `Android API 37 / Root denied`, storage, and quick-action semantics; no app
  fatal exception was observed. Evidence:
  `flutter_app/build/api37-final-release.png` and
  `flutter_app/build/api37-final-ui.xml`.

### Root runtime limitation

The Google APIs images allow `adb root` and host-side `su 0 sh -c id`, but
`/system/xbin/su` is `root:shell` mode `750`, so the application UID cannot
execute it. The app therefore correctly reports Root denied on these images.
The Magisk/KernelSU and AOSP-userdebug command forms are covered by the
`android_root_contract_test.dart` contract test, but a real backup/restore
run still requires a rooted device or a modified emulator image.

The API 37 arm64-v8a image is available to the SDK and passes package parsing,
but QEMU2 rejects arm64 AVD startup on this x86_64 Windows host. The release APK
does contain arm64-v8a Flutter native libraries; runtime verification on an
arm64 phone remains required before production distribution.

## Acceptance Criteria

- The app installs and launches on API 35, 36, and 37 test devices/emulators;
  the non-Root UI and recovery paths are verified on all three API levels.
- The universal APK contains arm64-v8a native code; an arm64 physical-device
  smoke test remains required because the available host is x86_64.
- Unsupported/root-denied states explain the cause and recovery action.
- A selected backup runs outside the activity lifecycle and reports an
  accurate terminal state after completion, failure, or cancellation.
- No interactive shell prompt can block an app-launched command.
- All command names are allowlisted and user values are safely encoded.
- Primary workflows remain usable at 320 dp width, in landscape, in dark mode,
  and with 200% text scaling.
- Release artifacts contain the expected engine files and no plaintext remote
  credentials.
- A real-Root smoke test is required before claiming the end-to-end backup and
  restore acceptance criteria as complete.
