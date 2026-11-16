#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# Start fish for interactive Bash sessions while leaving scripts alone.
# To open Bash directly, run: FISH_DISABLE_AUTO_START=1 bash
if command -v fish >/dev/null 2>&1 && [[ -z ${FISH_DISABLE_AUTO_START:-} ]] && [[ -z ${BASH_EXECUTION_STRING:-} ]]; then
  if shopt -q login_shell; then
    exec fish --login
  else
    exec fish
  fi
fi

export PATH="$PATH:$HOME/.local/bin"
