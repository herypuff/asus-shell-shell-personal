#!/usr/bin/env bash
set -euo pipefail
# Sync the theme (and the remembered wallpaper) with the wallpaper that is
# currently displayed. Used by the Quickshell watcher so the bar follows the
# wallpaper even when it was changed outside the picker/script.
WALL="${1:-}"
[ -n "${WALL:-}" ] && [ -f "$WALL" ] || exit 1
WALL="$(realpath "$WALL")"

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/asus"
mkdir -p "$STATE_DIR"
LOG_FILE="$STATE_DIR/theme.log"
CONFIG_ROOT="${ASUS_CONFIG_ROOT:-/home/hery/.config/asus}"
THEME_CLI="${ASUS_THEME_CLI:-$CONFIG_ROOT/cli/asus}"

printf '%s\n' "$WALL" > "$STATE_DIR/last_wallpaper"

for _ in 1 2 3; do
  if python3 "$THEME_CLI" theme "$WALL" --config-root "$CONFIG_ROOT" >>"$LOG_FILE" 2>&1; then
    exit 0
  fi
  sleep 0.3
done

printf '[%s] watcher theme failed for %s\n' "$(date '+%F %T')" "$WALL" >>"$LOG_FILE"
exit 1
