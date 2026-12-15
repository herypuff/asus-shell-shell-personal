#!/usr/bin/env bash
# Wrapper para Steam/juegos: activa modo gaming, corre el juego y restaura al salir.
# Steam -> (tu juego) -> Propiedades -> Opciones de lanzamiento:
#   /home/hery/.config/asus/scripts/gaming/game-launch.sh %command%
set -uo pipefail

GAMING="${XDG_CONFIG_HOME:-$HOME/.config}/asus/scripts/gaming/gaming-mode.sh"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/asus"
LOG="$LOG_DIR/gaming.log"
mkdir -p "$LOG_DIR"

[ -x "$GAMING" ] || { echo "game-launch: falta $GAMING" >&2; exit 1; }

echo "[$(date '+%F %T')] gaming ON -> $*" >>"$LOG"
"$GAMING" on >>"$LOG" 2>&1

cleanup() {
    echo "[$(date '+%F %T')] gaming OFF (juego cerrado)" >>"$LOG"
    "$GAMING" off >>"$LOG" 2>&1
}
trap cleanup EXIT INT TERM

"$@"
exit $?
