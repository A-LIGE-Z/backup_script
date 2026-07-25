# SpeedBackup App Bridge Protocol

`app_bridge.sh` is the non-interactive boundary between the Android application
and the existing shell engine. The terminal menu remains the supported entry
point for human shell users.

## Invocation

```sh
su -c "SPEEDBACKUP_OUTPUT_PATH=/storage/emulated/0/SpeedBackup /path/app_bridge.sh backup"
```

The Android launcher probes both common root-shell forms. Magisk/KernelSU
devices normally use `su -c <command>`, while AOSP userdebug images may use
`su 0 sh -c <command>`. The selected form is reused for the task and its
cancellation command.

The command must be one of the advertised capabilities. Unknown commands exit
with code 64 and are never evaluated as shell source.

## Event stream

Machine-readable lines start with `SB_EVENT`, followed by a tab and one JSON
object. All other output is an opaque human log line.

```text
SB_EVENT\t{"version":1,"event":"started","command":"backup","code":0}
SB_EVENT\t{"version":1,"event":"completed","command":"backup","code":0}
```

Consumers must ignore unknown JSON fields and unknown event names. Version 1
events use `started`, `completed`, `failed`, and `capabilities`.

## Exit codes

- `0`: command completed successfully
- `64`: invalid command or invocation
- `66`: engine files are missing
- `77`: root permission is unavailable
- other: exit status returned by the existing engine command

## Safety invariants

- Commands are selected by a fixed case statement and are never passed to
  `eval`.
- API mode suppresses the interactive menu without changing terminal behavior.
- API mode never waits for volume keys or stdin. If an unexpected engine
  choice is required, the historical first/default option is selected; an
  unspecified Android user defaults to user 0.
- Destructive restore is confirmed in Flutter before the bridge is invoked.
- Flutter passes paths through a native allowlisted launcher; user-provided
  strings are not interpolated directly into command names.
- A task is successful only after both a zero process exit and a `completed`
  event have been observed.
