#!/system/bin/sh

# Stable non-interactive entry point for the Flutter application. Human-readable
# engine output remains on stdout; machine events are prefixed with SB_EVENT.

set -o pipefail 2>/dev/null || true

MODDIR="${0%/*}"
conf_path="$MODDIR/backup_settings.conf"
export MODDIR conf_path
export SPEEDBACKUP_API_MODE=1
export SPEEDBACKUP_EVENT_MODE=1
export SPEEDBACKUP_ENTRY_MODE="api"
export SPEEDBACKUP_ENTRY_SCRIPT="$0"
export SPEEDBACKUP_ENTRY_QUIET_TRAP=1
export SPEEDBACKUP_NONINTERACTIVE=1
if [ -z "${user:-}" ]; then
	user=0
fi
export user

emit_event() {
	_event="$1"
	_command="$2"
	_code="${3:-0}"
	printf 'SB_EVENT\t{"version":1,"event":"%s","command":"%s","code":%s}\n' \
		"$_event" "$_command" "$_code"
}

fail_usage() {
	echo "Usage: app_bridge.sh <capabilities|list-apps|backup|backup-updated|backup-media|backup-wifi|stats|remote-test|restore>" >&2
	emit_event "failed" "${1:-unknown}" 64
	exit 64
}

command_name="${1:-}"
case "$command_name" in
	capabilities|list-apps|backup|backup-updated|backup-media|backup-wifi|stats|remote-test|restore) ;;
	*) fail_usage "$command_name" ;;
esac

if [ "$(whoami 2>/dev/null)" != "root" ]; then
	echo "Root permission is required" >&2
	emit_event "failed" "$command_name" 77
	exit 77
fi

if [ ! -f "$MODDIR/tools/tools.sh" ]; then
	echo "$MODDIR/tools/tools.sh is missing" >&2
	emit_event "failed" "$command_name" 66
	exit 66
fi

if [ "$command_name" = "capabilities" ]; then
	printf 'SB_EVENT\t{"version":1,"event":"capabilities","command":"capabilities","code":0,"commands":["list-apps","backup","backup-updated","backup-media","backup-wifi","stats","remote-test","restore"]}\n'
	exit 0
fi

if [ "$command_name" = "restore" ]; then
	backup_id="${2:-}"
	case "$backup_id" in Backup_zstd_[0-9]*|Backup_tar_[0-9]*) ;; *) fail_usage "$command_name" ;; esac
	case "$backup_id" in *[!A-Za-z0-9._-]*) fail_usage "$command_name" ;; esac
	restore_root="${SPEEDBACKUP_OUTPUT_PATH:-/storage/emulated/0/SpeedBackup}/$backup_id"
	if [ ! -f "$restore_root/restore_settings.conf" ] || [ ! -f "$restore_root/tools/tools.sh" ] || [ ! -f "$restore_root/appList.txt" ]; then
		echo "Backup is incomplete: $backup_id" >&2
		emit_event "failed" "$command_name" 66
		exit 66
	fi
	emit_event "started" "$command_name" 0
	/system/bin/sh -c '
		MODDIR="$1"
		conf_path="$1/restore_settings.conf"
		user="${user:-0}"
		export MODDIR conf_path user SPEEDBACKUP_NONINTERACTIVE=1 SPEEDBACKUP_ENTRY_QUIET_TRAP=1 SPEEDBACKUP_ENTRY_MODE=3 SPEEDBACKUP_ENTRY_SCRIPT="$0"
		. "$1/tools/tools.sh"
	' "$restore_root/recover.sh" "$restore_root"
	result=$?
	if [ "$result" -eq 0 ]; then emit_event "completed" "$command_name" 0; else emit_event "failed" "$command_name" "$result"; fi
	exit "$result"
fi

. "$MODDIR/tools/tools.sh"

# API calls must never wait for volume keys or an interactive terminal.
low_battery_mode=2
keyboard_input=1
background_execution=0
update=0
notification_enable=0
if [ -n "${SPEEDBACKUP_OUTPUT_PATH:-}" ]; then
	Output_path="$SPEEDBACKUP_OUTPUT_PATH"
fi

emit_event "started" "$command_name" 0
case "$command_name" in
	list-apps) Getlist ;;
	backup) backup ;;
	backup-updated) backup_update_apk ;;
	backup-media) backup_media ;;
	backup-wifi) wifi ;;
	stats) Stats_Dispatch ;;
	remote-test) remote_test ;;
esac
result=$?

case "$result" in ''|*[!0-9]*) result=1 ;; esac
if [ "$result" -eq 0 ]; then
	emit_event "completed" "$command_name" 0
else
	emit_event "failed" "$command_name" "$result"
fi
exit "$result"
