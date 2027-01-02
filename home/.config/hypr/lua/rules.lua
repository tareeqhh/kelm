-- Window rules + Redesign v2 layer rules across all 6 Quickshell namespaces.
-- Separate permanent no_anim rules ensure BlurController toggling blur OFF never
-- re-enables Hyprland layer animations on kelm:bar or kelm:popup.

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

-- Permanent no_anim + dim_around=false guards on all 6 Quickshell namespaces
hl.layer_rule({
    name       = "kelm-layer-bar-noanim",
    match      = { namespace = "^kelm:bar$" },
    no_anim    = true,
    dim_around = false,
})

hl.layer_rule({
    name       = "kelm-layer-popup-noanim",
    match      = { namespace = "^kelm:popup$" },
    no_anim    = true,
    dim_around = false,
})

-- 1. kelm:bar (frosted glass, xray = true, toggleable by BlurController)
local bar_blur = hl.layer_rule({
    name         = "kelm-layer-bar-blur",
    match        = { namespace = "^kelm:bar$" },
    blur         = true,
    ignore_alpha = 0.05,
    xray         = true,
})

-- 2. kelm:popup (frosted glass, xray = true, toggleable by BlurController)
local popup_blur = hl.layer_rule({
    name         = "kelm-layer-popup-blur",
    match        = { namespace = "^kelm:popup$" },
    blur         = true,
    ignore_alpha = 0.05,
    xray         = true,
})

-- 3. kelm:notif (unblurred + no_anim)
hl.layer_rule({
    name       = "kelm-layer-notif",
    match      = { namespace = "^kelm:notif$" },
    blur       = false,
    no_anim    = true,
    dim_around = false,
})

-- 4. kelm:osd (unblurred + no_anim)
hl.layer_rule({
    name       = "kelm-layer-osd",
    match      = { namespace = "^kelm:osd$" },
    blur       = false,
    no_anim    = true,
    dim_around = false,
})

-- 5. kelm:lock (dimmed lockscreen: never blurred + no_anim; excluded from BlurController)
hl.layer_rule({
    name       = "kelm-layer-lock",
    match      = { namespace = "^kelm:lock$" },
    blur       = false,
    no_anim    = true,
    dim_around = false,
})

-- 6. kelm:polkit (1:1 pill/notch polkit: never blurred + no_anim; excluded from BlurController)
hl.layer_rule({
    name       = "kelm-layer-polkit",
    match      = { namespace = "^kelm:polkit$" },
    blur       = false,
    no_anim    = true,
    dim_around = false,
})

-- Exported handles for BlurController two-phase handshake (bar + popup only).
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
