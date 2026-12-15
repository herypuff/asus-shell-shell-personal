#!/usr/bin/env bash
# asus-desktop installer (Arch/CachyOS)
# Instala dependencias (yay + quickshell + paquetes) y despliega las configs.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CFG_SRC="$REPO_DIR/config"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.local/state/asus/backup-$TS"

log()  { printf '\033[1;32m[asus]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[asus]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[asus]\033[0m %s\n' "$*" >&2; }

need_cmd() { command -v "$1" >/dev/null 2>&1; }

ensure_arch() {
  if ! need_cmd pacman; then
    err "Este instalador es para Arch/CachyOS (necesita pacman)."
    exit 1
  fi
}

ensure_sudo() {
  if ! need_cmd sudo; then
    err "Necesito sudo para instalar paquetes."
    exit 1
  fi
  sudo -v
}

install_yay() {
  if need_cmd yay; then
    log "yay ya instalado: $(yay --version | head -1)"
    return
  fi
  log "Instalando yay (AUR helper)..."
  sudo pacman -S --needed --noconfirm base-devel git
  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  git clone https://aur.archlinux.org/yay.git "$tmp/yay"
  (cd "$tmp/yay" && makepkg -si --noconfirm)
  rm -rf "$tmp"
  trap - RETURN
  log "yay instalado: $(yay --version | head -1)"
}

install_packages() {
  # Paquetes oficiales (repo)
  local pkgs=(
    hyprland
    kitty
    rofi
    awww
    mako
    brightnessctl
    playerctl
    wireplumber
    pipewire
    pipewire-pulse
    wl-clipboard
    wtype
    grim
    jq
    python
    python-pillow
    ffmpeg
    libnotify
    polkit-kde-agent
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    gsettings-desktop-schemas
  )

  # Fuentes/cursor (opcionales pero recomendados; no fallar si no existen)
  local opt_pkgs=(
    ttf-jetbrains-mono-nerd
    inter-font
    bibata-cursor-theme
  )

  log "Instalando paquetes base (pacman)..."
  sudo pacman -S --needed --noconfirm "${pkgs[@]}"

  log "Instalando paquetes opcionales (fuentes/cursor)..."
  for p in "${opt_pkgs[@]}"; do
    if pacman -Si "$p" >/dev/null 2>&1; then
      sudo pacman -S --needed --noconfirm "$p" || warn "No pude instalar $p (sigue)"
    else
      warn "$p no está en repos oficiales; intenta con yay si lo necesitas"
    fi
  done

  # quickshell (AUR en muchos sistemas; en CachyOS puede estar en repo)
  if pacman -Si quickshell >/dev/null 2>&1; then
    log "Instalando quickshell desde repos..."
    sudo pacman -S --needed --noconfirm quickshell
  else
    log "Instalando quickshell desde AUR (yay)..."
    yay -S --needed --noconfirm quickshell || {
      warn "Fallo 'quickshell'. Probando 'quickshell-git'..."
      yay -S --needed --noconfirm quickshell-git
    }
  fi
}

backup_if_exists() {
  local target="$1"
  if [ -e "$target" ] || [ -L "$target" ]; then
    mkdir -p "$BACKUP_DIR"
    local rel
    rel="${target#$HOME/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -a "$target" "$BACKUP_DIR/$rel"
    log "Backup: $target -> $BACKUP_DIR/$rel"
  fi
}

deploy() {
  log "Desplegando configuración en ~/.config ..."
  mkdir -p "$HOME/.config" "$HOME/.local/state/asus" "$HOME/.cache/awww" "$HOME/Imágenes/wallpaper"

  backup_if_exists "$HOME/.config/asus"
  backup_if_exists "$HOME/.config/hypr/hyprland.lua"
  backup_if_exists "$HOME/.config/hypr/conf"
  backup_if_exists "$HOME/.config/rofi/asus.rasi"
  backup_if_exists "$HOME/.config/rofi/config.rasi"

  # asus (reemplazo completo de la carpeta asus)
  rm -rf "$HOME/.config/asus"
  cp -a "$CFG_SRC/asus" "$HOME/.config/asus"

  # hyprland (modular)
  mkdir -p "$HOME/.config/hypr/conf"
  cp -a "$CFG_SRC/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
  cp -a "$CFG_SRC/hypr/conf/." "$HOME/.config/hypr/conf/"

  # rofi
  mkdir -p "$HOME/.config/rofi"
  cp -a "$CFG_SRC/rofi/asus.rasi" "$HOME/.config/rofi/asus.rasi"
  cp -a "$CFG_SRC/rofi/config.rasi" "$HOME/.config/rofi/config.rasi"

  # mako (notificaciones)
  if [ -f "$CFG_SRC/mako/config" ]; then
    backup_if_exists "$HOME/.config/mako/config"
    mkdir -p "$HOME/.config/mako"
    cp -a "$CFG_SRC/mako/config" "$HOME/.config/mako/config"
  fi

  # kitty (merge suave: solo nuestros archivos)
  mkdir -p "$HOME/.config/kitty"
  cp -a "$CFG_SRC/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
  [ -f "$CFG_SRC/kitty/dark-theme.auto.conf" ] && cp -a "$CFG_SRC/kitty/dark-theme.auto.conf" "$HOME/.config/kitty/dark-theme.auto.conf" || true

  # permisos
  chmod +x "$HOME/.config/asus/cli/asus" \
           "$HOME/.config/asus/scripts/wallpaper/"*.sh \
           "$HOME/.config/asus/scripts/gaming/"*.sh \
           "$HOME/.config/asus/hypr/modes/toggle-gaming.sh" 2>/dev/null || true

  # symlink util
  mkdir -p "$HOME/.local/bin"
  ln -sf "$HOME/.config/asus/cli/asus" "$HOME/.local/bin/asus"
}

post_install() {
  # cursor (best-effort)
  if need_cmd gsettings; then
    gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true
  fi

  # recargar hyprland si estamos dentro de una sesión
  if need_cmd hyprctl && hyprctl version >/dev/null 2>&1; then
    log "Recargando Hyprland..."
    hyprctl reload >/dev/null 2>&1 || true
  fi

  log "Listo."
  echo
  echo "Siguientes pasos:"
  echo "  1. Cierra sesión y entra a Hyprland (o reinicia)."
  echo "  2. Pon wallpapers en:  ~/Imágenes/wallpaper/"
  echo "  3. Abre el picker:     SUPER + W   (o: asus wallpaper pick)"
  echo "  4. Modo gaming:        SUPER + G"
  echo "  5. Juegos Steam (Propiedades > Opciones de lanzamiento):"
  echo "       $HOME/.config/asus/scripts/gaming/game-launch.sh %command%"
  echo
  echo "Backups (si había algo): $BACKUP_DIR"
}

main() {
  ensure_arch
  ensure_sudo
  install_yay
  install_packages
  deploy
  post_install
}

main "$@"
