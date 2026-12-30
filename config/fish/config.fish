# ~/.config/fish/config.fish

set -gx EDITOR nvim
fish_add_path -g "$HOME/.local/bin" "$HOME/.cargo/bin"

if type -q mise
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end
end

if not status is-interactive
    # Non-interactive machine-local overrides (PATH, env vars, etc.)
    if test -f "$HOME/.config/fish/local.fish"
        source "$HOME/.config/fish/local.fish"
    end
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
    # 去掉 Starship 每次重绘自带的顶部空行（防止首行留白，以及缩窗 SIGWINCH 时提示符不断下移）
    # 改为仅在真正执行完命令后输出 1 行呼吸空行
    functions -c fish_prompt __starship_fish_prompt
    function fish_prompt
        set -l out (__starship_fish_prompt | string collect -N)
        printf '%s' (string replace -r '^((?:\x1b\[[0-9;?]*[A-Za-z])*)\r?\n' '$1' -- "$out" | string collect -N)
    end
    function __starship_postexec_newline --on-event fish_postexec
        echo
    end
end
if type -q direnv
    direnv hook fish | source
end

fish_vi_key_bindings

# Interactive machine-local overrides (sourced last so local aliases, prompt, keybindings & PATH win)
if test -f "$HOME/.config/fish/local.fish"
    source "$HOME/.config/fish/local.fish"
end
