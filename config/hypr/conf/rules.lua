--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move = "20 monitor_h-120",
    float = true,
})

-- Juegos (Steam/Proton): fullscreen automático.
-- Si quieres forzar un workspace (ej. 5), descomenta "workspace".
hl.window_rule({
    name = "steam-games-fullscreen",
    match = { class = "^(steam_app_.*)$" },
    fullscreen = true,
    -- workspace = "5 silent",
})
