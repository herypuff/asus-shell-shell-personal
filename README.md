# asus-desktop

mi setup de escritorio en arch + hyprland. lo dejo aquí por si formateo la pc y no quiero volver a configurar todo desde cero.

## que trae

- barra docked (workspaces, ventana, reloj, batería, botón de wallpaper)
- picker de wallpapers
- los colores se adaptan al wallpaper (rofi y kitty btw)
- osd de volumen/brillo
- notificaciones (mako) chicas, se van a los 5s
- cursor Bibata
- modo gaming (`SUPER+G`)

## estructura

```
asus-desktop/
  install.sh                 # instala dependencias + copia las configs
  config/
    asus/                    # -> ~/.config/asus (shell, scripts, tema, paleta)
    hypr/
      hyprland.lua           # entrypoint (carga conf/*.lua)
      conf/                  # monitors, keybinds, rules, look, input, env, autostart...
    rofi/                    # -> ~/.config/rofi/{asus.rasi,config.rasi}
    kitty/kitty.conf         # -> ~/.config/kitty/kitty.conf
    mako/config              # -> ~/.config/mako/config
```

## instalar (arch + hyprland)

```bash
git clone https://github.com/herypuff/asus-shell-shell-personal
cd asus-desktop
./install.sh
```

el install:
- instala `yay` si no esta
- instala dependencias (hyprland, quickshell, awww, rofi, kitty, mako, etc.)
- hace backup de lo que ya tengas en `~/.local/state/asus/backup-<fecha>/`
- copia la config a `~/.config`

> mejor revisa `install.sh` antes de correrlo (usa `sudo`).

## uso

- wallpapers en `~/Imágenes/wallpaper/`
- picker: `SUPER + W` (o `asus wallpaper pick`)
- modo gaming: `SUPER + G` (toggle, te avisa cuando se prende/apaga)
- para cualquier juego de Steam (Propiedades → Opciones de lanzamiento):
  ```
  /home/hery/.config/asus/scripts/gaming/game-launch.sh %command%
  ```

## dependencias

hyprland, quickshell, awww, rofi, kitty, mako, python + pillow, ffmpeg, jq, grim, wtype,
wl-clipboard, brightnessctl, playerctl, pipewire/wireplumber, libnotify, polkit-kde-agent.

## notas

- la config de Hyprland es en **Lua** (`hyprland.lua`) (probado en 0.57.2).
- los colores cambian según el wallpaper, no hay nada fijo.
- revisa `config/hypr/hyprland.lua` por si tu monitor/rutas son otras.
