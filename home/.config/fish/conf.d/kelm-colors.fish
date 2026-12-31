# kelm Fish syntax colors (sources generated accent file; fallback to obsidian silver)
set -l _kelm_state (set -q XDG_STATE_HOME; and echo "$XDG_STATE_HOME/kelm"; or echo "$HOME/.local/state/kelm")
if test -r "$_kelm_state/generated/kelm-colors.fish"
    source "$_kelm_state/generated/kelm-colors.fish"
else
    set -g fish_color_normal ECECEC
    set -g fish_color_command D4D4D8
    set -g fish_color_keyword D4D4D8
    set -g fish_color_quote 4CCCA4
    set -g fish_color_redirection 6CB4EC
    set -g fish_color_end A0A0A0
    set -g fish_color_error F07070
    set -g fish_color_param C4C4C4
    set -g fish_color_valid_path --underline
    set -g fish_color_option C4C4C4
    set -g fish_color_comment 6C6C6C
    set -g fish_color_selection --background=2E2E32
    set -g fish_color_operator D4D4D8
    set -g fish_color_escape E8AC4C
    set -g fish_color_autosuggestion 6C6C6C
    set -g fish_color_cancel F07070
    set -g fish_color_search_match --background=2C2C2C
    set -g fish_pager_color_progress A0A0A0
    set -g fish_pager_color_prefix D4D4D8 --bold
    set -g fish_pager_color_completion ECECEC
    set -g fish_pager_color_description A0A0A0
    set -g fish_pager_color_selected_background --background=2C2C2C
end
