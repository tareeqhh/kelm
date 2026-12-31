-- Fast damped motion (100-180ms, zero overshoot / y <= 1.0).
-- border and borderangle are disabled to eliminate idle GPU redraw loops.
-- Note: Hyprland 0.57.2 rejects style = "fade" on windowsOut; fadeOut handles the 100ms fade.

hl.curve("kelmOut",  { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
hl.curve("kelmExit", { type = "bezier", points = { { 0.40, 0.0 }, { 1.0,  1.0 } } })

hl.animation({ leaf = "global",      enabled = true,  speed = 1.5, bezier = "kelmOut" })
hl.animation({ leaf = "border",      enabled = false })
hl.animation({ leaf = "borderangle", enabled = false })
hl.animation({ leaf = "windows",     enabled = true,  speed = 1.5, bezier = "kelmOut" })
hl.animation({ leaf = "windowsIn",   enabled = true,  speed = 1.5, bezier = "kelmOut",  style = "popin 96%" })
hl.animation({ leaf = "windowsOut",  enabled = true,  speed = 1.0, bezier = "kelmExit", style = "popin 98%" })
hl.animation({ leaf = "windowsMove", enabled = true,  speed = 1.5, bezier = "kelmOut" })
hl.animation({ leaf = "workspaces",  enabled = true,  speed = 1.8, bezier = "kelmOut",  style = "slidefade 10%" })
hl.animation({ leaf = "layers",      enabled = true,  speed = 1.4, bezier = "kelmOut" })
hl.animation({ leaf = "layersIn",    enabled = true,  speed = 1.4, bezier = "kelmOut",  style = "fade" })
hl.animation({ leaf = "layersOut",   enabled = true,  speed = 1.0, bezier = "kelmExit", style = "fade" })
hl.animation({ leaf = "fade",        enabled = true,  speed = 1.2, bezier = "kelmOut" })
hl.animation({ leaf = "fadeIn",      enabled = true,  speed = 1.2, bezier = "kelmOut" })
hl.animation({ leaf = "fadeOut",     enabled = true,  speed = 1.0, bezier = "kelmExit" })
