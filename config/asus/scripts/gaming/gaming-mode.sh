#!/usr/bin/env bash
# asus gaming mode: baja efectos del compositor para liberar GPU/iGPU.
# Uso: gaming-mode.sh {on|off|status|toggle}
#
# Nota: tu config es Lua (hyprland.lua), asi que los cambios en caliente
# se hacen con `hyprctl eval` + hl.config, NO con `hyprctl keyword`.
set -uo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/asus"
STATE="$STATE_DIR/gaming.state"
mkdir -p "$STATE_DIR"

HAS_HYPR=0
command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1 && HAS_HYPR=1

eval_lua() { [ "$HAS_HYPR" = 1 ] && hyprctl eval "$1" >/dev/null 2>&1 || true; }

notify() { # titulo, cuerpo, urgencia
    command -v notify-send >/dev/null 2>&1 || return 0
    notify-send -a "asus gaming" -u "${3:-normal}" -t 5000 "$1" "${2:-}" >/dev/null 2>&1 || true
}

set_blur()   { eval_lua "hl.config({ decoration = { blur = { enabled = $1 } } })"; }
set_shadow() { eval_lua "hl.config({ decoration = { shadow = { enabled = $1 } } })"; }
set_anim()   { eval_lua "hl.config({ animations = { enabled = $1 } })"; }
set_vrr()    { eval_lua "hl.config({ misc = { vrr = $1 } })"; }

# get_opt <option> -> imprime el valor crudo del campo bool/int
get_opt() {
    [ "$HAS_HYPR" = 1 ] || { echo ""; return; }
    hyprctl -j getoption "$1" 2>/dev/null | sed -n 's/.*"\(bool\|int\)": *\([^,}]*\).*/\2/p'
}

save_state() {
    # Desktop normal de asus = efectos encendidos. Guardamos esos valores
    # fijos para que "off" siempre restaure bien aunque se llame dos veces.
    [ -e "$STATE" ] && return
    printf 'blur=true\nshadow=true\nanim=true\nvrr=0\n' > "$STATE"
}

restore_state() {
    [ -e "$STATE" ] || return
    local blur="" shadow="" anim="" vrr=""
    # shellcheck disable=SC1090
    . "$STATE"
    set_blur   "${blur:-true}"
    set_shadow "${shadow:-true}"
    set_anim   "${anim:-true}"
    set_vrr    "${vrr:-0}"
    rm -f "$STATE"
}

on() {
    save_state
    set_blur false
    set_shadow false
    set_anim false
    set_vrr 1
    command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl set performance >/dev/null 2>&1 || true
    echo "asus: gaming ON (blur/shadow/anim off, vrr on, performance)"
    notify "Modo gaming ACTIVADO" "Blur, sombras y animaciones apagados · VRR on · performance"
}

off() {
    restore_state
    echo "asus: gaming OFF (efectos restaurados)"
    notify "Modo gaming desactivado" "Efectos restaurados" low
}

status() {
    if [ -e "$STATE" ]; then echo "gaming: ON"; else echo "gaming: OFF"; fi
    [ "$HAS_HYPR" = 1 ] || { echo "hyprctl no disponible"; return; }
    printf '  %-28s %s\n' decoration:blur:enabled   "$(get_opt decoration:blur:enabled)"
    printf '  %-28s %s\n' decoration:shadow:enabled "$(get_opt decoration:shadow:enabled)"
    printf '  %-28s %s\n' animations:enabled        "$(get_opt animations:enabled)"
    printf '  %-28s %s\n' misc:vrr                  "$(get_opt misc:vrr)"
}

case "${1:-toggle}" in
    on)     on ;;
    off)    off ;;
    status) status ;;
    toggle) [ -e "$STATE" ] && off || on ;;
    *) echo "uso: $0 {on|off|status|toggle}" >&2; exit 2 ;;
esac
