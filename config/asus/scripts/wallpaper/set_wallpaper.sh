#!/usr/bin/env bash
set -euo pipefail
# Set wallpaper (swww if available, else hyprpaper fallback) and optionally run theme generator.
WALL="${1:-}"
DIR="${WALLPAPER_DIR:-/home/hery/Imágenes/wallpaper}"
THEME_CLI="${ASUS_THEME_CLI:-/home/hery/.config/asus/cli/asus}"

pick_wall() {
  local files=()
  while IFS= read -r -d '' f; do files+=("$f"); done < <(find "$DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print0 | sort -z)
  [ "${#files[@]}" -gt 0 ] || { echo "No wallpapers in $DIR" >&2; exit 1; }
  printf '%s\n' "${files[@]}" | rofi -dmenu -i -p "Wallpaper" -theme "/home/hery/.config/rofi/asus.rasi"
}

if [ -z "$WALL" ]; then
  WALL="$(pick_wall || true)"
fi
[ -n "${WALL:-}" ] || exit 0
[ -f "$WALL" ] || { echo "Not found: $WALL" >&2; exit 1; }
WALL="$(realpath "$WALL")"

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/asus"
mkdir -p "$STATE_DIR"
LOG_FILE="$STATE_DIR/theme.log"

# If the image is still being downloaded/copied, wait until its size stops
# changing before reading it (otherwise theme extraction can fail).
wait_until_stable() {
  local prev=-1 cur
  for _ in $(seq 1 30); do
    if [ -s "$WALL" ]; then
      cur="$(stat -c %s "$WALL" 2>/dev/null || echo 0)"
      if [ "$cur" = "$prev" ] && [ "$cur" -gt 0 ]; then return 0; fi
      prev="$cur"
    fi
    sleep 0.2
  done
}
wait_until_stable

# Remember it so it can be restored on next boot/login.
printf '%s\n' "$WALL" > "$STATE_DIR/last_wallpaper"

ensure_awww_daemon() {
  awww query >/dev/null 2>&1 && return 0
  pgrep -x awww-daemon >/dev/null 2>&1 || (nohup awww-daemon >/dev/null 2>&1 & disown)
  for _ in $(seq 1 20); do
    awww query >/dev/null 2>&1 && return 0
    sleep 0.15
  done
  return 1
}

ensure_swww_daemon() {
  swww query >/dev/null 2>&1 && return 0
  pgrep -x swww-daemon >/dev/null 2>&1 || (nohup swww-daemon >/dev/null 2>&1 & disown)
  for _ in $(seq 1 20); do
    swww query >/dev/null 2>&1 && return 0
    sleep 0.15
  done
  return 1
}

if command -v awww >/dev/null 2>&1; then
  mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/awww"
  if ensure_awww_daemon; then
    if ! awww img "$WALL" --transition-type fade --transition-duration 1 >>"$LOG_FILE" 2>&1; then
      printf '[%s] awww img failed for %s\n' "$(date '+%F %T')" "$WALL" >>"$LOG_FILE"
    fi
  else
    printf '[%s] awww-daemon unavailable for %s\n' "$(date '+%F %T')" "$WALL" >>"$LOG_FILE"
  fi
elif command -v swww >/dev/null 2>&1; then
  if ensure_swww_daemon; then
    if ! swww img "$WALL" --transition-type fade --transition-duration 1 >>"$LOG_FILE" 2>&1; then
      printf '[%s] swww img failed for %s\n' "$(date '+%F %T')" "$WALL" >>"$LOG_FILE"
    fi
  fi
elif command -v hyprctl >/dev/null 2>&1 && command -v hyprpaper >/dev/null 2>&1; then
  pgrep -x hyprpaper >/dev/null 2>&1 || (hyprpaper >/dev/null 2>&1 &)
  MON="$(hyprctl monitors -j 2>/dev/null | grep -o '"name":"[^"]*"' | head -1 | cut -d'"' -f4)"
  hyprctl hyprpaper preload "$WALL" >/dev/null 2>&1 || true
  if [ -n "$MON" ]; then
    hyprctl hyprpaper wallpaper "$MON,$WALL" >/dev/null 2>&1 || true
  else
    hyprctl hyprpaper wallpaper ",$WALL" >/dev/null 2>&1 || true
  fi
fi

# Optional: update theme colors from wallpaper (non-fatal, but retry because
# the file may still be settling or ffmpeg may briefly fail).
# The Quickshell theme polls shared/palette.json, so colors update live.
if [ -x "$THEME_CLI" ]; then
  theme_ok=0
  for _ in 1 2 3 4 5; do
    if python3 "$THEME_CLI" theme "$WALL" --config-root "/home/hery/.config/asus" >>"$LOG_FILE" 2>&1; then
      theme_ok=1
      break
    fi
    sleep 0.4
  done
  if [ "$theme_ok" -ne 1 ]; then
    printf '[%s] theme generation failed for %s\n' "$(date '+%F %T')" "$WALL" >>"$LOG_FILE"
    command -v notify-send >/dev/null 2>&1 && \
      notify-send -a asus "Wallpaper" "No se pudo generar el tema para $(basename "$WALL")" 2>/dev/null || true
  fi
fi

echo "$WALL"
