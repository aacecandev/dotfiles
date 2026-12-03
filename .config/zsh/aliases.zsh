#===============================================================
# Navigation
#===============================================================

alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."

#===============================================================
# Listing
#===============================================================

if command -v eza &>/dev/null; then
  EZA_OPTS="--group-directories-first --icons=always --git-ignore -F always -o --no-user --git --color-scale all --color-scale-mode fixed"
  alias ll="eza ${EZA_OPTS} -al -s type"
  alias lld="eza ${EZA_OPTS} -al -D"
  alias llt="eza ${EZA_OPTS} -alT -s type"
  alias ls="eza ${EZA_OPTS} -a -s type"
  alias la="eza --icons -lgha --group-directories-first"
else
  alias ll="ls -Gahop"
  alias lld="ls -lad"
  alias llt="tree --gitignore"
  alias ls="ls -GFa"
fi
alias l="ls"

#===============================================================
# kubernetes
#===============================================================

if command -v kubectl &>/dev/null; then
  if command -v kubecolor &>/dev/null; then
    alias k='kubecolor'
    alias kubectl='kubecolor'
  else
    alias k='kubectl'
  fi
fi
