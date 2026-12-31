-- kelm pure neutral obsidian fallback + Chat 2 generated theme boundary.
-- Runtime accent swaps never run a full compositor config reload; Chat 2 updates borders via:
--   hyprctl eval 'hl.config({ general = { col = { active_border = "rgb(...)", inactive_border = "rgb(...)" } } })'

local state_home = os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state")
local generated_path = state_home .. "/kelm/generated/theme.lua"

local palette = {
    surface_void    = "rgb(0C0C0C)",
    surface_base    = "rgb(141414)",
    surface_card    = "rgb(1C1C1C)",
    surface_popup   = "rgb(242424)",
    surface_hover   = "rgb(2C2C2C)",
    border_subtle   = "rgb(303030)",
    border_default  = "rgb(404040)",
    border_strong   = "rgb(707070)",
    accent_primary  = "rgb(D4D4D8)", -- default silver
    accent_muted    = "rgb(2E2E32)",
    accent_on       = "rgb(0C0C0C)",
    semantic_ok     = "rgb(4CCCA4)",
    semantic_warn   = "rgb(E8AC4C)",
    semantic_danger = "rgb(F07070)",
    semantic_info   = "rgb(6CB4EC)",
}

local ok, override = pcall(dofile, generated_path)
if ok and type(override) == "table" then
    for k, v in pairs(override) do
        if type(v) == "string" and v ~= "" then
            palette[k] = v
        end
    end
end

hl.config({
    general = {
        col = {
            active_border   = palette.accent_primary,
            inactive_border = palette.border_default,
        },
    },
    group = {
        col = {
            border_active          = palette.accent_primary,
            border_inactive        = palette.border_default,
            border_locked_active   = palette.border_strong,
            border_locked_inactive = palette.border_subtle,
        },
    },
    misc = {
        background_color = palette.surface_void,
    },
})

return palette
