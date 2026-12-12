#!/usr/bin/env zsh
# vim: set et ft=zsh sw=2 sts=2 ts=2 tw=100:
# alias %= \$=
autoload -Uz zmv
# watch runs the command on a pipe. FORCE_COLOR keeps the color of Rich and Node tools.
alias W='FORCE_COLOR=1 command watch --color --'
alias -s gz='gzip -l'
# no js: a suffix alias also catches executable scripts, which would page instead of run
alias -s {css,gradle,html,json,md,patch,properties,txt,xml,yml}=${PAGER:-less}
alias -s {log,out}='tail -F'
alias S='sort --unique'
alias zcp='zmv -Cv'
alias zln='zmv -Lv'
alias zmv='zmv -Mv'

_goto() {
  [[ -e $1 ]] || { log::error "${1} not found"; return 1 }
  builtin cd "$1" && { command eza --all --long 2> /dev/null || command ls -lGo }
}

if [[ ! -d "$HOME/code" ]]; then
  command mkdir -p "$HOME/code"
fi

if [[ $OSTYPE == darwin* ]] && (( $+commands[greadlink] )); then
  alias readlink="greadlink"
fi
alias copy='clipcopy'

# alias bashly_edge='docker run --rm -it --user $(id -u):$(id -g) --volume "$PWD:/app" dannyben/bashly:edge'
alias tailf="less +F -R"
# alias l='ls -a'
# alias la='ls -a'
# alias ll='ls -al'

typeset -A edit_targets=(ealiases 'zsh/rc.d/[0-9]*-alias.zsh' gignore 'git/ignore' gcfg 'git/config' nvplg "nvim/lua/plugins.lua" rcenv 'zsh/rc.d/[0-9]*-env.zsh' wezrc 'wezterm/wezterm.lua' tmuxrc 'tmux/tmux.conf' yabairc 'yabai/yabairc' zic 'zsh/rc.d/[0-9]*-zinit.zsh' zrc 'zsh/.zshrc')
for k v in ${(kv)edit_targets[@]}; do
  builtin alias $k="edit::file ${XDG_CONFIG_HOME:-${HOME}/.config}/${v}" || true
done

# lives at the repo root, not under $XDG_CONFIG_HOME, so it skips the loop above
alias brewrc='edit::file $DOTFILES/Brewfile'
alias zinstall='edit::file $ZINIT[BIN_DIR]/zinit-install.zsh'

for k v in hscfg '.hammerspoon/init.lua' sshrc '.ssh/config' zec '.zshenv' zpc '.zprofile'; do
  builtin alias -- $k="edit::file ${HOME}/${v}" || true
done

alias zireset='builtin cd ${HOME}; unset _comp{_{assocs,dumpfile,options,setup},{auto,}s}; zrld'

typeset -A goto_targets=(bin '~/.local/bin' dl '~/Downloads' hsd '~/.hammerspoon' xch '~/.config' xdh '~/.local/share' zcf '$ZDOTDIR/rc.d')
for k v in ${(kv)goto_targets[@]}; do
  builtin alias -- "$k"="_goto $v" || true
done
unset edit_targets goto_targets k v

# for k v in g '\git' gd '\git diff' gs '\git status' gsu '\git submodule update --merge --remote'; do
#     builtin alias -- $k="$v" || true
# done

# claude
alias cccfg='edit::file ~/.claude/settings.json'
alias skills='_goto ~/.claude/skills/'

# wezterm
alias wts='wezterm::send-pane'
alias wtb='wezterm::bring-pane'

alias auld='builtin autoload'

alias zc='zinit compile'
alias zht='hyperfine --warmup 100 --runs 10000 "/bin/ls"'
alias zmld="builtin zmodload"

alias gen-passwd='openssl rand -base64 24'

alias get-my-ip='curl ifconfig.co'
alias get-env='print -lio -- ${(f)"$(env)"}'

alias http-serve='python3 -m http.server'
alias get-localnet-hosts='sudo arp-scan --format="\${Name;-30}\${ip}" --localnet --ignoredups --plain --resolve | sort --human-numeric-sort'
alias get-open-ports='sudo lsof -i -n -P | grep TCP'
alias ping='ping -c 10'

alias fmtbtysh='python3 -m beautysh --indent-size=2 --force-function-style=paronly'
alias fmtlua='stylua -i'
alias fmtmd='mdformat --number --wrap 100'
alias fmtpy='python3 -m black'
alias fmtsh='shfmt -bn -ci -i 2 -ln=bash -s -sr -w'
