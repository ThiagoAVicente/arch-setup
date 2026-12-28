hl.window_rule({
    name    = "xwayland-current-monitor",
    match   = { xwayland = true },
    monitor = "current",
})

hl.window_rule({
    name   = "float-apps",
    match  = { class = "^([Ss]potify|org.gnome.Nautilus|R.float|protonvpn-app|xdg-desktop-portal-gtk|org.pulseaudio.pavucontrol|blueman-manager)$" },
    float  = true,
    center = true,
    size   = "800 500",
})

hl.window_rule({
    name      = "games",
    match     = { class = "^steam_app_" },
    monitor   = "current",
    immediate = true,
})

hl.window_rule({
    name    = "no-opacity-firefox",
    match   = { class = "^(firefox)$" },
    opacity = "1 override 1 override",
})

-- Fullscreen video in apps that don't send an idle inhibitor themselves
-- still counts as activity (hypridle honors this)
hl.window_rule({
    name         = "idle-inhibit-fullscreen",
    match        = { class = ".*" },
    idle_inhibit = "fullscreen",
})
