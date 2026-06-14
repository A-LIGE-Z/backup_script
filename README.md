# Backup Script Android

Android Studio project for wrapping [YAWAsau/backup_script](https://github.com/YAWAsau/backup_script) in a small Android app with Rust-powered JNI helpers.

## What is included

- Native Android app module in `app/`.
- Rust `cdylib` JNI crate in `rust/backup_native/`.
- A script asset folder at `app/src/main/assets/backup_script/`.
- In-app config editor for `backup_settings.conf`.
- Root execution through `su -c`.

The bundled `start.sh` is a safe placeholder. Replace the contents of `app/src/main/assets/backup_script/` with the real files from `YAWAsau/backup_script` before using it for real backups.

## Open in Android Studio

1. Open this folder as an Android Studio project.
2. Install Rust targets and cargo-ndk:

   ```powershell
   rustup target add aarch64-linux-android armv7-linux-androideabi
   cargo install cargo-ndk
   ```

3. Sync Gradle.
4. Build or run the `app` configuration on a rooted Android device.

## Runtime behavior

On launch, the app copies `assets/backup_script` to:

```text
/data/data/com.yawasau.backupscript/files/backup_script
```

The Check, Backup, and Restore buttons build a shell command in Rust and execute it with:

```text
su -c "cd '<script-dir>' && export BACKUP_APP_ANDROID=1 && sh ./start.sh <mode>"
```

## Replacing with the GitHub script

Copy the original repository files into:

```text
app/src/main/assets/backup_script/
```

At minimum, keep:

- `start.sh`
- `backup_settings.conf`
- any `tools/` or helper files used by the script

If the original script expects interactive terminal input, adapt `start.sh` to accept `backup`, `restore`, and `check` arguments or translate those modes in the placeholder wrapper.
