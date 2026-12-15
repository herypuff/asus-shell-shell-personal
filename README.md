# asus-desktop

mi setup de escritorio en arch + hyprland. lo dejo aquí por si formateo la pc y no quiero volver a configurar todo desde cero.

## que trae

- barra docked (workspaces, ventana, reloj, batería, botón de wallpaper)
- picker de wallpapers
- los colores se adaptan al wallpaper (rofi y kitty btw)
- osd de volumen/brillo
- cursor Bibata
- modo gaming (`SUPER+G`): apaga blur/sombras/animaciones para ganar fps. avisa con notificación y sirve para cualquier juego

## estructura

```
asus-desktop/
  install.sh                 # instala dependencias + copia las configs
  config/
    asus/                    # -> ~/.config/asus (shell, scripts, tema, paleta)
    hypr/hyprland.lua        # -> ~/.config/hypr/hyprland.lua
    rofi/                    # -> ~/.config/rofi/{asus.rasi,config.rasi}
    kitty/kitty.conf         # -> ~/.config/kitty/kitty.conf
```

## instalar (arch + hyprland)

```bash
git clone https://github.com/herypuff/asus-shell-shell-personal
cd asus-desktop
./install.sh
```

el install:
- instala `yay` si no lo tengo
- instala dependencias (hyprland, quickshell, awww, rofi, kitty, mako, etc.)
- hace backup de lo que ya tengas en `~/.local/state/asus/backup-<fecha>/`
- copia la config a `~/.config`

> mejor revisa `install.sh` antes de correrlo (usa `sudo`).

## uso

- wallpapers en `~/Imágenes/wallpaper/`
- picker: `SUPER + W` (o `asus wallpaper pick`)
- modo gaming: `SUPER + G` (toggle, te avisa cuando se prende/apaga)
- para juegos de Steam (Propiedades → Opciones de lanzamiento):
  ```
  /home/hery/.config/asus/scripts/gaming/game-launch.sh %command%
  ```
  se activa al abrir el juego y se apaga al cerrarlo

## dependencias

hyprland, quickshell, awww, rofi, kitty, mako, python + pillow, ffmpeg, jq, grim, wtype,
wl-clipboard, brightnessctl, playerctl, pipewire/wireplumber, libnotify, polkit-kde-agent.

## notas

- la config de Hyprland es en **Lua** (`hyprland.lua`) (probado en 0.57.2).
- los colores cambian según el wallpaper, no hay nada fijo.
- revisa `config/hypr/hyprland.lua` por si tu monitor/rutas son otras.
# asus-shell-shell-personal
# asus-shell-shell-personal
# asus-shell-shell-personal
