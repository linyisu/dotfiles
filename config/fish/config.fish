# ~/.config/fish/config.fish

set -gx EDITOR nvim
fish_add_path -g "$HOME/.local/bin" "$HOME/.cargo/bin"

# Non-interactive & interactive machine-local overrides (PATH, env vars, etc.)
if test -f "$HOME/.config/fish/local.fish"
    source "$HOME/.config/fish/local.fish"
end

if not status is-interactive
    return
end

set -g fish_greeting

# Ported from ~/.bashrc.
if type -q vivid
    set -gx LS_COLORS (vivid generate tokyonight-night)
end

if type -q lsd
    alias ls='lsd'
    alias ll='lsd -l'
    alias la='lsd -la'
    alias lt='lsd --tree --depth 2'
else
    alias ls='ls --color=auto'
end
alias grep='grep --color=auto'

# Tool integrations.
if type -q zoxide
    zoxide init fish | source
end
if type -q starship
    starship init fish | source
    # 去掉首次提示符前的顶部多余空行（避免内置终端第 1 行留白，后续命令间仍保留空行）
    functions -c fish_prompt __starship_fish_prompt
    set -g __starship_first_prompt 1
    function fish_prompt
        if set -q __starship_first_prompt
            set -e __starship_first_prompt
            set -l out (__starship_fish_prompt | string collect -N)
            printf '%s' (string replace -r '^((?:\x1b\[[0-9;?]*[A-Za-z])*)\r?\n' '$1' -- "$out" | string collect -N)
        else
            __starship_fish_prompt
        end
    end
end
if type -q direnv
    direnv hook fish | source
end

fish_vi_key_bindings
