#!/system/bin/sh
set -eu

MODE="${1:-backup}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/backup_settings.conf"

echo "Backup Script Android wrapper"
echo "Mode: $MODE"
echo "Script dir: $SCRIPT_DIR"

if [ -f "$CONFIG_FILE" ]; then
  echo "Config:"
  sed 's/^/  /' "$CONFIG_FILE"
else
  echo "Missing backup_settings.conf"
fi

case "$MODE" in
  check)
    id
    echo "Root shell check complete."
    ;;
  backup)
    echo "Placeholder backup complete."
    echo "Replace app/src/main/assets/backup_script with YAWAsau/backup_script files."
    ;;
  restore)
    echo "Placeholder restore complete."
    echo "Replace app/src/main/assets/backup_script with YAWAsau/backup_script files."
    ;;
  *)
    echo "Unknown mode: $MODE" >&2
    exit 2
    ;;
esac
