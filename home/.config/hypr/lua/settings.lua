-- Universal Hyprland 0.57+ settings shared across Host A and Host B.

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
        rounding         = 0,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled = false,
        },

        -- Global blur stays permanently ON so `kelm:lock` blur never drops.
        -- In-session blur toggles operate strictly on named layer_rule handles.
        blur = {
            enabled           = true,
            size              = 4,
            passes            = 1,
            noise             = 0.0,
            vibrancy          = 0.0,
            new_optimizations = true,
            xray              = false,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        -- Note: dwindle.pseudotile was removed in Hyprland 0.57.2.
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo      = true,
        disable_splash_rendering   = true,
        force_default_wallpaper    = 0,
        allow_session_lock_restore = true,
        session_lock_blur          = true,
        mouse_move_enables_dpms    = true,
        key_press_enables_dpms     = true,
        disable_autoreload         = false,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    debug = {
        -- Confirmed path in Hyprland 0.57.2 (misc.vfr does not exist).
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
