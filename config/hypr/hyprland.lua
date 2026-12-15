-- Hyprland config (Lua) - asus
-- Modular: edita los archivos en conf/
-- Quickshell: /home/hery/.config/asus/quickshell/shell.qml

local cfg = os.getenv("HOME") .. "/.config/hypr/conf/"

dofile(cfg .. "monitors.lua")
dofile(cfg .. "programs.lua")
dofile(cfg .. "autostart.lua")
dofile(cfg .. "env.lua")
dofile(cfg .. "look.lua")
dofile(cfg .. "input.lua")
dofile(cfg .. "keybinds.lua")
dofile(cfg .. "rules.lua")
