-- kelm Hyprland 0.57+ modular Lua entry point
-- Spec precedence: pass-4 > pass-3 > pass-2 > pass-1

local config_dir = (os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")) .. "/hypr"
local pattern = config_dir .. "/?.lua"
if not package.path:find(pattern, 1, true) then
    package.path = pattern .. ";" .. package.path
end

-- XCursor-only parity fallback when started outside UWSM.
-- HYPRCURSOR_THEME is intentionally left unset across all kelm sessions.
if not os.getenv("XCURSOR_THEME") then
    hl.env("XCURSOR_THEME", "Lumen")
end
if not os.getenv("XCURSOR_SIZE") then
    hl.env("XCURSOR_SIZE", "24")
end

require("lua.theme")
require("lua.settings")
require("lua.animations")
require("lua.rules")
require("lua.binds")
require("lua.autostart")
require("lua.host")
