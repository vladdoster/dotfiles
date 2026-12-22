# == CFG =====
cask_args appdir: "/Applications"
# == CLI =====
brew "autoconf"
brew "automake"
brew "awk"
brew "bat"
brew "binutils"
brew "bison"
brew "brotli"
brew "cmake"
brew "coreutils"
brew "cpanminus"
brew "dockutil" if OS.mac?
brew "eza"
brew "fzf", link: true
brew "gcc"
brew "gdbm"
brew "gettext"
brew "git", link: true
brew "gh", link: true
brew "glibc" if OS.linux?
brew "gnu-indent"
brew "gnu-sed"
brew "gnu-tar"
brew "gnu-which"
brew "gnupg" if OS.mac?
brew "go"
brew "grep"
brew "gzip"
brew "imagemagick"
brew "jq"
brew "lua"
brew "luarocks"
brew "m4"
brew "make"
brew "neovim", link: true
# brew bundle runs npm with only $HOMEBREW_PREFIX/opt/node/bin added to its stripped PATH, so
# the npm entries need the node formula. Keep it unlinked: node@24 provides `node` on PATH.
brew "node", link: false
# :overwrite links the keg-only node@24 with --force --overwrite; bundle ignores :force.
brew "node@24", link: :overwrite
# Reattaches to the GUI session so pam_tid.so can prompt for Touch ID inside tmux
brew "pam-reattach" if OS.mac?
brew "python3", link: true
brew "ripgrep-all"
brew "stow", link: true
brew "texinfo"
brew "tmux", link: true
brew "tree-sitter-cli", link: true
brew "unzip"
brew "uv"
brew "watch"
brew "wget"
brew "yazi"
brew "zsh", link: true
# == GUI ===== (Homebrew Cask is macOS-only)
if OS.mac?
  cask "claude-code"
  cask "docker-desktop"
  cask "font-blex-mono-nerd-font"
  cask "font-server-mono"
  cask "qlmarkdown"
  cask "safari-technology-preview", greedy: true
  cask "wezterm@nightly"
end
# == MISC =====
go "github.com/noperator/sol/cmd/sol"
go "mvdan.cc/sh/v3/cmd/shfmt"
uv "mdformat", with: ["mdformat-gfm"]
