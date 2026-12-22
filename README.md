# Dotfiles

[![Release](https://github.com/vladdoster/dotfiles/actions/workflows/release.yml/badge.svg)](https://github.com/vladdoster/dotfiles/actions/workflows/release.yml)
[![Release Version](https://img.shields.io/github/v/release/vladdoster/dotfiles)](https://github.com/vladdoster/dotfiles/releases/latest)
![GitHub commit activity](https://img.shields.io/github/commit-activity/m/vladdoster/dotfiles)

GNU Stow symlinks each top-level package directory into `$HOME`. For example, `zsh/.config/zsh` becomes `~/.config/zsh`.

The dotfiles support GNU/Linux and macOS on x86_64 and ARM64.

## Usage

> [!WARNING]
>
> The default install runs `brew bundle` with `--force-cleanup --zap`. That uninstalls every Homebrew formula and cask
> not listed in the `Brewfile`. Skip the `bundle` section with `--only clone,brew,stow` to keep them.

To install everything, run:

```zsh
/bin/zsh -c "$(curl -fsSL https://raw.githubusercontent.com/vladdoster/dotfiles/main/install.zsh)"
```

The script clones the repository to `~/.config/dotfiles`, installs Homebrew, syncs the `Brewfile`, and stows the
packages. To pass flags, add a placeholder script name after the command substitution, because `zsh -c` assigns the
first trailing argument to `$0`:

```zsh
/bin/zsh -c "$(curl -fsSL https://raw.githubusercontent.com/vladdoster/dotfiles/main/install.zsh)" install.zsh --only stow --dry-run
```

`--only` also accepts two opt-in sections: `shell` sets zsh as the login shell, and `extras` clones the Neovim and
Hammerspoon configurations. From a local clone, run `zsh install.zsh --help` to list every flag and section.

## Makefile targets

| Target            | Description                                                             |
| ----------------- | ----------------------------------------------------------------------- |
| brew-bundle       | Install programs defined in Brewfile                                    |
| brew-install      | Install Homebrew                                                        |
| brew-nuke         | DESTRUCTIVE: uninstall every brew/cask package declared in the Brewfile |
| brew-uninstall    | Uninstall Homebrew                                                      |
| build-neovim      | Build neovim from source                                                |
| build-stow        | Build stow from source                                                  |
| chsh              | Set shell to ZSH                                                        |
| clean-brew        | Clean homebrew caches and stale versions                                |
| clean-docker      | Clean docker resources                                                  |
| clean             | Clean homebrew and docker resources                                     |
| docker-build      | Build docker image                                                      |
| docker-load       | Load docker image from tarball                                          |
| docker-save       | Create tarball of docker image                                          |
| docker-shell      | Start shell in docker container                                         |
| hammerspoon       | Install hammerspoon configuration                                       |
| help              | Show all Makefile targets                                               |
| install           | Install dotfiles                                                        |
| neovim            | Install neovim configuration                                            |
| release           | Start the release GitHub Actions workflow                               |
| safari-extensions | Install 1password, vimari, grammarly safari extensions                  |
| uninstall         | Uninstall dotfiles                                                      |
| update-readme     | Update Make targets table in README                                     |
