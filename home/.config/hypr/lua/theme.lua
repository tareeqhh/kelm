-- kelm Redesign v2 obsidian fallback (default: anime) + generated theme.lua boundary.
-- Runtime theme/accent swaps never run hyprctl reload; kelm-theme updates borders live via:
--   hyprctl eval 'hl.config({ general = { col = { active_border = "rgb(...)", inactive_border = "rgb(...)" } } })'

local state_home = os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state")
local generated_path = state_home .. "/kelm/generated/theme.lua"

local palette = {
    surface_void    = "rgb(0A0B0E)",
    surface_base    = "rgb(0A0B0E)",
    surface_card    = "rgb(131418)",
    surface_popup   = "rgb(1A1C22)",
    surface_hover   = "rgb(1C2230)",
    border_subtle   = "rgb(232838)",
    border_default  = "rgb(343D54)",
    border_strong   = "rgb(5C6275)",
    accent_primary  = "rgb(89B4FA)", -- default anime periwinkle/sky-blue
    accent_muted    = "rgb(1F293D)",
    accent_on       = "rgb(0A0B0E)",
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
