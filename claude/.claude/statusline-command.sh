#!/usr/bin/env bash
# Status line converted from PROMPT in ~/.config/zsh/rc.d/07-prompt.zsh.
input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')

# Match zsh %2~: home becomes ~, then keep the last two path parts.
short="${cwd/#$HOME/~}"
IFS='/' read -ra parts <<< "$short"
n=${#parts[@]}
if [ "$n" -gt 2 ]; then
  short="${parts[n - 2]}/${parts[n - 1]}"
fi

out=""
if [ -n "$SSH_CONNECTION$SSH_CLIENT$SSH_TTY" ]; then
  out+=$(printf '\033[33m%s@%s\033[0m ' "$(whoami)" "$(hostname -s)")
fi
out+=$(printf '\033[1;36m%s\033[0m' "$short")

g() { git -C "$cwd" --no-optional-locks "$@" 2> /dev/null; }
if g rev-parse --is-inside-work-tree > /dev/null; then
  gd=$(g rev-parse --absolute-git-dir)
  ra="$gd/rebase-apply" rm="$gd/rebase-merge"

  # Branch and action names follow zsh VCS_INFO_get_data_git.
  if [ -d "$ra" ]; then
    branch=$(g symbolic-ref HEAD)
    [ -z "$branch" ] && [ -r "$ra/head-name" ] && branch=$(< "$ra/head-name")
    { [ -z "$branch" ] || [ "$branch" = "detached HEAD" ]; } && [ -r "$ra/onto" ] && branch=$(< "$ra/onto")
  elif [ -f "$gd/MERGE_HEAD" ]; then
    branch=$(g symbolic-ref HEAD || cat "$gd/ORIG_HEAD")
  elif [ -d "$rm" ]; then
    branch=$(< "$rm/head-name")
    [ "$branch" = "detached HEAD" ] && branch=$(< "$rm/orig-head")
  else
    branch=$(g symbolic-ref HEAD || g rev-parse --short HEAD)
  fi
  branch="${branch#refs/*/}"

  action=""
  if [ -d "$ra" ]; then
    if [ -f "$ra/rebasing" ]; then
      action=rebase
    elif [ -f "$ra/applying" ]; then
      action=am
    else action=am/rebase; fi
  elif [ -f "$rm/interactive" ]; then
    action=rebase-i
  elif [ -d "$rm" ]; then
    action=rebase-m
  elif [ -f "$gd/MERGE_HEAD" ]; then
    action=merge
  elif [ -f "$gd/BISECT_LOG" ]; then
    action=bisect
  elif [ -f "$gd/CHERRY_PICK_HEAD" ]; then
    [ -d "$gd/sequencer" ] && action=cherry-seq || action=cherry
  elif [ -d "$gd/sequencer" ]; then
    action=cherry-or-revert
  fi

  marks=""
  g diff --quiet || marks+=$'\033[31m*\033[0m'
  g diff --cached --quiet || marks+=$'\033[32m+\033[0m'
  out+=" [$branch${action:+|$action}$marks]"
fi

printf '%s' "$out"
