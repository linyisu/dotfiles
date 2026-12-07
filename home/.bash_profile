#
# ~/.bash_profile
#

export PATH="$PATH:$HOME/.local/bin"

# bun (only when installed on this machine)
if [[ -d "$HOME/.bun/bin" ]]; then
  export BUN_INSTALL="$HOME/.bun"
  export PATH="$BUN_INSTALL/bin:$PATH"
fi

# Machine-local login profile overrides
[[ -f "$HOME/.bash_profile.local" ]] && . "$HOME/.bash_profile.local"

[[ -f ~/.bashrc ]] && . ~/.bashrc
