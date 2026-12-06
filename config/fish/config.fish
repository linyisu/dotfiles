# ~/.config/fish/config.fish

set -gx EDITOR nvim
fish_add_path -g "$HOME/.local/bin" "$HOME/.cargo/bin"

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
end
if type -q direnv
    direnv hook fish | source
end

fish_vi_key_bindings
