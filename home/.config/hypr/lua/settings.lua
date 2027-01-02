-- Universal Hyprland 0.57.2 settings shared across Host A and Host B.
-- Host-adaptive blur overrides (passes/size) are applied afterward in lua/host.lua.

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

hl.config({
    general = {
        gaps_in          = 4,
        gaps_out         = 6,
        border_size      = 1,
        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        -- 1-line revert to 0 if rejected live
        rounding         = 6,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        dim_around       = 0.0,

        shadow = {
            enabled = false,
        },

        -- Frosted translucent blur (host-adaptive passes/size overridden in lua/host.lua).
        -- In-session shell blur toggles operate strictly on named layer_rule handles in lua/rules.lua.
        blur = {
            enabled           = true,
            size              = 5,
            passes            = 2,
            noise             = 0.0,
            vibrancy          = 0.0,
            new_optimizations = true,
            xray              = true,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        -- dwindle.pseudotile was removed in Hyprland 0.57.2
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo      = true,
        disable_splash_rendering   = true,
        force_default_wallpaper    = 0,
        allow_session_lock_restore = true,
        session_lock_blur          = false,
        mouse_move_enables_dpms    = true,
        key_press_enables_dpms     = true,
        disable_autoreload         = false,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    debug = {
        -- Confirmed path in Hyprland 0.57.2 (misc.vfr does not exist)
        vfr = true,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,

        touchpad = {
            natural_scroll = false,
            tap_to_click   = true,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})
