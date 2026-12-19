#!/usr/bin/env zsh
# vim: set et ft=zsh sw=2 sts=2 ts=2 tw=100:

setopt auto_cd extended_glob glob_dots interactive_comments prompt_subst

SAVEHIST=200000
HISTSIZE=$SAVEHIST
# macOS /etc/zshrc sets HISTFILE first in non-login shells. A default-only assignment splits history.
# Outside the checkout, so `git clean -fdx` cannot delete it.
HISTFILE=${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history
[[ -d ${HISTFILE:h} ]] || command mkdir -p ${HISTFILE:h}
# one-time move from the old path
[[ -e $HISTFILE || ! -f $ZDOTDIR/zsh_history ]] || command mv $ZDOTDIR/zsh_history $HISTFILE
setopt {'extended','share'}_history
setopt HIST_{'EXPIRE_DUPS_FIRST','FIND_NO_DUPS','IGNORE_ALL_DUPS','VERIFY'}

# brew env, path/fpath and autoloads live in .zprofile, which only login shells
# read; pull it in here so non-login shells get them before rc.d runs compinit
[[ -o login ]] || source ${ZDOTDIR}/.zprofile

# named directories for `cd ~name` and the short commands in rc.d/01-alias.zsh
(){
  local -A dirs=(
    bin $HOME/.local/bin cache ${XDG_CACHE_HOME:-$HOME/.cache} code $HOME/code
    config ${XDG_CONFIG_HOME:-$HOME/.config} dl $HOME/Downloads dotfiles $DOTFILES
    hammerspoon $HOME/.hammerspoon nvim ${XDG_CONFIG_HOME:-$HOME/.config}/nvim
    share ${XDG_DATA_HOME:-$HOME/.local/share} state ${XDG_STATE_HOME:-$HOME/.local/state}
    zsh $ZDOTDIR
  )
  local k v
  for k v in ${(kv)dirs}; do
    builtin hash -d "${k}"="${v}"
  done
}

if (( ! $#NO_RC )); then
  for f in ${ZDOTDIR}/rc.d/<->-*zsh(N); do
    source "$f"
  done
  unset f
fi

# one compinit after all plugins; cdreplay applies the compdefs zinit recorded
autoload -Uz compinit bashcompinit
[[ -d ${XDG_CACHE_HOME:-$HOME/.cache}/zsh ]] || command mkdir -p ${XDG_CACHE_HOME:-$HOME/.cache}/zsh
compinit -d ${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump
# zsh::rld reads the exit status of `zsh -ilc exit`. An if statement keeps it 0 without zinit.
if (( ${+functions[zinit]} )); then
  zinit cdreplay -q
fi
# bashcompinit
