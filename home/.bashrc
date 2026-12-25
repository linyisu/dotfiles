#
# ~/.bashrc
#

export PATH="$PATH:$HOME/.local/bin"

# Non-interactive shells: load local env/PATH overrides and stop here
if [[ $- != *i* ]]; then
  [[ -f "$HOME/.bashrc.local" ]] && . "$HOME/.bashrc.local"
  return
fi

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# Load machine-local Bash settings last (so local aliases, PS1, PATH, conda/nvm,
# and FISH_DISABLE_AUTO_START win) before switching interactive sessions to fish.
[[ -f "$HOME/.bashrc.local" ]] && . "$HOME/.bashrc.local"

# Start fish for interactive Bash sessions while leaving scripts alone.
# To open Bash directly, run: FISH_DISABLE_AUTO_START=1 bash
if command -v fish >/dev/null 2>&1 && [[ -z ${FISH_DISABLE_AUTO_START:-} ]] && [[ -z ${BASH_EXECUTION_STRING:-} ]]; then
  if shopt -q login_shell; then
    exec fish --login
  else
    exec fish
  fi
fi
