-- Window rules + all 6 locked layer blur namespaces (zero catch-all rule).

hl.window_rule({
    name           = "kelm-suppress-maximize",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name     = "kelm-fix-xwayland-drags",
    match    = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name   = "kelm-polkit-float",
    match  = { class = ".*(polkit|hyprpolkitagent).*" },
    float  = true,
    center = true,
})

hl.window_rule({
    name   = "kelm-portal-picker-float",
    match  = { class = "^xdg-desktop-portal-gtk$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name   = "kelm-thunar-progress-float",
    match  = { class = "^[Tt]hunar$", title = "File Operation Progress.*" },
    float  = true,
    center = true,
})

-- 1. kelm:bar (blurred, xray = true, toggleable by BlurController)
local bar_blur = hl.layer_rule({
    name         = "kelm-layer-bar",
    match        = { namespace = "^kelm:bar$" },
    blur         = true,
    ignore_alpha = 0.05,
    xray         = true,
})

-- 2. kelm:popup (blurred, xray = true, toggleable by BlurController)
local popup_blur = hl.layer_rule({
    name         = "kelm-layer-popup",
    match        = { namespace = "^kelm:popup$" },
    blur         = true,
    ignore_alpha = 0.05,
    xray         = true,
})

-- 3. kelm:notif (explicitly unblurred)
hl.layer_rule({
    name  = "kelm-layer-notif",
    match = { namespace = "^kelm:notif$" },
    blur  = false,
})

-- 4. kelm:osd (explicitly unblurred)
hl.layer_rule({
    name  = "kelm-layer-osd",
    match = { namespace = "^kelm:osd$" },
    blur  = false,
})

-- 5. kelm:lock (always blurred ON; intentionally excluded from toggle handles)
hl.layer_rule({
    name         = "kelm-layer-lock",
    match        = { namespace = "^kelm:lock$" },
    blur         = true,
    ignore_alpha = 0.0,
    xray         = false,
})

-- 6. kelm:wallpaper (superseded by skwd-walld; hygiene rule keeps it unblurred)
hl.layer_rule({
    name  = "kelm-layer-wallpaper",
    match = { namespace = "^kelm:wallpaper$" },
    blur  = false,
})

-- Exported handles for Chat 4 BlurController two-phase handshake.
_G.kelm_blur_enabled = true
_G.kelm_layer_rules = {
    bar   = bar_blur,
    popup = popup_blur,
}

_G.kelm_set_session_blur = function(enabled)
    local flag = enabled and true or false
    _G.kelm_blur_enabled = flag
    for _, rule in pairs(_G.kelm_layer_rules) do
        rule:set_enabled(flag)
    end
end
