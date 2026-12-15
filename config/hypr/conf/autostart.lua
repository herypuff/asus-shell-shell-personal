-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
    hl.exec_cmd(qsShell)
    hl.exec_cmd("/home/hery/.config/asus/scripts/wallpaper/restore_wallpaper.sh")
end)
