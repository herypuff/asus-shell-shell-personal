#!/usr/bin/env bash
set -euo pipefail
# Restore the last wallpaper at login/boot (awww/s/www fallback).
DIR="${WALLPAPER_DIR:-/home/hery/Imágenes/wallpaper}"
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/asus/last_wallpaper"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/awww"

# Wait until the Hyprland socket is ready (max ~15s).
for _ in $(seq 1 30); do
  hyprctl monitors >/dev/null 2>&1 && break
  sleep 0.5
done

# Pick saved wallpaper, or the first image available.
WALL=""
if [ -f "$STATE_FILE" ]; then
  WALL="$(head -n1 "$STATE_FILE" | tr -d '\r')"
fi
if [ ! -f "${WALL:-}" ]; then
  WALL="$(find "$DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort | head -n1)"
fi
[ -n "${WALL:-}" ] && [ -f "$WALL" ] || exit 0

mkdir -p "$CACHE_DIR"

if command -v awww >/dev/null 2>&1; then
  # Start the daemon if needed and wait until it responds.
  if ! awww query >/dev/null 2>&1; then
    pgrep -x awww-daemon >/dev/null 2>&1 || (nohup awww-daemon >/dev/null 2>&1 & disown)
    for _ in $(seq 1 20); do
      awww query >/dev/null 2>&1 && break
      sleep 0.25
    done
  fi
  awww img "$WALL" --transition-type fade --transition-duration 1 >/dev/null 2>&1 || true
elif command -v swww >/dev/null 2>&1; then
  if ! swww query >/dev/null 2>&1; then
    pgrep -x swww-daemon >/dev/null 2>&1 || (nohup swww-daemon >/dev/null 2>&1 & disown)
    for _ in $(seq 1 20); do
      swww query >/dev/null 2>&1 && break
      sleep 0.25
    done
  fi
  swww img "$WALL" --transition-type fade --transition-duration 1 >/dev/null 2>&1 || true
elif command -v hyprpaper >/dev/null 2>&1; then
  pgrep -x hyprpaper >/dev/null 2>&1 || (nohup hyprpaper >/dev/null 2>&1 & disown)
  sleep 1
  MON="$(hyprctl monitors -j 2>/dev/null | grep -o '\"name\":\"[^\"]*\"' | head -1 | cut -d'\"' -f4)"
  hyprctl hyprpaper preload "$WALL" >/dev/null 2>&1 || true
  hyprctl hyprpaper wallpaper "${MON:+,$MON}$WALL" >/dev/null 2>&1 || true
fi

echo "$WALL"
