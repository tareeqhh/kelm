# kelm Fish shell configuration

set -g fish_greeting ""

fish_add_path -g "$HOME/.local/bin"

set -l kelm_state (set -q XDG_STATE_HOME; and echo "$XDG_STATE_HOME/kelm"; or echo "$HOME/.local/state/kelm")

if test -r "$kelm_state/generated/starship.toml"
    set -gx STARSHIP_CONFIG "$kelm_state/generated/starship.toml"
else if test -r "$HOME/.config/starship.toml"
    set -gx STARSHIP_CONFIG "$HOME/.config/starship.toml"
end

if status is-interactive
    if type -q starship
        starship init fish | source
    end
end

function fastfetch --wraps=fastfetch --description "Run fastfetch with active kelm theme config"
    set -l st (set -q XDG_STATE_HOME; and echo "$XDG_STATE_HOME/kelm"; or echo "$HOME/.local/state/kelm")
    if test (count $argv) -eq 0 -a -r "$st/generated/fastfetch.jsonc"
        command fastfetch --config "$st/generated/fastfetch.jsonc"
    else
        command fastfetch $argv
    end
end
