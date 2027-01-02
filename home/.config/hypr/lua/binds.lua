-- kelm keybinds: apps strictly via uwsm-app --, logout strictly via uwsm stop.
-- No HJKL resize, no scratchpad.

local mainMod = "SUPER"

-- Core applications
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd("uwsm-app -- kitty"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("uwsm-app -- thunar"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("uwsm-app -- firefox"))

-- Chat 5 Launcher + direct-mode IPC keybinds (no double-press glitches)
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call launcher toggle >/dev/null 2>&1 || true'"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call launcher clip >/dev/null 2>&1 || true'"))
hl.bind(mainMod .. " + CTRL + SHIFT + B", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call launcher bar >/dev/null 2>&1 || true'"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call launcher toggleMode walls >/dev/null 2>&1 || true'"))

-- Future Chat 7 shell IPC hook
hl.bind("XF86PowerOff", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call power toggle >/dev/null 2>&1 || true'"), { locked = true })

-- Session logout via UWSM (never direct compositor exit)
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("uwsm stop"))

-- Window actions
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.kill())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = 0 }))

-- Move focus (Arrows + HJKL)
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + H",     hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + J",     hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + K",     hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + L",     hl.dsp.focus({ direction = "right" }))

-- Resize active window (Shift + Arrows only; no HJKL resize)
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.resize({ exact = false, x = -40, y = 0 }),   { repeating = true })
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.resize({ exact = false, x = 40,  y = 0 }),   { repeating = true })
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.resize({ exact = false, x = 0,   y = -40 }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.resize({ exact = false, x = 0,   y = 40 }),  { repeating = true })

-- Mouse drag / resize
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces 1..9 (no scratchpad)
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Chat 4 Shell IPC toggles (Control Center, BlurController two-phase handshake, GameMode)
hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call controlCenter toggle >/dev/null 2>&1 || true'"))
hl.bind(mainMod .. " + ALT + G", hl.dsp.exec_cmd("sh -c 'command -v qs >/dev/null 2>&1 && qs -c kelm ipc call gamemode toggle >/dev/null 2>&1 || true'"))
hl.bind(mainMod .. " + ALT + B", function()
    local rc = os.execute("qs -c kelm ipc call blur toggle >/dev/null 2>&1")
    if not rc and type(_G.kelm_set_session_blur) == "function" then
        _G.kelm_set_session_blur(not _G.kelm_blur_enabled)
    end
end)

-- Screenshots (plain exec_cmd, grim/slurp -> file + wl-copy)
hl.bind("Print", hl.dsp.exec_cmd(
    [[sh -c 'command -v grim >/dev/null 2>&1 && command -v wl-copy >/dev/null 2>&1 || exit 0; dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"; mkdir -p "$dir"; out="$dir/$(date +%Y%m%d-%H%M%S).png"; grim "$out" && wl-copy < "$out"']]
))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(
    [[sh -c 'command -v grim >/dev/null 2>&1 && command -v slurp >/dev/null 2>&1 && command -v wl-copy >/dev/null 2>&1 || exit 0; dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"; mkdir -p "$dir"; geom="$(slurp)" || exit 0; [ -n "$geom" ] || exit 0; out="$dir/$(date +%Y%m%d-%H%M%S).png"; grim -g "$geom" "$out" && wl-copy < "$out"']]
))

-- Global Ctrl+Shift+C / Ctrl+Shift+V (native pass-through in terminals; Ctrl+C/V in GUI apps)
local function is_terminal_window()
    local win = hl.get_active_window()
    if not win then
        return false
    end
    local cls = tostring(win.class or ""):lower()
    return cls == "kitty" or cls == "alacritty" or cls == "foot" or cls == "org.wezfurlong.wezterm"
end

hl.bind("CTRL + SHIFT + C", function()
    if is_terminal_window() then
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "C" }))
    else
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL", key = "C" }))
    end
end)

hl.bind("CTRL + SHIFT + V", function()
    if is_terminal_window() then
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "V" }))
    else
        hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL", key = "V" }))
    end
end)

-- Audio / Brightness (1.2 cap matches Pass 3 OSD spec)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1.2 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("sh -c 'qs -c kelm ipc call brightness step 5 >/dev/null 2>&1 || (command -v brightnessctl >/dev/null 2>&1 && brightnessctl -e4 -n2 set 5%+) || true'"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c 'qs -c kelm ipc call brightness step -5 >/dev/null 2>&1 || (command -v brightnessctl >/dev/null 2>&1 && brightnessctl -e4 -n2 set 5%-) || true'"), { locked = true, repeating = true })

-- Docked lid switch (coordinated with logind HandleLidSwitchDocked=ignore)
hl.bind("switch:on:Lid Switch", function()
    if #hl.get_monitors() > 1 then
        hl.monitor({ output = "eDP-1", disabled = true })
    end
end, { locked = true })

hl.bind("switch:off:Lid Switch", function()
    hl.monitor({ output = "eDP-1", disabled = false, mode = "preferred", position = "auto", scale = 1 })
end, { locked = true })
