-- Redesign v2 Hyprland 0.57.2 native Lua spring & bezier motion.
-- All kelm:* Quickshell namespaces carry explicit no_anim = true layer rules in lua/rules.lua
-- so Hyprland never double-animates or flashes black boxes over QML morphs.

-- Native Hyprland 0.57.2 spring curves
hl.curve("kelmWinSpring", { type = "spring", mass = 1.0, stiffness = 75, damping = 15 })
hl.curve("kelmWsSpring",  { type = "spring", mass = 1.0, stiffness = 85, damping = 18 })

-- Supporting bezier curves
hl.curve("easeOutQuint",  { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
hl.curve("almostLinear",  { type = "bezier", points = { { 0.50, 0.5 }, { 0.75, 1.0 } } })
hl.curve("quick",         { type = "bezier", points = { { 0.15, 0.0 }, { 0.10, 1.0 } } })

hl.animation({ leaf = "global",        enabled = true,  speed = 4.5, bezier = "easeOutQuint" })

-- Border tint transition (borderangle stays disabled to avoid idle GPU redraw loops)
hl.animation({ leaf = "border",        enabled = true,  speed = 3.4, bezier = "quick" })
hl.animation({ leaf = "borderangle",   enabled = false })

-- Windows: native spring (mass 1.0, stiffness 75, damping 15), speed 4.5 ds
-- Note: Hyprland 0.57.2 rejects style = "fade" on windowsOut; popin + fadeOut handles exit cleanly.
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.5, spring = "kelmWinSpring" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.5, spring = "kelmWinSpring", style = "popin 92%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 4.5, spring = "kelmWinSpring", style = "popin 94%" })
hl.animation({ leaf = "windowsMove",   enabled = true,  speed = 4.5, spring = "kelmWinSpring" })

-- Workspaces: horizontal slide with critically-damped spring (1.0 / 85 / 18), speed 3.8 ds
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 3.8, spring = "kelmWsSpring",  style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 3.8, spring = "kelmWsSpring",  style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 3.8, spring = "kelmWsSpring",  style = "slide" })

-- Standard non-shell layers fade cleanly (kelm:* layers override with no_anim = true)
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.0, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 3.0, bezier = "easeOutQuint",  style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 2.0, bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 2.0, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.6, bezier = "almostLinear" })

hl.animation({ leaf = "fade",          enabled = true,  speed = 2.5, bezier = "quick" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 2.0, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.8, bezier = "almostLinear" })
