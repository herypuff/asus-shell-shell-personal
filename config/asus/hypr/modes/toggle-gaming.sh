#!/usr/bin/env bash
set -euo pipefail
# Toggle default <-> gaming mode and reload Hyprland.
CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/asus/hypr"
ACTIVE="$CFG_DIR/modes/active.conf"
DEFAULT="$CFG_DIR/modes/default.conf"
GAMING="$CFG_DIR/modes/gaming.conf"

mkdir -p "$CFG_DIR/modes"
[ -e "$ACTIVE" ] || ln -sf "$DEFAULT" "$ACTIVE"

current="$(readlink -f "$ACTIVE" || true)"
if [[ "$current" == "$(readlink -f "$GAMING")" ]]; then
  ln -sf "$DEFAULT" "$ACTIVE"; mode="default"
else
  ln -sf "$GAMING" "$ACTIVE"; mode="gaming"
fi

command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
echo "asus: $mode mode"
